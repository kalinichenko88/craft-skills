# craft:go-conventions

Go code in your stack and layout, behind a lint gate that a machine checks. A
codebase that consistently does otherwise wins: the agent matches it and says
so.

## When it starts

- Before the first write or edit to a Go file, by its description, in a
  subagent too. `rules.md` holds no line for it: in the load eval on
  2026-12-02, Haiku subagents invoked it before their first write in 10 of 10
  runs of two Go tasks without one.
- The review of the architecture in `craft:review-loop`, when it runs, reads
  its rules for a branch that changes a `.go` file.
- You write or review Go code, create a module, or work in a module with no
  config of golangci-lint or no `check` target.

## What you get

- **The stack.** go-flags for the settings of a program; lgr, v0.12.4 or
  later, as the logger of a service or a daemon, and no logger in a CLI
  tool; routegroup and rest for the routes and the middleware of a service;
  testify for tests, and moq for their mocks. The agent adds a library with
  `go get <module>@latest`, never at a version from memory. An interface sits
  at each boundary, and a test runs the real store or server that it owns.
- **The layout.** The Go team's page "Organizing a Go module": `main.go` at
  the root or in `cmd/<name>/`, the other packages in `internal/`, one area
  to a package, and a new package only for one of five reasons.
- **The lint gate.** `golangci.yml`, a config of golangci-lint v2 with 45
  linters and the formatters gofmt and goimports. The agent copies it as
  `.golangci.yml` into a module that has no config of golangci-lint. Zero
  issues is the gate.
- **The check.** A `check` target in the Makefile: the format, the linter at
  a pinned version, `go test -race`, and a check that `go generate` changes
  no file.

Each candidate rule of the conventions document behind the skill has a line
in `tests/go_conventions_rules.txt`, with the file where it goes, how the
eval checks it, and its result.

## What it does not do

- **Commits and the process.** `craft:github` and craft's own process set
  them.
- **A default size.** The skill sets no limit on the length of a function, a
  file or a package. A limit of your project holds.
- **A library for retries.** The skill names none.
