package process

import (
	"bufio"
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"os/signal"
	"slices"
	"strings"
	"sync"
	"syscall"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/foreach/internal/process/mocks"
)

// childArg, as the first argument of the test binary, makes it play a child of the tests, in the
// role that the second argument names.
const childArg = "play-child"

// The exit codes of a child of the tests, and the code that Run gives for a child that a signal ended.
const (
	childOK      = 0                          // the role ended as it should
	childFailed  = 1                          // a step of the child failed, as a write
	childNoRole  = 2                          // no role has the name
	childNoFile  = 3                          // the code of the role fail
	childStopped = 128 + int(syscall.SIGTERM) // SIGTERM ended the child, as a shell gives it
	childKilled  = -1                         // a signal ended the child, as os.ProcessState gives it
)

// TestMain is the main of the test binary. With childArg, the binary plays a child of the tests, and
// SIGTERM ends its context; else it runs the tests.
func TestMain(m *testing.M) {
	if len(os.Args) < 3 || os.Args[1] != childArg {
		os.Exit(m.Run())
	}
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGTERM)
	c := &child{args: os.Args[3:], stdout: os.Stdout, stderr: os.Stderr}
	c.self, c.selfErr = os.Executable()
	code := c.play(ctx, os.Args[2])
	stop()
	if c.writeErr != nil {
		code = childFailed
	}
	os.Exit(code)
}

// child is the test binary in the role of a child of the tests.
type child struct {
	args           []string  // the arguments of the child
	stdout, stderr io.Writer // the streams of the child
	self           string    // the path of the test binary, for a child of the child
	selfErr        error     // why self is empty
	writeErr       error     // the first write that failed; the child then exits with 1
}

// play acts in role, and returns the exit code of the child.
func (c *child) play(ctx context.Context, role string) int {
	switch role {
	case "echo": // its arguments on stdout, and two lines on stderr
		c.printf(c.stdout, "%s\n", strings.Join(c.args, " "))
		c.printf(c.stderr, "first line\nsecond line\n")
		return childOK
	case "fail":
		c.printf(c.stderr, "no such file\n")
		return childNoFile
	case "long-line": // a line on stderr above the 64 KiB that a bufio.Scanner takes by default
		c.printf(c.stderr, "%s\n", strings.Repeat("x", 100<<10))
		return childOK
	case "too-long-line": // a line on stderr above maxLine, and more than a full pipe after it
		c.printf(c.stderr, "%s\n%s", strings.Repeat("x", maxLine+1), strings.Repeat("more\n", 100<<10))
		return childOK
	case "wait-term": // ends at SIGTERM, with the exit code of a shell that SIGTERM ends
		c.printf(c.stdout, "ready\n")
		<-ctx.Done()
		return childStopped
	case "ignore-term": // only SIGKILL ends it
		signal.Ignore(syscall.SIGTERM)
		c.printf(c.stdout, "ready\n")
		<-ctx.Done() // the ignored SIGTERM cannot end ctx
		return childOK
	case "parent": // starts a child in the role ignore-term, gives its pid, and ends at SIGTERM
		return c.startChild(ctx)
	default:
		c.printf(c.stderr, "error: no role %q\n", role)
		return childNoRole
	}
}

// startChild starts the test binary in the role ignore-term, in the process group of c and with the
// stderr of c. Once the child ignores SIGTERM, it writes the pid of the child to stdout, and waits
// for SIGTERM.
func (c *child) startChild(ctx context.Context) int {
	if c.selfErr != nil {
		return c.fail("find the test binary", c.selfErr)
	}
	// the grandchild stays in the process group of c, as a process that a command starts does
	cmd := childCmd(c.self, "ignore-term")
	cmd.Stderr = c.stderr
	ready, err := cmd.StdoutPipe()
	if err != nil {
		return c.fail("make the stdout pipe of the child", err)
	}
	if err = cmd.Start(); err != nil {
		return c.fail("start the child", err)
	}
	if _, err = bufio.NewReader(ready).ReadString('\n'); err != nil {
		return c.fail("read the line ready of the child", err)
	}
	c.printf(c.stdout, "%d\n", cmd.Process.Pid)
	<-ctx.Done()
	return childStopped
}

// fail writes the error of step to stderr, and returns the exit code of a failed child.
func (c *child) fail(step string, err error) int {
	c.printf(c.stderr, "error: %s: %v\n", step, err)
	return childFailed
}

// printf writes to w, unless a write has failed before.
func (c *child) printf(w io.Writer, format string, args ...any) {
	if c.writeErr == nil {
		_, c.writeErr = fmt.Fprintf(w, format, args...)
	}
}

func TestRunner_Run(t *testing.T) {
	tests := []struct {
		name, role string
		code       int
		stdout     string
		stderr     []string // the writes to stderr
	}{
		{name: "copies stdout, and each line of stderr in one write", role: "echo", stdout: "a b\n",
			stderr: []string{"first line\n", "second line\n"}},
		{name: "gives the exit code of a failed child", role: "fail", code: childNoFile, stderr: []string{"no such file\n"}},
		{name: "copies a line above 64 KiB", role: "long-line", stderr: []string{strings.Repeat("x", 100<<10) + "\n"}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			var stdout bytes.Buffer
			stderr := newWrites()
			code, err := helperRunner(t, time.Second).Run(t.Context(), []string{tt.role, "a", "b"}, &stdout, stderr)
			require.NoError(t, err)
			assert.Equal(t, tt.code, code, "the exit code")
			assert.Equal(t, tt.stdout, stdout.String())
			assert.Equal(t, tt.stderr, stderr.all())
		})
	}

	t.Run("a line above maxLine is an error, and the child still ends", func(t *testing.T) {
		code, err := helperRunner(t, time.Second).Run(t.Context(), []string{"too-long-line"}, io.Discard, io.Discard)
		require.ErrorIs(t, err, bufio.ErrTooLong)
		assert.Equal(t, childOK, code, "the child does not block on a full pipe")
	})

	broken := []struct {
		name           string
		stdout, stderr io.Writer
		err            string
	}{
		{name: "a stdout that cannot be written is an error", stdout: brokenWriter{}, stderr: io.Discard,
			err: "wait for echo: write: broken pipe"},
		{name: "a stderr that cannot be written is an error, and the child still ends", stdout: io.Discard, stderr: brokenWriter{},
			err: "copy the lines of stderr: write: broken pipe"},
	}
	for _, tt := range broken {
		t.Run(tt.name, func(t *testing.T) {
			code, err := helperRunner(t, time.Second).Run(t.Context(), []string{"echo"}, tt.stdout, tt.stderr)
			require.EqualError(t, err, tt.err)
			assert.Equal(t, childOK, code, "the exit code")
		})
	}

	t.Run("a command that does not exist is an error", func(t *testing.T) {
		_, err := New(time.Second).Run(t.Context(), []string{"no-such-command-here"}, io.Discard, io.Discard)
		require.ErrorIs(t, err, exec.ErrNotFound)
	})

	t.Run("a command does not start once the context has ended", func(t *testing.T) {
		exe, err := os.Executable()
		require.NoError(t, err)
		ctx, cancel := context.WithCancel(t.Context())
		cancel()
		_, err = New(time.Second).Run(ctx, []string{exe, childArg, "fail"}, io.Discard, io.Discard)
		require.ErrorIs(t, err, context.Canceled)
	})

	stops := []struct {
		name, role string
		grace      time.Duration
		code       int
	}{
		{name: "the end of the context sends SIGTERM to the child", role: "wait-term", grace: time.Minute,
			code: childStopped},
		{name: "a child that ignores SIGTERM gets SIGKILL at the end of the grace period", role: "ignore-term", code: childKilled},
	}
	for _, tt := range stops {
		t.Run(tt.name, func(t *testing.T) {
			ctx, cancel := context.WithCancel(t.Context())
			defer cancel()
			r := helperRunner(t, tt.grace)
			stdout := newWrites()
			var code int
			var runErr error
			var wg sync.WaitGroup
			wg.Go(func() { code, runErr = r.Run(ctx, []string{tt.role}, stdout, io.Discard) })
			waitFor(t, stdout.started, "the child to start")
			cancel()
			wg.Wait()
			require.NoError(t, runErr)
			assert.Equal(t, tt.code, code, "the exit code")
		})
	}
}

// helperRunner returns a Runner whose children are the test binary itself, in the role that the
// name of the command gives.
func helperRunner(t *testing.T, grace time.Duration) *Runner {
	t.Helper()
	exe, err := os.Executable()
	require.NoError(t, err)
	return &Runner{grace: grace, commander: &mocks.CommanderMock{CommandFunc: func(name string, args ...string) *exec.Cmd {
		return childCmd(exe, name, args...)
	}}}
}

// childCmd returns the command that runs the test binary at exe as a child in role, with args.
func childCmd(exe, role string, args ...string) *exec.Cmd {
	cmd := exec.Command(exe)
	cmd.Args = slices.Concat(cmd.Args, []string{childArg, role}, args)
	return cmd
}

// waitFor waits until ch closes, at most 10 s, and else fails the test with what it waited for.
func waitFor(t *testing.T, ch <-chan struct{}, what string) {
	t.Helper()
	ctx, cancel := context.WithTimeout(t.Context(), 10*time.Second)
	defer cancel()
	select {
	case <-ch: // the wait is over
	case <-ctx.Done():
		require.FailNow(t, "wait for "+what, "%v", ctx.Err())
	}
}

// writes keeps each write that it gets, and closes started at the first one. A goroutine of
// os/exec writes the output of a child, so a mutex guards the writes.
type writes struct {
	mu          sync.Mutex    // guards got
	got         []string      // each write, as it came
	started     chan struct{} // closed at the first write
	markStarted func()        // closes started once
}

func newWrites() *writes {
	w := &writes{started: make(chan struct{})}
	w.markStarted = sync.OnceFunc(func() { close(w.started) })
	return w
}

// Write keeps p as one write.
func (w *writes) Write(p []byte) (int, error) {
	w.mu.Lock()
	defer w.mu.Unlock()
	w.got = append(w.got, string(p))
	w.markStarted()
	return len(p), nil
}

func (w *writes) all() []string {
	w.mu.Lock()
	defer w.mu.Unlock()
	return w.got
}

// brokenWriter fails each write.
type brokenWriter struct{}

// Write fails.
func (brokenWriter) Write([]byte) (int, error) {
	return 0, errors.New("write: broken pipe")
}
