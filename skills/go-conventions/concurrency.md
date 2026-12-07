# Goroutines, contexts and processes

Read this before you write or change a file that imports `context`,
`net/http`, `os/exec`, `sync` or `golang.org/x/sync/errgroup`, or that has a
`go` statement or a channel.

1. A context goes into each call as an argument, and no struct keeps one.
   A struct with a context ties each of its calls to the life of one
   request, and a caller cannot give one call a deadline of its own.
2. Each time limit, as the timeout of a request, a grace period or the
   pause between two polls, is an option or a setting with a safe default
   value. A caller then changes a limit with no change of the code.
3. Each `http.Client` has a `Timeout`. A client with none, as
   `http.DefaultClient`, waits for an answer with no limit: the docs of
   `net/http` say "A Timeout of zero means no timeout."
4. Parallel work has a limit: a buffered channel as a semaphore, or the
   `SetLimit` of a group of `golang.org/x/sync/errgroup`. With no limit,
   the work starts a goroutine, a process or a connection for each item of
   its input at once.
5. Retries go through one helper of the module, not a loop that each
   caller copies. The pause before each try doubles up to a limit. In a
   loop that runs for the life of the program, as a reconnect, the pause
   goes back to its first value after a period with no failure.
6. At start, the program finds each outside tool that it runs with
   `exec.LookPath`. A missing tool that the program needs stops the start
   with an error that names the tool. A missing optional tool turns its
   feature off with one warning, not with an error at each use.
7. A child process runs in a process group of its own, with `Setpgid` in
   its `SysProcAttr`, in a file with `//go:build unix`. A file with
   `//go:build !unix` gives the other systems the same functions, so that
   the program still builds there. The end of the context stops the whole
   group, as a `cmd.Cancel` that runs
   `syscall.Kill(-cmd.Process.Pid, syscall.SIGTERM)`. A child that is a
   shell or a tool starts children of its own, and a signal to the child
   alone leaves them running. A child that reads the terminal, as an editor
   or a pager, stays in the group of the program: in a group of its own,
   it stops at its first read of the terminal.
8. To stop a group, the program sends SIGTERM to the group, waits a grace
   period, and then sends SIGKILL to the group. `cmd.WaitDelay` alone does
   not do it: when the delay ends, it kills only the child, with
   `os.Process.Kill`.
