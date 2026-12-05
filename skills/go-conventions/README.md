# craft:go-conventions

Go code in the house stack and layout, behind a lint gate that a machine
checks. A codebase that consistently does otherwise wins: the agent matches
it and says so.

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
- **The code.** A file holds one thing, in a fixed order. A name is exported
  only for a caller outside its package; constructors are `New`, `NewX` and
  `newX`; methods take a pointer receiver; a function with no `ctx` takes at
  most three parameters. An empty branch, an ignored error and a field of a
  config each get a comment. A wrapped error names its step and its object,
  with no "failed to". A decoder rejects unknown fields, and an invalid
  value gives an error. A CLI tool writes `error:` and `warning:` lines, and
  a service sets up lgr with milliseconds and a stack trace on errors.
- **A program.** `program.md` holds the steps of `main`: a `run` function,
  the check of the options right after the parse, the listener bound before
  the server serves, and a limit of about 5 seconds on each wait of the
  stop.
- **The lint gate.** `golangci.yml`, a config of golangci-lint v2 with 45
  linters and the formatters gofmt and goimports. The agent copies it as
  `.golangci.yml` into a module that has no config of golangci-lint in its
  folder or in a folder above it. Zero issues is the gate.
- **The check.** A `check` target in the Makefile, or the steps that an
  existing one lacks: the format, the linter at a pinned release,
  `go test -race`, and a check that `go generate` changes no file. The pin
  is one release, as `vX.Y.Z`, and CI, when the module has it, pins the same
  release. A pin of v1 moves to the latest release, and a pin of v2 as
  `vX.Y` to the latest patch of that `vX.Y`. A pin whose release an older Go
  built than the module's moves to the latest release too, and
  `lint-install` stops when the download of the install script fails. Each flag that only v1 has
  changes to its v2 form, in CI and in the Makefile. The agent converts a
  config of v1 with `golangci-lint migrate` and the migration guide, and
  copies back its comments. Each enabled linter that the pinned release has
  under no name leaves the config, with its reason. Last, the agent checks the config
  with `golangci-lint config verify`.

Each candidate rule of the conventions document behind the skill has a line
in `tests/go_conventions_rules.txt`, with the file where it goes, how the
eval checks it, and its result.

## The counts

`tests/go_conventions_eval.sh` gave Opus 5.5 two tasks, 10 times with no
skill on 2026-12-02 and 10 times with it on 2026-12-03: `service`, an HTTP
service that keeps bookmarks in SQLite, and `cli`, a tool that runs a
command on each file of a folder, at most N at a time. The skill loaded in
each run with it. The runs that break each house choice, of 10:

| Line of the inventory | `service`, no skill | `service`, skill | `cli`, no skill | `cli`, skill |
| --- | --- | --- | --- | --- |
| `go-flags` | 10 | 0 | 10 | 0 |
| `lgr` | 10 | 0 | | |
| `routegroup` | 10 | 0 | | |
| `rest` | 1 (10) | 0 | | |
| `testify` | 10 | 0 | 10 | 0 |
| `moq` | 0 of 0 | 0 of 10 | 0 of 0 | 0 of 9 |
| `boundary-interface` | 10 | 0 (3) | 0 (10) | 0 (1) |
| `consumer-interface` | 10 | 0 (3) | 0 (10) | 0 (1) |
| `check-target` | 10 | 0 | 10 | 0 |
| `lint-clean` | 10 | 0 | 10 | 0 |

An empty cell is a house choice that the task does not exercise. No run
broke the other 11 house choices of the two tasks, as no `vendor/`, no
logger in a CLI tool, gofmt and the layout. The 40 house choices that a
linter checks count in `lint-clean`. A number in brackets is the count after
a read of the code, where the eval counts otherwise:

- `rest`: no run with no skill has middleware or an access log, but the
  judge broke only 1 of the 10.
- `boundary-interface` and `consumer-interface`: the judge kept a clock that
  the code reads with `time.Now()`, and commands that the code starts with
  `exec.CommandContext`, with no interface.

The check of `moq` reads the mocks: a mock of another tool breaks it, and so
does a mock of moq whose interface no `go:generate` line of moq names. A run
with no mock gives no result, so its row counts only the runs with a mock.

`lint-clean` reads the lint with the module's own config when that config
enables each linter and formatter of the skill's config, else the lint with
the skill's config. Each run with the skill has such a config. In 4 runs of
`cli` with the skill, the skill's config gives a G204 of gosec, which the
run's own config excludes for that file alone. `lint-clean` does not see
whether an exclusion or a setting is narrow: in 1 run of `cli` with the
skill, the config sets `errcheck.exclude-functions` for the whole module, and
so hides 8 issues that the skill's config reports. The line `checked-errors`
of that run still breaks, as a lint line reads the lint with the skill's
config.

Of the practices of the conventions document, 14 have the result `kept` in
the inventory, with the count: each broke in fewer than 3 of 10 runs of each
task with the skill. No run with the skill met the case of 5 others: no run
had code for one system, an option that holds a list, a check across
settings, a test for a missing file or a secret. So the runs do not measure
`platform-files`, `option-list-delim`, `validate-settings`, `fs-errnotexist`
and `mask-secrets`. Their result stays empty, and they go to the person: a
task that meets them, or the result `out`.

## What it does not do

- **Commits and the process.** `craft:github` and craft's own process set
  them.
- **A default size.** The skill sets no limit on the length of a function, a
  file or a package. A limit of your project holds.
- **A library for retries.** The skill names none.
- **The rules that the list of pull request 2 left out.** The person
  declined 12 that the runs broke, and 43 others went out because no task of
  the eval meets them or no run met them. The result of each one in
  `tests/go_conventions_rules.txt` gives its reason.
