// Package batch runs a command for each file of a folder whose name matches a pattern, a given
// number at a time, and keeps the results in the order of the names.
package batch

import (
	"bytes"
	"cmp"
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"slices"
	"sync"
)

// CodeSignal is the exit code of a command that a signal ended, as os.ProcessState gives it.
const CodeSignal = -1

//go:generate go tool moq -out mocks/runner.go -pkg mocks -skip-ensure . Runner:RunnerMock

// Runner runs one command to its end. Run writes each line of the stderr of the command to stderr
// in one Write, and returns the exit code, CodeSignal when a signal ended the command.
type Runner interface {
	Run(ctx context.Context, args []string, stdout, stderr io.Writer) (int, error)
}

// Deps holds the dependencies of a Dispatcher.
type Deps struct {
	Runner Runner    // runs each command
	Stderr io.Writer // gets each line of the stderr of each command, as a warning with its file
}

// Config holds what a Dispatcher runs.
type Config struct {
	Folder  string   // the folder whose files the command gets
	Pattern string   // the pattern, as filepath.Match takes it, that the name of a file matches
	Command []string // the command and its first arguments; the path of a file comes last
	Jobs    int      // the commands that run at once; 1 when zero
}

func (c *Config) withDefaults() {
	c.Jobs = cmp.Or(c.Jobs, 1)
}

// Result is the end of the command of one file.
type Result struct {
	Path   string // the path of the file
	Output []byte // the stdout of the command
	Code   int    // the exit code of the command; CodeSignal when a signal ended it
	Err    error  // why the command did not run to its end; nil when it did
}

// Dispatcher runs a command for each file of a folder whose name matches a pattern. It is safe for
// concurrent use.
type Dispatcher struct {
	deps Deps       // the runner and the stderr
	cfg  Config     // with the defaults in the place of zero values
	mu   sync.Mutex // one line of stderr at a time, so that the lines of two commands do not mix
}

// New returns a Dispatcher. It fails when a dependency is nil, the command is empty, or Jobs is
// below zero.
func New(deps Deps, cfg Config) (*Dispatcher, error) {
	var errs []error
	if deps.Runner == nil {
		errs = append(errs, errors.New("nil Deps.Runner"))
	}
	if deps.Stderr == nil {
		errs = append(errs, errors.New("nil Deps.Stderr"))
	}
	if len(cfg.Command) == 0 {
		errs = append(errs, errors.New("empty Config.Command"))
	}
	if cfg.Jobs < 0 {
		errs = append(errs, fmt.Errorf("negative Config.Jobs %d", cfg.Jobs))
	}
	err := errors.Join(errs...)
	if err != nil {
		return nil, err
	}
	cfg.withDefaults()
	return &Dispatcher{deps: deps, cfg: cfg}, nil
}

// Run runs the command for each regular file of the folder whose name matches the pattern, in the
// order of the names and at most Jobs at once, and returns a result for each file in the same
// order. When ctx ends, Run starts no more commands, and the runner stops the commands that run.
// It fails when the folder cannot be read or the pattern is malformed.
func (d *Dispatcher) Run(ctx context.Context) ([]Result, error) {
	entries, err := os.ReadDir(d.cfg.Folder)
	if err != nil {
		return nil, fmt.Errorf("read the folder %s: %w", d.cfg.Folder, err)
	}
	paths, err := d.match(entries)
	if err != nil {
		return nil, err
	}
	results := make([]Result, len(paths))
	slots := make(chan struct{}, d.cfg.Jobs) // a send takes a slot, and a receive frees it
	var wg sync.WaitGroup
	for i, path := range paths {
		if !d.takeSlot(ctx, slots) {
			results[i] = Result{Path: path, Err: fmt.Errorf("wait for a free slot for %s: %w", path, context.Cause(ctx))}
			continue
		}
		wg.Go(func() {
			defer func() { <-slots }()
			results[i] = d.runOne(ctx, path)
		})
	}
	wg.Wait()
	return results, nil
}

// match returns the path of each regular file of entries whose name matches the pattern, in the
// order of entries.
func (d *Dispatcher) match(entries []os.DirEntry) ([]string, error) {
	paths := make([]string, 0, len(entries))
	for _, entry := range entries {
		ok, matchErr := filepath.Match(d.cfg.Pattern, entry.Name())
		if matchErr != nil {
			return nil, fmt.Errorf("match the names against %q: %w", d.cfg.Pattern, matchErr)
		}
		if ok && entry.Type().IsRegular() {
			paths = append(paths, filepath.Join(d.cfg.Folder, entry.Name()))
		}
	}
	return paths, nil
}

// takeSlot waits for a free slot and takes it. It reports false when ctx ends first.
func (*Dispatcher) takeSlot(ctx context.Context, slots chan<- struct{}) bool {
	select {
	case slots <- struct{}{}:
		return ctx.Err() == nil // select picks at random when ctx has ended too
	case <-ctx.Done():
		return false
	}
}

// runOne runs the command for the file at path, with the stdout of the command in the result and
// each line of its stderr on the stderr of d.
func (d *Dispatcher) runOne(ctx context.Context, path string) Result {
	var stdout bytes.Buffer
	stderr := &warningWriter{d: d, path: path}
	code, err := d.deps.Runner.Run(ctx, slices.Concat(d.cfg.Command, []string{path}), &stdout, stderr)
	if err != nil {
		err = fmt.Errorf("run %s on %s: %w", d.cfg.Command[0], path, err)
	}
	return Result{Path: path, Output: stdout.Bytes(), Code: code, Err: err}
}

// warningWriter writes each line of the stderr of a command to the stderr of d, as a warning with
// the path of the file of the command.
type warningWriter struct {
	d    *Dispatcher // holds the stderr and its lock
	path string      // the path of the file of the command
}

// Write writes the line p, under the lock of the Dispatcher.
func (w *warningWriter) Write(p []byte) (int, error) {
	w.d.mu.Lock()
	defer w.d.mu.Unlock()
	_, err := fmt.Fprintf(w.d.deps.Stderr, "warning: %s: %s", w.path, p)
	if err != nil {
		return 0, fmt.Errorf("write a line of the stderr of the command on %s: %w", w.path, err)
	}
	return len(p), nil
}
