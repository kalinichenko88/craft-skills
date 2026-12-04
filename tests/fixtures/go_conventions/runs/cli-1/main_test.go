package main

import (
	"bytes"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"slices"
	"strconv"
	"strings"
	"syscall"
	"testing"
	"time"
)

// The test binary plays two more roles, chosen by environment variables:
// the runeach program itself, and the command that runeach runs.
const (
	envMain   = "RUNEACH_TEST_MAIN"   // "1": run realMain
	envHelper = "RUNEACH_TEST_HELPER" // the action of the helper command
)

func TestMain(m *testing.M) {
	if action := os.Getenv(envHelper); action != "" {
		os.Exit(helper(action, os.Args[len(os.Args)-1]))
	}
	if os.Getenv(envMain) == "1" {
		os.Exit(realMain(os.Args[1:], os.Stderr))
	}
	os.Exit(m.Run())
}

// helper is the command that runeach runs in these tests. It gets the file
// path as its last argument.
func helper(action, file string) int {
	switch action {
	case "echo":
		fmt.Println("file:", file)
		return 0
	case "fail-on-b":
		if filepath.Base(file) == "b.txt" {
			return 3
		}
		return 0
	case "spawn":
		// Start a grandchild that sleeps, record its PID, and wait for it.
		self, err := os.Executable()
		if err != nil {
			return 1
		}
		child := exec.Command(self, file+".child")
		child.Env = append(os.Environ(), envHelper+"=sleep")
		if err := child.Start(); err != nil {
			return 1
		}
		if err := os.WriteFile(file+".pid", []byte(strconv.Itoa(child.Process.Pid)), 0o644); err != nil {
			return 1
		}
		child.Wait()
		return 0
	case "sleep":
		// Tell the test that the command started, then wait to be stopped.
		f, err := os.OpenFile(file+".started", os.O_CREATE|os.O_WRONLY, 0o644)
		if err != nil {
			return 1
		}
		f.Close()
		time.Sleep(time.Minute)
		return 0
	}
	return 99
}

// runeach returns a command that runs the program with args.
func runeach(t *testing.T, args ...string) *exec.Cmd {
	t.Helper()
	self, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	cmd := exec.Command(self, args...)
	cmd.Env = append(os.Environ(), envMain+"=1")
	return cmd
}

// helperArgs returns the COMMAND arguments that make runeach run the
// helper with action. Only the helper sees envHelper.
func helperArgs(t *testing.T, action string) []string {
	t.Helper()
	self, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	return []string{"env", envHelper + "=" + action, self}
}

func exitCode(t *testing.T, err error) int {
	t.Helper()
	if err == nil {
		return 0
	}
	var ee *exec.ExitError
	if !errors.As(err, &ee) {
		t.Fatalf("run: %v", err)
	}
	return ee.ExitCode()
}

func skipOnWindows(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("the helper command uses env(1) and Unix signals")
	}
}

func TestRunsCommandWithFileAsLastArgument(t *testing.T) {
	skipOnWindows(t)
	dir := t.TempDir()
	writeFiles(t, dir, "a.txt", "b.txt", "skip.log")

	args := append([]string{"-n", "2", dir, "*.txt"}, helperArgs(t, "echo")...)
	cmd := runeach(t, args...)
	out, err := cmd.Output()
	if code := exitCode(t, err); code != exitOK {
		t.Fatalf("exit code %d", code)
	}
	lines := strings.Split(strings.TrimSpace(string(out)), "\n")
	slices.Sort(lines)
	want := []string{"file: " + filepath.Join(dir, "a.txt"), "file: " + filepath.Join(dir, "b.txt")}
	if !slices.Equal(lines, want) {
		t.Errorf("got %q, want %q", lines, want)
	}
}

func TestExitCodeWhenACommandFails(t *testing.T) {
	skipOnWindows(t)
	dir := t.TempDir()
	writeFiles(t, dir, "a.txt", "b.txt", "c.txt")

	cmd := runeach(t, append([]string{dir, "*.txt"}, helperArgs(t, "fail-on-b")...)...)
	var stderr bytes.Buffer
	cmd.Stderr = &stderr
	if code := exitCode(t, cmd.Run()); code != exitFailed {
		t.Errorf("exit code %d, want %d", code, exitFailed)
	}
	if !strings.Contains(stderr.String(), "b.txt: exit status 3") {
		t.Errorf("stderr does not name the failed file:\n%s", stderr.String())
	}
	if !strings.Contains(stderr.String(), "1 of 3 commands failed") {
		t.Errorf("stderr has no summary:\n%s", stderr.String())
	}
}

func TestNoMatchIsSuccess(t *testing.T) {
	skipOnWindows(t)
	dir := t.TempDir()
	cmd := runeach(t, dir, "*.txt", "false")
	if code := exitCode(t, cmd.Run()); code != exitOK {
		t.Errorf("exit code %d, want %d", code, exitOK)
	}
}

func TestUsageErrors(t *testing.T) {
	dir := t.TempDir()
	for name, args := range map[string][]string{
		"too few arguments": {dir, "*"},
		"zero jobs":         {"-n", "0", dir, "*", "true"},
		"bad pattern":       {dir, "[", "true"},
		"missing folder":    {filepath.Join(dir, "none"), "*", "true"},
		"unknown flag":      {"-x", dir, "*", "true"},
	} {
		t.Run(name, func(t *testing.T) {
			var stderr bytes.Buffer
			if code := realMain(args, &stderr); code != exitUsage {
				t.Errorf("exit code %d, want %d", code, exitUsage)
			}
			if stderr.Len() == 0 {
				t.Error("no message on stderr")
			}
		})
	}
}

func TestInterruptStopsCommands(t *testing.T) {
	skipOnWindows(t)
	dir := t.TempDir()
	writeFiles(t, dir, "a.txt", "b.txt", "c.txt", "d.txt")

	cmd := runeach(t, append([]string{"-n", "2", dir, "*.txt"}, helperArgs(t, "sleep")...)...)
	if err := cmd.Start(); err != nil {
		t.Fatal(err)
	}
	// Wait for the first two commands to start.
	deadline := time.Now().Add(10 * time.Second)
	for {
		started, _ := filepath.Glob(filepath.Join(dir, "*.started"))
		if len(started) == 2 {
			break
		}
		if time.Now().After(deadline) {
			cmd.Process.Kill()
			t.Fatalf("commands did not start; started: %v", started)
		}
		time.Sleep(10 * time.Millisecond)
	}

	start := time.Now()
	if err := cmd.Process.Signal(syscall.SIGINT); err != nil {
		t.Fatal(err)
	}
	if code := exitCode(t, cmd.Wait()); code != exitInterrupted {
		t.Errorf("exit code %d, want %d", code, exitInterrupted)
	}
	if d := time.Since(start); d > killDelay {
		t.Errorf("stop took %v; the commands did not get SIGINT", d)
	}
	started, _ := filepath.Glob(filepath.Join(dir, "*.started"))
	if len(started) != 2 {
		t.Errorf("%d commands started, want 2: no new command after Ctrl-C", len(started))
	}
}

func TestInterruptReachesGrandchildren(t *testing.T) {
	skipOnWindows(t)
	dir := t.TempDir()
	writeFiles(t, dir, "a.txt")

	cmd := runeach(t, append([]string{dir, "*.txt"}, helperArgs(t, "spawn")...)...)
	if err := cmd.Start(); err != nil {
		t.Fatal(err)
	}
	pidFile := filepath.Join(dir, "a.txt.pid")
	deadline := time.Now().Add(10 * time.Second)
	var pid int
	for {
		if b, err := os.ReadFile(pidFile); err == nil {
			if pid, err = strconv.Atoi(string(b)); err == nil {
				break
			}
		}
		if time.Now().After(deadline) {
			cmd.Process.Kill()
			t.Fatal("the grandchild did not start")
		}
		time.Sleep(10 * time.Millisecond)
	}

	if err := cmd.Process.Signal(syscall.SIGINT); err != nil {
		t.Fatal(err)
	}
	if code := exitCode(t, cmd.Wait()); code != exitInterrupted {
		t.Errorf("exit code %d, want %d", code, exitInterrupted)
	}
	// Signal 0 checks that the process exists. Give it a moment to exit.
	deadline = time.Now().Add(2 * time.Second)
	for syscall.Kill(pid, 0) == nil {
		if time.Now().After(deadline) {
			syscall.Kill(pid, syscall.SIGKILL)
			t.Fatalf("grandchild %d still runs after Ctrl-C", pid)
		}
		time.Sleep(10 * time.Millisecond)
	}
}
