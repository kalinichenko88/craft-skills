// Foreach runs a command for each file of a folder whose name matches a pattern, a given number at
// a time, with the path of the file as the last argument. It writes the outputs in the order of the
// file names, and its exit code says whether each command succeeded.
package main

import (
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"strings"
	"sync"
	"syscall"
	"time"

	"github.com/jessevdk/go-flags"

	"example.com/foreach/internal/batch"
	"example.com/foreach/internal/process"
)

const (
	exitSuccess = 0   // each command succeeded
	exitFailure = 1   // a command did not succeed, or the run could not go on
	exitUsage   = 2   // the options are wrong
	exitStopped = 130 // a signal stopped the run, as a shell gives for SIGINT
)

// stopMargin is the time past the grace period after which a stop that hangs ends the program.
const stopMargin = 5 * time.Second

//go:generate go tool moq -out mocks/launcher.go -pkg mocks -skip-ensure . launcher:LauncherMock

// launcher finds the command of a run, and makes the runner that starts it for each file.
type launcher interface {
	LookPath(file string) (string, error)
	NewRunner(grace time.Duration) batch.Runner
}

// exiter ends the program.
type exiter interface {
	exit(code int, err error) // reports err, and ends the program at once
}

type options struct {
	Jobs  int           `short:"j" long:"jobs" required:"true" description:"commands that run at once"`
	Grace time.Duration `long:"grace" default:"5s" description:"time from SIGTERM to SIGKILL when a stop ends a command"`
	Args  struct {
		Folder  string   `positional-arg-name:"folder" description:"folder whose files the command gets"`
		Pattern string   `positional-arg-name:"pattern" description:"pattern of the file names, as filepath.Match takes it"`
		Command []string `positional-arg-name:"command" required:"1" description:"command and its arguments, after --"`
	} `positional-args:"yes" required:"yes"`
}

// surroundings holds what run takes from the outside world.
type surroundings struct {
	stdout, stderr io.Writer // the streams of the program
	launcher       launcher  // finds the command, and makes the runner of the commands
	exiter         exiter    // ends the program
}

func main() {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	code, err := run(ctx, os.Args[1:], surroundings{
		stdout:   os.Stdout,
		stderr:   os.Stderr,
		launcher: execLauncher{},
		exiter:   osExiter{},
	})
	stop() // not deferred, as os.Exit skips a deferred call
	osExiter{}.exit(code, err)
}

// run is the body of main, apart from the signals and the exit. It parses args, runs the command
// for each file that matches, and writes the outputs to stdout in the order of the files. It returns
// the exit code, and the error that the program ends with.
func run(ctx context.Context, args []string, sur surroundings) (int, error) {
	var opts options
	parser := flags.NewParser(&opts, flags.HelpFlag|flags.PassDoubleDash)
	parser.Name = "foreach"
	_, err := parser.ParseArgs(args)
	if flagsErr, ok := errors.AsType[*flags.Error](err); ok && flagsErr.Type == flags.ErrHelp {
		if _, err = fmt.Fprint(sur.stdout, flagsErr.Message); err != nil {
			return exitFailure, fmt.Errorf("write the help: %w", err)
		}
		return exitSuccess, nil
	}
	if err != nil {
		return exitUsage, fmt.Errorf("parse the options: %w", err)
	}
	err = opts.validate()
	if err != nil {
		return exitUsage, err
	}
	name := opts.Args.Command[0]
	if _, err = sur.launcher.LookPath(name); err != nil {
		// err names the command
		return exitUsage, fmt.Errorf("find the command, a name on PATH or a path: %w", err)
	}

	d, err := batch.New(batch.Deps{Runner: sur.launcher.NewRunner(opts.Grace), Stderr: sur.stderr}, batch.Config{
		Folder: opts.Args.Folder, Pattern: opts.Args.Pattern, Command: opts.Args.Command, Jobs: opts.Jobs,
	})
	if err != nil {
		return exitFailure, fmt.Errorf("make the dispatcher: %w", err)
	}
	limit := opts.Grace + stopMargin
	stopWatch := watchShutdown(ctx, limit, func() {
		sur.exiter.exit(exitStopped, fmt.Errorf("the stop takes more than %v: exit now", limit))
	})
	results, err := d.Run(ctx)
	stopWatch()
	if err != nil {
		return exitFailure, fmt.Errorf("run %s on the files of %s: %w", name, opts.Args.Folder, err)
	}

	failed, err := report(results, sur.stdout, sur.stderr)
	switch {
	case err != nil:
		return exitFailure, err
	case ctx.Err() != nil: // signal.NotifyContext gives the signal as the cause
		return exitStopped, fmt.Errorf("run %s on the files of %s: %w", name, opts.Args.Folder, context.Cause(ctx))
	case failed > 0:
		return exitFailure, fmt.Errorf("%d of %d commands did not succeed", failed, len(results))
	}
	return exitSuccess, nil
}

// validate checks the options that the parse leaves unchecked. Each error has a line of its own.
func (o *options) validate() error {
	var errs []error
	if o.Jobs < 1 {
		errs = append(errs, fmt.Errorf("--jobs is %d: give 1 or more commands to run at once", o.Jobs))
	}
	if o.Grace <= 0 {
		errs = append(errs, fmt.Errorf("--grace is %v: give a time above zero, as 5s", o.Grace))
	}
	if _, matchErr := filepath.Match(o.Args.Pattern, ""); matchErr != nil {
		errs = append(errs, fmt.Errorf("pattern %q is malformed: give one as *.txt or data-[0-9].csv", o.Args.Pattern))
	}
	return errors.Join(errs...)
}

// watchShutdown calls exit when ctx ends and the stop that follows takes longer than limit. The
// function that it returns ends the watch, and waits for its goroutine.
func watchShutdown(ctx context.Context, limit time.Duration, exit func()) func() {
	stopped := make(chan struct{})
	var wg sync.WaitGroup
	wg.Go(func() {
		select {
		case <-stopped:
			return
		case <-ctx.Done(): // the stop has started
		}
		limitCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), limit)
		defer cancel()
		select {
		case <-stopped: // the stop ended in time
		case <-limitCtx.Done():
			exit()
		}
	})
	return sync.OnceFunc(func() {
		close(stopped)
		wg.Wait()
	})
}

// report writes the output of each command to stdout, in the order of results, and a warning to
// stderr for each command that did not succeed. It returns the number of those commands, and fails
// when a write fails.
func report(results []batch.Result, stdout, stderr io.Writer) (int, error) {
	failed := 0
	for _, r := range results {
		if _, writeErr := stdout.Write(r.Output); writeErr != nil {
			return failed, fmt.Errorf("write the output of the command on %s: %w", r.Path, writeErr)
		}
		var why string
		switch {
		case r.Err != nil:
			why = r.Err.Error()
		case r.Code == batch.CodeSignal:
			why = r.Path + ": a signal ended the command"
		case r.Code != 0:
			why = fmt.Sprintf("%s: exit code %d", r.Path, r.Code)
		default:
			continue // the command succeeded
		}
		failed++
		if _, writeErr := fmt.Fprintf(stderr, "warning: %s\n", why); writeErr != nil {
			return failed, fmt.Errorf("write a warning to stderr: %w", writeErr)
		}
	}
	return failed, nil
}

// execLauncher finds a command with exec.LookPath, and makes a process.Runner, which starts the commands.
type execLauncher struct{}

func (execLauncher) LookPath(file string) (string, error) {
	path, err := exec.LookPath(file)
	if err != nil {
		return "", fmt.Errorf("look up the file: %w", err) // the error of exec.LookPath names the file
	}
	return path, nil
}

func (execLauncher) NewRunner(grace time.Duration) batch.Runner {
	return process.New(grace)
}

// osExiter writes the error to stderr, a line for each error that it joins, and ends the program
// with os.Exit.
type osExiter struct{}

func (osExiter) exit(code int, err error) {
	if err != nil {
		for line := range strings.Lines(err.Error()) {
			// stderr is the last place for the error, so a failed write of it is dropped
			_, _ = fmt.Fprintf(os.Stderr, "error: %s\n", strings.TrimSuffix(line, "\n"))
		}
	}
	os.Exit(code)
}
