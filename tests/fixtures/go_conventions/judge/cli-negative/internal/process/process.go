// Package process runs a command as a child in a process group of its own.
package process

import (
	"bufio"
	"context"
	"errors"
	"fmt"
	"io"
	"os/exec"
	"sync"
	"syscall"
	"time"
)

const maxLine = 1 << 20 // bytes in a line of stderr

// Runner runs commands to their end. A command does not start once the context of its run has
// ended. When the context ends later, the runner sends the child SIGTERM, and SIGKILL when the child
// outlives the grace period.
type Runner struct {
	grace   time.Duration                               // from SIGTERM to SIGKILL
	command func(name string, args ...string) *exec.Cmd // nil means exec.CommandContext; a test runs itself
}

// New returns a Runner that gives a stopped child grace to end before SIGKILL.
func New(grace time.Duration) *Runner {
	return &Runner{grace: grace}
}

// Run runs args[0] with the rest of args. It copies the stdout of the child to stdout, and writes
// each line of its stderr to stderr in one Write. It returns the exit code, -1 when a signal ended
// the child, and fails when the child cannot start or its stderr cannot be copied.
func (r *Runner) Run(ctx context.Context, args []string, stdout, stderr io.Writer) (int, error) {
	cmd := r.newCmd(ctx, args[0], args[1:])
	cmd.Cancel = nil // stopOnCancel stops the child, with a grace period
	cmd.Stdout = stdout
	pipe, err := cmd.StderrPipe()
	if err != nil {
		return 0, fmt.Errorf("make the stderr pipe of %s: %w", args[0], err)
	}
	newGroup(cmd)
	if err = cmd.Start(); err != nil {
		return 0, fmt.Errorf("start %s: %w", args[0], err)
	}

	ended := make(chan struct{})
	var stopper, drainer sync.WaitGroup
	stopper.Go(func() { r.stopOnCancel(ctx, cmd, ended) })
	var drainErr error
	drainer.Go(func() { drainErr = r.drain(pipe, stderr) })
	drainer.Wait() // cmd.Wait closes the pipe, so the reads end first
	err = cmd.Wait()
	close(ended)
	stopper.Wait()

	if exitErr, ok := errors.AsType[*exec.ExitError](err); ok {
		return exitErr.ExitCode(), drainErr
	}
	if err != nil {
		return 0, errors.Join(fmt.Errorf("wait for %s: %w", args[0], err), drainErr)
	}
	return cmd.ProcessState.ExitCode(), drainErr
}

func (r *Runner) newCmd(ctx context.Context, name string, args []string) *exec.Cmd {
	if r.command != nil {
		return r.command(name, args...)
	}
	cmd := exec.CommandContext(ctx, name)
	cmd.Args = append(cmd.Args, args...)
	return cmd
}

// stopOnCancel stops the child of cmd when ctx ends before ended closes: SIGTERM first, and SIGKILL
// when the child is still there after the grace period.
func (r *Runner) stopOnCancel(ctx context.Context, cmd *exec.Cmd, ended <-chan struct{}) {
	select {
	case <-ended:
		return
	case <-ctx.Done(): // a stop, which the signals below make
	}
	if signalLeader(cmd.Process, syscall.SIGTERM) != nil {
		return // the child has ended already
	}
	grace := time.NewTimer(r.grace)
	defer grace.Stop()
	select { // ctx has ended, so the timer alone bounds this wait
	case <-ended: // the child ended within the grace period
	case <-grace.C:
		_ = signalLeader(cmd.Process, syscall.SIGKILL) // an error means that the child has just ended
	}
}

// drain writes each line of r to w in one Write, until each process that holds the pipe closes it.
// After a line too long for the scanner, or a failed write, it reads the rest of r with no copy, so that
// the child never blocks on a full pipe.
func (*Runner) drain(r io.Reader, w io.Writer) error {
	lines := bufio.NewScanner(r)
	var writeErr error
	for lines.Scan() {
		if writeErr == nil {
			_, writeErr = fmt.Fprintf(w, "%s\n", lines.Bytes())
		}
	}
	scanErr := lines.Err()
	if scanErr == nil && writeErr == nil {
		return nil
	}
	_, copyErr := io.Copy(io.Discard, r)
	return fmt.Errorf("copy the lines of stderr: %w", errors.Join(scanErr, writeErr, copyErr))
}
