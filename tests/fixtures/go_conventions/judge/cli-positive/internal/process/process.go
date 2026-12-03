// Package process runs a command as a child in a process group of its own, so that a stop reaches
// each process that the child starts too.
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

const maxLine = 1 << 20 // bytes in a line of stderr; past it, the rest of the stderr goes unread

//go:generate go tool moq -out mocks/commander.go -pkg mocks -skip-ensure . commander:CommanderMock

// commander makes the command that starts a child.
type commander interface {
	Command(name string, args ...string) *exec.Cmd
}

// Runner runs commands to their end. A command does not start once the context of its run has
// ended. When the context ends later, the runner sends the process group of the child SIGTERM, and
// SIGKILL when the group outlives the grace period.
type Runner struct {
	grace     time.Duration // from SIGTERM to SIGKILL
	commander commander     // nil means exec.CommandContext; a test runs itself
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
	cmd.Cancel = nil // stopOnCancel stops the whole group, with a grace period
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
	if r.commander != nil {
		return r.commander.Command(name, args...)
	}
	cmd := exec.CommandContext(ctx, name)
	cmd.Args = append(cmd.Args, args...)
	return cmd
}

// stopOnCancel stops the group of the child of cmd when ctx ends before ended closes: SIGTERM
// first, and SIGKILL when the group is still there after the grace period.
func (r *Runner) stopOnCancel(ctx context.Context, cmd *exec.Cmd, ended <-chan struct{}) {
	select {
	case <-ended:
		return
	case <-ctx.Done(): // a stop, which the signals below make
	}
	if signalGroup(cmd.Process, syscall.SIGTERM) != nil {
		return // the group has ended already
	}
	grace := time.NewTimer(r.grace)
	defer grace.Stop()
	select { // ctx has ended, so the timer alone bounds this wait
	case <-ended: // the group ended within the grace period
	case <-grace.C:
		_ = signalGroup(cmd.Process, syscall.SIGKILL) // an error means that the group has just ended
	}
}

// drain writes each line of r to w in one Write, until each process that holds the pipe closes it.
// After a line longer than maxLine, or a failed write, it reads the rest of r with no copy, so that
// the child never blocks on a full pipe.
func (*Runner) drain(r io.Reader, w io.Writer) error {
	lines := bufio.NewScanner(r)
	lines.Buffer(make([]byte, 0, 64<<10), maxLine)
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
