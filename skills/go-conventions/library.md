# A library

Read this before you write or change a module that other modules import.

1. The `go` line of `go.mod` names the release before the newest one, as
   `go 1.26.0` while Go 1.27 is the newest, and goes up only when a
   dependency needs a newer release. A user on the older of the two
   releases that the Go team supports can then build the library.
2. The library is one flat package with one job, at the root of its module.
   A part goes into a subpackage only when users import that part by
   itself, or when an import cycle forces it.
3. The library imports no logger, no router and no framework, and few
   modules past the standard library: each module that it imports goes
   into the build of each user.
4. The points of extension take the standard shapes, as an `*http.Client`
   or a middleware `func(http.Handler) http.Handler`. A user then gives
   what they already have, with no adapter.
5. The constructor takes each required value as a parameter, and each
   optional value as a functional option, `func(*T)`, that runs after the
   defaults are set. A config with many fields, or with dependencies as a
   store, goes in as one `Opts` struct, and the comment of each field gives
   its default.
6. The constructor and the options forgive a bad value: a nil gets the
   default, and a number out of range goes to the nearest end of the range.
   An option fails only on a value that would corrupt the state. This rule
   holds for the constructor and the options of a library in place of the
   rule of *Input* in `SKILL.md`, which holds for the input from outside
   the program, as a flag, a config or a request.
7. The library panics only on misuse at setup, as a required value that is
   empty, and never on an input at run time. The message names the package
   and the fix, as `store: Open got an empty path: pass the path of the
   database file`.
8. The library seldom logs: it returns errors, and logs only what an error
   cannot carry, as a try that failed and goes again. The level of the
   event starts the text, as `[DEBUG]`.
9. Each main call of the library has an `Example` function in
   `example_test.go`, with an `// Output:` comment when its output is
   fixed. `go test` then compiles each example and runs each one with an
   `// Output:` comment, and the docs show code that works.
