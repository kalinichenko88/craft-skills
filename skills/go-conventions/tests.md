# Tests

Read this before you write or change a `_test.go` file. The house choices of
`SKILL.md` for tests hold too: testify, moq, and no real model or paid API.

1. A test is named `TestType_Method` for a method and `TestFunc` for a
   function, as `TestServer_handleAdd` and `Test_run`, with `_case` at the
   end for a case that needs a test of its own. A subtest is named by a
   short lowercase sentence about the behaviour, as
   `"an empty title gets the title of the page"`, so that the name of a
   failure says what broke.
2. The cases of one behaviour go into a table: a slice of structs with a
   `name` field, one case on a line when it fits, and one `t.Run` loop over
   it. A new case is then one line.
3. A test takes what it needs from `testing.T`: `t.TempDir()` for files,
   `t.Setenv` for the environment, `t.Context()` for a context, `t.Chdir`
   for the working folder, `t.Cleanup` for each teardown, and `t.Helper()`
   in each helper. Each of them ends with the test, so that a test leaves
   nothing to the next one.
4. A test does not wait for time to pass: no `time.Sleep`, and no wait on a
   real timer. Code with a timer, a retry or a time limit runs in
   `synctest.Test`, whose clock moves at once when each goroutine of the
   bubble waits, or takes its clock through an interface. A sleep makes the
   test slow, and it fails on a busy machine. `require.Eventually` only
   waits for a real outside process, as a server that the test starts.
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
7. A test of code that runs an outside tool that is easy to install, as
   `git`, `go` or `sh`, runs the real tool in `t.TempDir()`, and skips when
   `exec.LookPath` does not find the tool. A fake of the tool would test
   only what the test assumes about it.
8. A test of a client of an API or of an outside tool reads the payloads
   that the API or the tool answers from files in the `testdata/` folder of
   its package, never from strings made up in the test: a recorded answer,
   or the example of its docs when the test cannot call the real API. The
   test then checks the format that the API really sends.
