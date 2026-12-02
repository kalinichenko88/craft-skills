// Command runeach runs a command once for each file in a folder whose name
// matches a pattern, with the path of the file as the last argument, and
// runs at most N commands at the same time.
//
// Usage:
//
//	runeach [-n N] DIR PATTERN COMMAND [ARG...]
//
// Exit status: 0 when each command exited with status 0 (also when no file
// matches), 1 when one or more commands failed, 2 on a usage error, 130
// when Ctrl-C (SIGINT) or SIGTERM stopped the run.
package main

import (
	"context"
	"flag"
	"fmt"
	"io"
	"os"
	"os/signal"
	"runtime"
	"syscall"
)

const (
	exitOK          = 0
	exitFailed      = 1
	exitUsage       = 2
	exitInterrupted = 130
)

func main() {
	os.Exit(realMain(os.Args[1:], os.Stderr))
}

func realMain(args []string, stderr io.Writer) int {
	fs := flag.NewFlagSet("runeach", flag.ContinueOnError)
	fs.SetOutput(stderr)
	n := fs.Int("n", runtime.NumCPU(), "run at most `N` commands at the same time")
	fs.Usage = func() {
		fmt.Fprintln(stderr, "usage: runeach [-n N] DIR PATTERN COMMAND [ARG...]")
		fmt.Fprintln(stderr, "PATTERN is a glob (path/filepath.Match) on the file name; quote it.")
		fs.PrintDefaults()
	}
	if err := fs.Parse(args); err != nil {
		if err == flag.ErrHelp {
			return exitOK
		}
		return exitUsage
	}
	if fs.NArg() < 3 {
		fs.Usage()
		return exitUsage
	}
	if *n < 1 {
		fmt.Fprintln(stderr, "runeach: -n must be 1 or more")
		return exitUsage
	}
	dir, pattern, command := fs.Arg(0), fs.Arg(1), fs.Args()[2:]

	files, err := MatchFiles(dir, pattern)
	if err != nil {
		fmt.Fprintln(stderr, "runeach:", err)
		return exitUsage
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	results := RunAll(ctx, files, *n, Command(command[0], command[1:]...))

	failed := 0
	for _, r := range results {
		if r.Err != nil {
			failed++
			fmt.Fprintf(stderr, "runeach: %s: %v\n", r.File, r.Err)
		}
	}
	switch {
	case ctx.Err() != nil:
		fmt.Fprintln(stderr, "runeach: interrupted")
		return exitInterrupted
	case failed > 0:
		fmt.Fprintf(stderr, "runeach: %d of %d commands failed\n", failed, len(results))
		return exitFailed
	}
	return exitOK
}
