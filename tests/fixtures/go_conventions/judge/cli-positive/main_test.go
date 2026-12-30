package main

import (
	"bufio"
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"testing/synctest"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"example.com/foreach/internal/batch"
	batchmocks "example.com/foreach/internal/batch/mocks"
	"example.com/foreach/mocks"
)

// codeFailed is the exit code of a fake command that does not succeed.
const codeFailed = 3

func Test_main(t *testing.T) {
	bin := buildMain(t)
	dir := t.TempDir()
	require.NoError(t, os.WriteFile(filepath.Join(dir, "a.txt"), nil, 0o600))

	t.Run("--help exits with 0", func(t *testing.T) {
		out, err := mainCommand(t.Context(), bin, "--help").Output()
		require.NoError(t, err)
		assert.Contains(t, string(out), "Usage:\n  foreach [OPTIONS] folder pattern command...\n")
	})

	t.Run("wrong options exit with 2, with each problem on a line of its own", func(t *testing.T) {
		cmd := mainCommand(t.Context(), bin, "-j", "0", "--grace=0s", dir, "*", "--", "cat")
		var stderr bytes.Buffer
		cmd.Stderr = &stderr
		assert.Equal(t, exitUsage, exitCode(t, cmd.Run()))
		assert.Equal(t, "error: --jobs is 0: give 1 or more commands to run at once\n"+
			"error: --grace is 0s: give a time above zero, as 5s\n", stderr.String())
	})

	t.Run("an interrupt stops the commands, and exits with 130", func(t *testing.T) {
		for _, tool := range []string{"sh", "sleep"} {
			if _, lookErr := exec.LookPath(tool); lookErr != nil {
				t.Skipf("no %s: %v", tool, lookErr)
			}
		}
		cmd := mainCommand(t.Context(), bin, "-j", "1", dir, "*", "--", "sh", "-c", "echo started >&2; exec sleep 60")
		stderr, err := cmd.StderrPipe()
		require.NoError(t, err)
		require.NoError(t, cmd.Start())
		lines := bufio.NewScanner(stderr)
		lines.Buffer(make([]byte, 0, 64<<10), 1<<20) // a line of stderr may pass the 64 KiB default
		started := false
		for !started && lines.Scan() {
			started = strings.HasSuffix(lines.Text(), ": started")
		}
		require.True(t, started, "the command writes its first line")

		require.NoError(t, cmd.Process.Signal(os.Interrupt))
		var rest []string
		for lines.Scan() {
			rest = append(rest, lines.Text())
		}
		assert.Equal(t, exitStopped, exitCode(t, cmd.Wait()))
		assert.Equal(t, []string{
			"warning: " + filepath.Join(dir, "a.txt") + ": a signal ended the command",
			"error: run sh on the files of " + dir + ": interrupt signal received",
		}, rest)
	})
}

func Test_run(t *testing.T) {
	dir := t.TempDir()
	for _, name := range []string{"b.txt", "a.txt", "c.log"} {
		require.NoError(t, os.WriteFile(filepath.Join(dir, name), []byte(name+"\n"), 0o600))
	}
	a, b, nope := filepath.Join(dir, "a.txt"), filepath.Join(dir, "b.txt"), filepath.Join(dir, "nope")
	txt := []string{"-j", "2", dir, "*.txt", "--", "cat"}
	stopped := errors.New("the test stops the run")

	tests := []struct {
		name           string
		args           []string
		codes          map[string]int // the exit code of the command on each path; 0 when absent
		stop           bool           // the first command stops the run
		broken         string         // the stream that fails each write: stdout, stderr or none
		code           int
		stdout, stderr string
		err            string // the error that run returns; empty for none
		runs           int    // the commands that run
	}{
		{name: "runs the command on each file that matches, and writes the outputs in their order",
			args: []string{"-j", "2", dir, "*.txt", "--", "cat", "-n"}, stdout: "cat -n " + a + "\ncat -n " + b + "\n", runs: 2},
		{name: "commands that do not succeed give 1, and a warning that names each file",
			args: txt, codes: map[string]int{a: batch.CodeSignal, b: codeFailed}, code: exitFailure, stdout: "cat " + a + "\ncat " + b + "\n",
			stderr: "warning: " + a + ": a signal ended the command\nwarning: " + b + ": exit code 3\n",
			err:    "2 of 2 commands did not succeed", runs: 2},
		{name: "a stop runs no more commands, and gives 130 with its cause",
			args: []string{"-j", "1", dir, "*.txt", "--", "cat"}, codes: map[string]int{a: batch.CodeSignal}, stop: true,
			code: exitStopped, stdout: "cat " + a + "\n",
			stderr: "warning: " + a + ": a signal ended the command\nwarning: wait for a free slot for " + b + ": " + stopped.Error() + "\n",
			err:    "run cat on the files of " + dir + ": " + stopped.Error(), runs: 1},
		{name: "a folder that cannot be read gives 1", args: []string{"-j", "1", nope, "*", "--", "cat"}, code: exitFailure,
			err: "run cat on the files of " + nope + ": read the folder " + nope + ": open " + nope + ": no such file or directory"},
		{name: "no options give 2", code: exitUsage, err: "parse the options: the required flag `-j, --jobs' was not specified"},
		{name: "a missing command gives 2", args: []string{"-j", "1", dir, "*"}, code: exitUsage,
			err: "parse the options: the required argument `command (at least 1 argument)` was not provided"},
		{name: "each wrong option gives 2 and a line of the error", args: []string{"-j", "0", "--grace=0s", dir, "[", "--", "cat"},
			code: exitUsage, err: "--jobs is 0: give 1 or more commands to run at once\n--grace is 0s: give a time above zero, as 5s\n" +
				`pattern "[" is malformed: give one as *.txt or data-[0-9].csv`},
		{name: "a command that is not on PATH gives 2", args: []string{"-j", "1", dir, "*", "--", "nosuch"}, code: exitUsage,
			err: `find the command, a name on PATH or a path: exec: "nosuch": executable file not found in $PATH`},
		{name: "a help that cannot be written is an error", args: []string{"--help"}, broken: "stdout", code: exitFailure,
			err: "write the help: write: broken pipe"},
		{name: "an output that cannot be written is an error", args: txt, broken: "stdout", code: exitFailure,
			err: "write the output of the command on " + a + ": write: broken pipe", runs: 2},
		{name: "a warning that cannot be written is an error", args: txt, codes: map[string]int{a: codeFailed}, broken: "stderr",
			code: exitFailure, stdout: "cat " + a + "\n", err: "write a warning to stderr: write: broken pipe", runs: 2},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			ctx, cancel := context.WithCancelCause(t.Context())
			defer cancel(nil)
			runner := &batchmocks.RunnerMock{RunFunc: func(_ context.Context, args []string, stdout, _ io.Writer) (int, error) {
				if tt.stop {
					cancel(stopped)
				}
				if _, writeErr := fmt.Fprintln(stdout, strings.Join(args, " ")); writeErr != nil {
					return 0, fmt.Errorf("write the output: %w", writeErr)
				}
				return tt.codes[args[len(args)-1]], nil
			}}
			sur, stdout, stderr := fakeSurroundings(t, runner)
			switch tt.broken {
			case "stdout":
				sur.stdout = brokenWriter{}
			case "stderr":
				sur.stderr = brokenWriter{}
			}

			code, err := run(ctx, tt.args, sur)
			if tt.err != "" {
				require.EqualError(t, err, tt.err)
			} else {
				require.NoError(t, err)
			}
			assert.Equal(t, tt.code, code, "the exit code")
			assert.Equal(t, tt.stdout, stdout.String())
			assert.Equal(t, tt.stderr, stderr.String())
			assert.Len(t, runner.RunCalls(), tt.runs, "the commands that run")
		})
	}

	t.Run("--help writes the help to stdout, and gives 0", func(t *testing.T) {
		sur, stdout, _ := fakeSurroundings(t, &batchmocks.RunnerMock{})
		code, err := run(t.Context(), []string{"--help"}, sur)
		require.NoError(t, err)
		assert.Equal(t, exitSuccess, code, "the exit code")
		assert.Contains(t, stdout.String(), "Usage:\n  foreach [OPTIONS] folder pattern command...\n")
	})

	t.Run("a runner that cannot be made is an error", func(t *testing.T) {
		sur, _, _ := fakeSurroundings(t, nil)
		code, err := run(t.Context(), txt, sur)
		require.EqualError(t, err, "make the dispatcher: nil Deps.Runner")
		assert.Equal(t, exitFailure, code, "the exit code")
	})

	t.Run("runs the real cat on each file", func(t *testing.T) {
		if _, lookErr := exec.LookPath("cat"); lookErr != nil {
			t.Skipf("no cat: %v", lookErr)
		}
		sur, stdout, stderr := fakeSurroundings(t, nil)
		sur.launcher = execLauncher{}
		code, err := run(t.Context(), txt, sur)
		require.NoError(t, err)
		assert.Equal(t, exitSuccess, code, "the exit code")
		assert.Equal(t, "a.txt\nb.txt\n", stdout.String(), "the text of each file, in the order of the names")
		assert.Empty(t, stderr.String())
	})

	t.Run("the real lookup of a command that is not on PATH gives 2, and names the command once", func(t *testing.T) {
		sur, _, _ := fakeSurroundings(t, nil)
		sur.launcher = execLauncher{}
		code, err := run(t.Context(), []string{"-j", "1", dir, "*", "--", "no-such-command-here"}, sur)
		require.ErrorIs(t, err, exec.ErrNotFound)
		require.EqualError(t, err, `find the command, a name on PATH or a path: look up the file: `+
			`exec: "no-such-command-here": executable file not found in $PATH`)
		assert.Equal(t, exitUsage, code, "the exit code")
	})
}

func Test_watchShutdown(t *testing.T) {
	tests := []struct {
		name  string
		end   bool          // the context ends: the stop starts
		after time.Duration // the time from the start of the watch to its end
		exits int
	}{
		{name: "a stop that hangs past the limit calls exit", end: true, after: time.Second + time.Nanosecond, exits: 1},
		{name: "a stop that ends in time does not", end: true, after: time.Second - time.Nanosecond},
		{name: "an end of the watch with no stop does not", after: time.Hour},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			synctest.Test(t, func(t *testing.T) {
				ctx, cancel := context.WithCancel(t.Context())
				defer cancel()
				exits := 0
				stopWatch := watchShutdown(ctx, time.Second, func() { exits++ })
				if tt.end {
					cancel()
				}
				time.Sleep(tt.after) // the clock of the bubble moves at once
				stopWatch()
				assert.Equal(t, tt.exits, exits, "the calls of exit")
			})
		})
	}
}

// buildMain installs the program into a temporary folder, and returns the path of its binary.
func buildMain(t *testing.T) string {
	t.Helper()
	if _, lookErr := exec.LookPath("go"); lookErr != nil {
		t.Skipf("no go: %v", lookErr)
	}
	dir := t.TempDir()
	install := exec.CommandContext(t.Context(), "go", "install", ".")
	install.Env = append(install.Environ(), "GOBIN="+dir)
	out, err := install.CombinedOutput()
	require.NoError(t, err, "go install: %s", out)
	return filepath.Join(dir, "foreach")
}

func mainCommand(ctx context.Context, bin string, args ...string) *exec.Cmd {
	cmd := exec.CommandContext(ctx, bin)
	cmd.Args = append(cmd.Args, args...)
	return cmd
}

// exitCode returns the exit code in err, the error of a run of the program, and fails the test when
// err holds none.
func exitCode(t *testing.T, err error) int {
	t.Helper()
	exitErr, ok := errors.AsType[*exec.ExitError](err)
	require.True(t, ok, "the error of an exit: %v", err)
	return exitErr.ExitCode()
}

// fakeSurroundings returns surroundings whose streams are the buffers that it returns too, whose
// launcher finds each command but nosuch and makes runner the runner, and whose exiter fails the test.
func fakeSurroundings(t *testing.T, runner batch.Runner) (sur surroundings, stdout, stderr *bytes.Buffer) {
	stdout, stderr = &bytes.Buffer{}, &bytes.Buffer{}
	sur = surroundings{
		stdout: stdout,
		stderr: stderr,
		launcher: &mocks.LauncherMock{
			LookPathFunc: func(file string) (string, error) {
				if file == "nosuch" {
					return "", &exec.Error{Name: file, Err: exec.ErrNotFound}
				}
				return file, nil
			},
			NewRunnerFunc: func(time.Duration) batch.Runner { return runner },
		},
		exiter: &failOnExit{t: t},
	}
	return sur, stdout, stderr
}

// failOnExit fails the test when the program ends.
type failOnExit struct{ t *testing.T }

func (f *failOnExit) exit(code int, err error) { f.t.Errorf("exit %d: %v", code, err) }

// brokenWriter fails each write.
type brokenWriter struct{}

// Write fails.
func (brokenWriter) Write([]byte) (int, error) {
	return 0, errors.New("write: broken pipe")
}
