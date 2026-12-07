# Goroutines, contexts, processes and files

Read this before you write or change a file with a `go` statement, a
channel or a type of `sync`, or a file that imports `os/exec` or writes
files.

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
   `SetLimit` of `golang.org/x/sync/errgroup` when the first error must
   stop the rest. With no limit, the work starts a goroutine, a process or
   a connection for each item of its input at once.
5. Retries go through one helper of the module, not a loop that each
   caller copies. The pause before each try doubles up to a limit, and the
   wait ends with the context. In a loop that runs for the life of the
   program, as a reconnect, the pause goes back to its first value after a
   period with no failure.
6. At start, the program finds each outside tool that it runs with
   `exec.LookPath`. A missing tool that the program needs stops the start
   with an error that names the tool. A missing optional tool turns its
   feature off with one warning, not with an error at each use.
7. A child process runs in a process group of its own, with `Setpgid` in
   its `SysProcAttr`, and the end of the context stops the whole group,
   through a `cmd.Cancel` that signals the group, as
   `syscall.Kill(-cmd.Process.Pid, syscall.SIGTERM)`. A child that is a
   shell or a tool starts children of its own, and a signal to the child
   alone leaves them running.
8. To stop a group, the program sends SIGTERM to the group, waits a grace
   period, and then sends SIGKILL to the group. `cmd.WaitDelay` alone does
   not do it: when the delay ends, it kills only the child, with
   `os.Process.Kill`.
