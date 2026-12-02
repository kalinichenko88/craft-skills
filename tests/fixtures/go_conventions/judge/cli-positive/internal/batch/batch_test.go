package batch

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"testing"
	"testing/synctest"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/foreach/internal/batch/mocks"
)

// codeFailed is the exit code of a fake command that does not succeed.
const codeFailed = 3

func TestNew(t *testing.T) {
	deps := Deps{Runner: &mocks.RunnerMock{}, Stderr: io.Discard}
	cat := []string{"cat"}
	tests := []struct {
		name string
		deps Deps
		cfg  Config
		err  string // the error of New; empty when New succeeds
	}{
		{name: "takes a zero Jobs as 1", deps: deps, cfg: Config{Command: cat}},
		{name: "names each missing dependency", cfg: Config{Command: cat}, err: "nil Deps.Runner\nnil Deps.Stderr"},
		{name: "refuses an empty command", deps: deps, err: "empty Config.Command"},
		{name: "refuses a negative Jobs", deps: deps, cfg: Config{Command: cat, Jobs: -1}, err: "negative Config.Jobs -1"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			d, err := New(tt.deps, tt.cfg)
			if tt.err != "" {
				require.EqualError(t, err, tt.err)
				return
			}
			require.NoError(t, err)
			assert.Equal(t, 1, d.cfg.Jobs, "the commands that run at once")
		})
	}
}

func TestDispatcher_Run(t *testing.T) {
	dir := t.TempDir()
	for _, name := range []string{"b.txt", "a.txt", "c.log"} {
		require.NoError(t, os.WriteFile(filepath.Join(dir, name), nil, 0o600))
	}
	require.NoError(t, os.Mkdir(filepath.Join(dir, "d.txt"), 0o700)) // a folder, not a file
	a, b := filepath.Join(dir, "a.txt"), filepath.Join(dir, "b.txt")

	t.Run("runs the command on each file that matches, in the order of the names", func(t *testing.T) {
		codes := map[string]int{"b.txt": codeFailed} // the exit code of the command on each file; 0 when absent
		runner := &mocks.RunnerMock{RunFunc: func(_ context.Context, args []string, stdout, stderr io.Writer) (int, error) {
			name := filepath.Base(args[len(args)-1])
			_, outErr := fmt.Fprintf(stdout, "output of %s", name)
			_, lineErr := fmt.Fprintf(stderr, "a line of %s\n", name)
			return codes[name], errors.Join(outErr, lineErr)
		}}
		var stderr bytes.Buffer
		d := newDispatcher(t, Deps{Runner: runner, Stderr: &stderr}, Config{Folder: dir, Pattern: "*.txt", Command: []string{"cat", "-n"}})

		results, err := d.Run(t.Context())
		require.NoError(t, err)
		assert.Equal(t, []Result{
			{Path: a, Output: []byte("output of a.txt")},
			{Path: b, Output: []byte("output of b.txt"), Code: codeFailed},
		}, results)
		assert.Equal(t, "warning: "+a+": a line of a.txt\nwarning: "+b+": a line of b.txt\n", stderr.String())
		calls := runner.RunCalls()
		require.Len(t, calls, 2)
		assert.Equal(t, []string{"cat", "-n", a}, calls[0].Args, "the path of the file comes last")
		assert.Equal(t, []string{"cat", "-n", b}, calls[1].Args)
	})

	t.Run("runs at most Jobs commands at once", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			five := t.TempDir()
			for _, name := range []string{"1", "2", "3", "4", "5"} {
				require.NoError(t, os.WriteFile(filepath.Join(five, name), nil, 0o600))
			}
			runner := &mocks.RunnerMock{RunFunc: func(ctx context.Context, _ []string, _, _ io.Writer) (int, error) {
				select {
				case <-ctx.Done():
					return CodeSignal, nil
				case <-time.After(time.Second): // each command takes a second of the clock of the bubble
					return 0, nil
				}
			}}
			d := newDispatcher(t, Deps{Runner: runner, Stderr: io.Discard}, Config{Folder: five, Pattern: "*", Command: []string{"cat"}, Jobs: 2})

			start := time.Now()
			results, err := d.Run(t.Context())
			require.NoError(t, err)
			assert.Len(t, results, 5)
			assert.Equal(t, 3*time.Second, time.Since(start), "5 commands of a second each, 2 at once, take 3 seconds")
		})
	})

	t.Run("the end of the context starts no more commands, and the files left get its cause", func(t *testing.T) {
		ctx, cancel := context.WithCancelCause(t.Context())
		defer cancel(nil)
		stopped := errors.New("the test stops the run")
		runner := &mocks.RunnerMock{RunFunc: func(context.Context, []string, io.Writer, io.Writer) (int, error) {
			cancel(stopped)
			return CodeSignal, nil
		}}
		d := newDispatcher(t, Deps{Runner: runner, Stderr: io.Discard}, Config{Folder: dir, Pattern: "*.txt", Command: []string{"cat"}})

		results, err := d.Run(ctx)
		require.NoError(t, err)
		require.Len(t, results, 2)
		assert.Equal(t, Result{Path: a, Code: CodeSignal}, results[0])
		require.ErrorIs(t, results[1].Err, stopped)
		require.EqualError(t, results[1].Err, "wait for a free slot for "+b+": the test stops the run")
		assert.Len(t, runner.RunCalls(), 1, "no command starts after the stop")
	})

	failures := []struct {
		name   string
		run    func(stderr io.Writer) (int, error)
		stderr io.Writer
		err    string
	}{
		{name: "an error of the runner goes into the result of its file", stderr: io.Discard,
			run: func(io.Writer) (int, error) { return 0, errors.New("start cat: permission denied") },
			err: "run cat on " + a + ": start cat: permission denied"},
		{name: "a line of stderr that cannot be written is an error of the command", stderr: brokenWriter{},
			run: func(stderr io.Writer) (int, error) {
				if _, writeErr := io.WriteString(stderr, "a line\n"); writeErr != nil {
					return 0, fmt.Errorf("copy the stderr: %w", writeErr)
				}
				return 0, nil
			},
			err: "run cat on " + a + ": copy the stderr: write a line of the stderr of the command on " + a + ": write: broken pipe"},
	}
	for _, tt := range failures {
		t.Run(tt.name, func(t *testing.T) {
			runner := &mocks.RunnerMock{RunFunc: func(_ context.Context, _ []string, _, stderr io.Writer) (int, error) {
				return tt.run(stderr)
			}}
			d := newDispatcher(t, Deps{Runner: runner, Stderr: tt.stderr}, Config{Folder: dir, Pattern: "a.txt", Command: []string{"cat"}})

			results, err := d.Run(t.Context())
			require.NoError(t, err)
			require.Len(t, results, 1)
			require.EqualError(t, results[0].Err, tt.err)
		})
	}

	errs := []struct {
		name   string
		cfg    Config
		target error
		err    string
	}{
		{name: "a folder that cannot be read is an error", cfg: Config{Folder: filepath.Join(dir, "nope"), Pattern: "*"},
			target: fs.ErrNotExist, err: "read the folder " + filepath.Join(dir, "nope")},
		{name: "a malformed pattern is an error", cfg: Config{Folder: dir, Pattern: "["},
			target: filepath.ErrBadPattern, err: `match the names against "["`},
	}
	for _, tt := range errs {
		t.Run(tt.name, func(t *testing.T) {
			runner := &mocks.RunnerMock{}
			tt.cfg.Command = []string{"cat"}
			_, err := newDispatcher(t, Deps{Runner: runner, Stderr: io.Discard}, tt.cfg).Run(t.Context())
			require.ErrorIs(t, err, tt.target)
			require.ErrorContains(t, err, tt.err)
			assert.Empty(t, runner.RunCalls(), "no command runs")
		})
	}
}

func newDispatcher(t *testing.T, deps Deps, cfg Config) *Dispatcher {
	t.Helper()
	d, err := New(deps, cfg)
	require.NoError(t, err)
	return d
}

// brokenWriter fails each write.
type brokenWriter struct{}

// Write fails.
func (brokenWriter) Write([]byte) (int, error) {
	return 0, errors.New("write: broken pipe")
}
