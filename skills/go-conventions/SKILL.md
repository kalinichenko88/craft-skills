---
name: go-conventions
description: Use when writing or reviewing Go code — before each write or edit of a `.go` file, at `go mod init`, or in a module with no `.golangci.yml` or no `check` target.
---

# Go conventions

A codebase that consistently does otherwise wins — match it and say so.

| Moment | What must happen | Read first |
| --- | --- | --- |
| Each write or edit of a `.go` file | The code keeps the house choices: the libraries, the tests, the interfaces, the layout, the files, the types and the errors | *The house choices* below |
| Each write or edit of a `main` package | `main` follows the steps of `program.md` | `program.md` in this skill's base directory |
| Each write or edit of a `_test.go` file | The test follows the steps of `tests.md` | `tests.md` in this skill's base directory |
| Each write or edit of a file that imports `net/http` | A server follows the steps of `http.md` | `http.md` in this skill's base directory |
| Each write or edit of a file that imports `database/sql`, `github.com/jmoiron/sqlx` or a SQL driver | The store follows the steps of `storage.md` | `storage.md` in this skill's base directory |
| Each write or edit of a file that imports `context`, `net/http`, `os/exec`, `sync` or `golang.org/x/sync/errgroup`, or that has a `go` statement or a channel | The code follows the steps of `concurrency.md` | `concurrency.md` in this skill's base directory |
| Each write or edit in a library: a module with no `main` package, for other modules to import | The library follows the steps of `library.md` | `library.md` in this skill's base directory |
| Each write or edit of a Makefile, a workflow, a Dockerfile or a GoReleaser config, and before a push of a version tag | The build, CI, the image and the release follow the steps of `release.md` | `release.md` in this skill's base directory |
| `go mod init`, or a module with no config of golangci-lint or no `check` target | The module gets what it lacks of the lint config and the `check` target, the check gives zero issues, and `config verify` gives no error | *The check of a module* below |

## The house choices

With *Who chooses the technologies* of `craft:architecture`: when the person
answers no, a library below is your pick; when the person answers yes, it is
the first option of its question. Each library comes in with
`go get <module>@latest`.

- **A program with settings** reads them with `github.com/jessevdk/go-flags`.
- **A service or a daemon** logs with `github.com/go-pkgz/lgr`, v0.12.4 or
  later: `main` sets it up with
  `lgr.SetupStdLogger(lgr.Msec, lgr.LevelBraces, lgr.StackTraceOnError)`,
  and adds `lgr.Debug`, `lgr.CallerFile` and `lgr.CallerFunc` in debug mode.
  The code calls the standard `log.Printf` with the level of the event in
  the text: `[ERROR]` for a failure that stops a request or the program,
  `[WARN]` for a retry, and `[INFO]` or `[DEBUG]` for the rest.
- **A CLI tool** has no logger, not even the standard `log`: its
  result goes to stdout, and its messages go to stderr. Each diagnostic is
  a short line that starts with `error:` or `warning:`.
- **A library** takes its logger as an interface with the one method `Logf`,
  and logs nothing when it gets none.
- **A service with routes** registers them with
  `github.com/go-pkgz/routegroup`, not on a bare `http.ServeMux`, and takes
  its middleware, the access log too, from `github.com/go-pkgz/rest`, and
  its rate limit from `github.com/didip/tollbooth/v8`.
- **A store with SQL** runs its plain SQL through `github.com/jmoiron/sqlx`.
- **Parallel work** takes its limit from the `SetLimit` of
  `golang.org/x/sync/errgroup`, or from a buffered channel.
- **A retry** gets no library.
- **A test** uses `github.com/stretchr/testify`: `require` where a failure
  ends the test, as an error or a precondition, and `assert` for values. A
  mock comes from `github.com/matryer/moq`, a tool of the module
  (`go get -tool github.com/matryer/moq@latest`), through a line
  `//go:generate go tool moq -out mocks/<name>.go -pkg mocks -skip-ensure . <interface>:<Name>Mock`
  above the interface, with the name of the interface in snake case as
  `<name>`: one file for each interface, in a `mocks/` folder beside its
  package. With `-skip-ensure` the mock does not import that package for a
  check of the interface, and `<Name>Mock` gives the mock of an unexported
  interface an exported name. When a test inside the package of an
  interface uses its mock, and the methods of the interface use a type of
  that package, the mock goes into a `_test.go` file of that package
  instead: a mock in `mocks/` would import the package, and that test could
  not import the mock. Only a trivial collaborator gets a fake by hand.
- **No test** starts a real model, a paid API or a service that the test
  does not own.
- **A dependency across a boundary**, as a store, an external API, the start
  of a process or the clock, gets an interface, not a function value as `now
  func() time.Time`. The package that calls the dependency declares the
  interface, with only the methods that it uses: the interface is the seam
  that the tests of that package need. When one package provides several
  implementations, the interface sits beside them in that package, and its
  callers declare none. Pure functions and values, which cross no boundary,
  get none. The dependency itself is tested for real: SQLite in a temporary
  folder, a server of `httptest`.
- **The layout** follows the Go team's page "Organizing a Go module":
  `main.go` at the root, or `cmd/<name>/main.go` for several programs; the
  other packages in `internal/<area>/`; a package that other modules import
  in a folder of its own at the root; no `pkg/`. A package owns one area,
  never a technical layer as `models`, `services` or `utils`. It sits one
  level down in `internal/`, two for a subsystem with areas of its own,
  three at most. A `testdata/` folder sits in the package that reads it.
- **A new package** comes only for one of five reasons: its own state or
  dependency, as a library, a database or a protocol; a boundary with the
  OS, as processes, files, a terminal or the network; a piece that a second
  consumer needs, out of a package about something else; an import cycle to
  break; or other modules that import it. Else the code goes into a new file
  of a package that exists.
- **A file** holds one thing, as a type with its methods or one stage of a
  pipeline. Its parts go in this order: constants and variables, the
  interfaces that it consumes, the main type and its constructor, its
  methods in the order of their calls, and helpers last.
- **A name** is exported only when code outside its package uses it. A
  component keeps its fields unexported. A config or a value type exports
  its fields, as its callers fill them in or read them.
- **A constructor** is `New` for the main type of a package, `NewX` for its
  other types and `newX` for an unexported type. A method that checks a
  value is `validate` or `CheckX`, and a method that fills in the defaults
  is `withDefaults`.
- **A zero value** means that the field is not set: it takes the default,
  which `withDefaults` or a getter fills in, and a nil seam means the real
  implementation. Each field of a config or a state struct has a short
  comment at the end of its line: its unit, its default or the meaning of
  zero.
- **A method** has a pointer receiver, and a value receiver only for a
  small value that never changes.
- **A function** with no `ctx` parameter takes at most three parameters.
  Its results have names only to tell apart two results of the same type,
  or for a deferred function that sets the error.
- **A default case** that does nothing and an ignored error each have a
  comment with the reason.
- **An error that wraps another** names the step that failed and its
  object, as `fmt.Errorf("open store %s: %w", path, err)`. Its text has no
  "failed to", "error", "can't" or "unable to": the wrap already says that
  the step failed.
- **Input** from outside is checked where it comes in. A decoder rejects
  unknown fields, with `DisallowUnknownFields` for JSON and
  `KnownFields(true)` for YAML, so that a misspelt field gives an error, not
  a zero value. A value that is set and invalid gives an error, never a
  default in its place.
- **Lint and format** go through golangci-lint v2 and the config of this
  skill, with gofmt -s and goimports as its formatters. Zero issues is the
  gate, as *The check of a module* sets it up. An issue is fixed in the
  code, and only a false finding goes out
  through its narrowest exclusion in the module's config of golangci-lint, a
  rule of the linter or a path, with the reason in a comment, or in the
  commit message for a `.golangci.json`. The linter leaves only when no
  exclusion stops it.
- **Modules** stay out of the repository: no `vendor/`. CI caches them
  through `actions/setup-go`, and a Dockerfile downloads them in a layer of
  their own.
- **Sizes** are the project's: this skill sets no limit on the length of a
  function, a file or a package.

## The check of a module

For a new module, or a module with no config of golangci-lint or no `check`
target, follow these steps. For a `.golangci.json`, which holds no comment,
each reason that a step puts in a comment goes in the commit message.

1. With no config of golangci-lint in the module's folder or in a folder
   above it in the repository (`.golangci.yml`, `.golangci.yaml`,
   `.golangci.toml` or `.golangci.json`), copy `golangci.yml` of this
   skill's base directory to `.golangci.yml` in the module's folder, with
   the path of the module from `go.mod` in the place of
   `example.com/module`. An existing config stays.
2. Give the Makefile in the module's folder a `check` target, or add to the
   one that exists the steps that it lacks: the format, `golangci-lint run`,
   `go test -race -count=1 -timeout=5m ./...`, and `go generate ./...` with
   a check that it changed no file. In a Makefile above the module, each
   step runs in the module's folder, as `cd <dir> && ...`. CI, when the
   module has it, runs `go test` with the same flags.
3. Pin one release of golangci-lint, as `vX.Y.Z`, the same in the Makefile
   and in CI when the module has CI, never `latest` or `vX.Y`. Where none is
   pinned, or the pin is of v1, look up its latest release. For a pin of v2
   as `vX.Y`, look up the latest patch of that `vX.Y`. Install the released
   binary with `lint-install` of the fragment below, not with `go install`
   or `go tool`. When `golangci-lint version` then names an older Go release
   than `go version` in the module's folder, as go1.25 against go1.27 but
   not go1.27.0 against go1.27.4, move the pin to the latest release: a
   release that an older Go built gives a typecheck issue on each import of
   the standard library. When the latest release is older too, keep it, and
   say in the report that these issues stay until a release that the new Go
   built. A release of
   v2 takes no flag that only v1 has, as `--out-format`: change each such
   flag in CI and in the Makefile as the migration guide of golangci-lint
   says. A linter of a config of v2 that the pinned release does not have
   leaves the config, with the reason in a comment.
4. With a pin of v2 and a config of v1, with no `version: "2"`, convert the
   config with `golangci-lint migrate`:
   - When `migrate` stops, its error names each key or value that it does
     not take. Take each such key or value out of the config of v1, but not
     its comments, and run `migrate` again. Then put into the new config the
     v2 form that the migration guide gives for each key or value that you
     took out. A setting goes in under the v2 name of its linter, as `mnd`
     for `gomnd`.
   - The new config has no comments: copy them back from the backup that
     `migrate` leaves beside the config, with `.bck` before the extension of
     the config, as `.golangci.bck.yml`.
   - With no warning, `migrate` drops each linter that the pinned release
     has under no name, as `golint`. Each such linter that the backup enables
     gets a comment in the new config with its reason.
   - Then delete the backup.
5. Run the check and `golangci-lint config verify` before the work is done:
   zero issues, and no error. `golangci-lint run` passes over a key, or a
   value of a setting, that the pinned release does not take, but
   `config verify` names it. golangci-lint-action runs `config verify` by
   default. Each key or value that `config verify` names goes where the docs
   of golangci-lint put it for the pinned release, as gci under
   `formatters.settings`.

Use this fragment, written from the docs of golangci-lint and of Go.
`lint-install` downloads the install script of the pinned tag before it runs
it, so that a failed download stops it. Put the release that step 3 gives in
the place of `vX.Y.Z`:

```make
# the release of golangci-lint that check needs; lint-install installs it
GOLANGCI_LINT_VERSION := vX.Y.Z
# the folder that lint-install puts golangci-lint in; it must be first on PATH
GOLANGCI_LINT_DIR ?= $(shell go env GOPATH)/bin
# the name and the checksum of each Go file, to see what go generate changes
GO_SUMS = find . -name '*.go' -type f -exec cksum {} + | sort

.PHONY: check lint-install

check:
	@[ "$$(golangci-lint version --short)" = "$(GOLANGCI_LINT_VERSION:v%=%)" ] || \
	  { echo "golangci-lint on PATH is not $(GOLANGCI_LINT_VERSION): run make lint-install, with $(GOLANGCI_LINT_DIR) first on PATH"; exit 1; }
	golangci-lint fmt --diff
	golangci-lint run --max-issues-per-linter=0 --max-same-issues=0
	go test -race -count=1 -timeout=5m ./...
	@before=$$($(GO_SUMS)); go generate ./... || exit 1; \
	  [ "$$($(GO_SUMS))" = "$$before" ] || { echo "go generate changed files: commit what it writes"; exit 1; }

lint-install:
	script=$$(curl -sSfL https://raw.githubusercontent.com/golangci/golangci-lint/$(GOLANGCI_LINT_VERSION)/install.sh) && \
	  printf '%s\n' "$$script" | sh -s -- -b $(GOLANGCI_LINT_DIR) $(GOLANGCI_LINT_VERSION)
```
