# A program

Read this before you write or change the `main` of a program: its start, its
options or its stop. The steps go in the order of `main`.

1. `main` calls a `run` function that holds the work and its cleanup, and
   exits with what `run` returns: the deferred cleanup of `run` then runs
   before the exit, and a test can call `run`. In a CLI tool, `main` writes
   the error of `run` one time, as `error: <message>` on stderr, and no other
   code writes it.
2. Right after the parse, methods of the options struct check the options.
   Each error names the problem and the fix, as
   `--port is 70000: give a port from 1 to 65535`.
3. A server binds its listener with `net.Listen` first, and then serves on
   it: an address that is in use then fails the start, not a goroutine
   later.
4. Each wait of the stop has a time limit of about 5 seconds: `Shutdown`
   gets a context from `context.WithTimeout`, and a wait for goroutines ends
   at a timer. The program then stops when one of its parts hangs.
