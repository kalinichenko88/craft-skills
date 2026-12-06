# Tests

Read this before you write or change a `_test.go` file. The house choices of
`SKILL.md` for tests hold too: testify, moq, and no test that starts a real
model, a paid API or a service that the test does not own.

1. A test is named `TestType_Method` for a method, `TestFunc` for an
   exported function and `Test_func` for an unexported one, as
   `TestServer_handleAdd` and `Test_run`, with `_case` at the end for a case
   that needs a test of its own. A subtest is named by a short lowercase
   sentence about the behaviour, as
   `"an empty title gets the title of the page"`, so that the name of a
   failure says what broke.
2. The cases of one behaviour go into a table: a slice of structs with a
   `name` field, one case on a line when it fits, and one `t.Run` loop over
   it. A new case is then one line.
3. A test takes what it needs from `testing.T`: `t.TempDir()` for files,
   `t.Setenv` for the environment, `t.Context()` for a context, `t.Chdir`
   for the working folder, `t.Cleanup` for each teardown, and `t.Helper()`
   in each helper; a benchmark loops with `b.Loop`. Each of them ends with
   the test, so that a test leaves nothing to the next one.
4. A test does not wait for time to pass: no `time.Sleep`, and no wait on a
   real timer, as a sleep makes the test slow, and it fails on a busy
   machine. A test of code that waits, as on a timer, a retry pause or a
   time limit, runs in `synctest.Test`, whose clock moves at once when each
   goroutine of the bubble waits. In a table, each case calls
   `synctest.Test` inside its `t.Run`: `t.Run` panics inside a bubble. Code
   that keeps the time, as the time of a new record, still reads it through
   its clock interface, as `SKILL.md` says. The clock of a bubble does not
   move while a goroutine waits on a real network or a real process, so the
   tests of steps 6 and 7 run outside one, and only there does
   `require.Eventually` wait, for a real server or tool.
5. A test of a handler calls it directly: `httptest.NewRequest`, an
   `httptest.NewRecorder`, and moq mocks of the interfaces of the server.
   A test of the routes and the middleware calls `ServeHTTP` of the whole
   handler in the same way. Such a test needs no port and no network, and
   it reaches each branch of the handler.
6. A test of a service starts it on port 0 of `127.0.0.1`, takes the
   address that it serves on from its listener or its log, waits until
   `/ping` answers, then cancels the context of the service and checks that
   it stops with no error. The test then covers the start, the routes and
   the stop of the real program.
7. The code that runs an outside tool that is easy to install, as `git`,
   `go` or `sh`, is tested with the real tool in `t.TempDir()`, and the test
   skips when `exec.LookPath` does not find the tool. A fake of the tool
   would test only what the test assumes about it. The callers of that code
   use a mock of its interface, as `SKILL.md` says.
8. A test of a client of an API or of an outside tool reads the payloads
   that the API or the tool answers from files in the `testdata/` folder of
   its package, never from strings made up in the test: a recorded answer,
   or the example of its docs when the test cannot call the real API. The
   test then checks the format that the API really sends. A test of
   another package that needs the same answer, as the test of step 6,
   keeps a copy in its own `testdata/` folder: the `testdata/` folder of a
   package is for the tests of that package only, as `SKILL.md` says.
