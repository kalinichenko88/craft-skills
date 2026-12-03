package main

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"sync"
	"time"
)

// killDelay is the time a command has to exit after it gets SIGINT,
// before it is killed.
const killDelay = 5 * time.Second

// Result is the outcome of the command for one file.
type Result struct {
	File string
	Err  error // nil when the command exited with status 0
}

// MatchFiles returns the regular files directly in dir whose base name
// matches the glob pattern, in lexical order. It does not go into
// subdirectories.
func MatchFiles(dir, pattern string) ([]string, error) {
	if _, err := filepath.Match(pattern, ""); err != nil {
		return nil, fmt.Errorf("bad pattern %q: %w", pattern, err)
	}
	entries, err := os.ReadDir(dir)
	if err != nil {
		return nil, err
	}
	var files []string
	for _, e := range entries {
		if !e.Type().IsRegular() {
			continue
		}
		if ok, _ := filepath.Match(pattern, e.Name()); ok {
			files = append(files, filepath.Join(dir, e.Name()))
		}
	}
	return files, nil
}

// RunAll calls run once for each file, with at most n calls at the same
// time. When ctx is cancelled, it starts no more calls; the files that it
// did not start get ctx's error. The results are in the order of files.
func RunAll(ctx context.Context, files []string, n int, run func(context.Context, string) error) []Result {
	results := make([]Result, len(files))
	slots := make(chan struct{}, n)
	var wg sync.WaitGroup
	for i, f := range files {
		results[i].File = f
		select {
		case slots <- struct{}{}:
		case <-ctx.Done():
		}
		if ctx.Err() != nil {
			results[i].Err = ctx.Err()
			continue
		}
		wg.Go(func() {
			defer func() { <-slots }()
			results[i].Err = run(ctx, f)
		})
	}
	wg.Wait()
	return results
}

// Command returns a run function for RunAll. It runs name with args and
// the file path as the last argument. The command writes to the standard
// output and error of this process and reads no input. When ctx is
// cancelled, the command gets SIGINT, and SIGKILL after killDelay. On Unix,
// SIGINT goes to the process group of the command, so it reaches the
// processes that the command started too.
func Command(name string, args ...string) func(context.Context, string) error {
	return func(ctx context.Context, file string) error {
		cmd := exec.CommandContext(ctx, name, append(append([]string{}, args...), file)...)
		cmd.Stdout = os.Stdout
		cmd.Stderr = os.Stderr
		setCancel(cmd)
		cmd.WaitDelay = killDelay
		return cmd.Run()
	}
}
