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

- **The stack.** go-flags, lgr, routegroup, rest, tollbooth, sqlx, errgroup,
  testify and moq. A CLI tool has no logger. An interface sits at each
  boundary, and a test runs the real store or server that it owns.
- **The layout.** `main.go` at the root or in `cmd/<name>/`, the other
  packages in `internal/`, one area to a package.
- **The code.** The order of a file, the names and the receivers, the comments
  that a reader needs, and the texts of errors and logs.
- **A side file for each moment**, which the agent reads before the first
  write of that kind: `program.md` for `main`, `tests.md`, `http.md`,
  `storage.md`, `concurrency.md` for goroutines, contexts and processes,
  `library.md`, and `release.md` for the build, CI, the image and the release.
- **The lint gate.** `golangci.yml`, a config of golangci-lint v2 with 45
  linters and the formatters gofmt and goimports. A module with no config gets
  it as `.golangci.yml`, and one with a config of v1 gets it migrated. Zero
  issues is the gate.
- **The check.** A `check` target in the Makefile: the format, the linter at
  one pinned release, `go test -race` with a time limit, and a check that
  `go generate` changes no file.
- **One Go version.** `go.mod` names it, CI and the Go image take it from
  there, and `scripts/go-version.sh` reports a machine whose Go differs.

`tests/go_conventions_rules.txt` lists each candidate rule with its file, its
check and its result. A line of the kind `choice` is a house choice of the
person, and the header of the file names the questions of the spec of #522 in
which the person made it (ADR 0014).

## The counts

`tests/go_conventions_eval.sh` gives Opus 5.5 a task, 10 times without a text
and 10 times with it. Each pair is the runs of 10 that broke the line without
its text → with it, in the task that broke it most of those that ran both
ways, from the last batch of the pull request that brought the text (#525,
#561, #578, #585, #623). Where the judge misread a run, the count is the one
after a read of the code. A count near 3 of 10 is within the noise of 10
runs.

- **`SKILL.md`, the stack and the gate:** `go-flags`, `lgr`, `routegroup`,
  `rest`, `testify`, `check-target`, `lint-clean`, `consumer-interface`,
  `sqlx`, `tollbooth` and `test-timeout` 10 → 0; `boundary-interface` 10 → 3;
  `mocks-folder` 9 → 0; `docker-mod-layer` 1 → 0; `no-logger`, `no-vendor`,
  `gofmt`, `lint-binary`, `lint-pinned-ci`, `ci-mod-cache`, `layout`,
  `package-depth`, `package-by-area`, `new-package-reason`, `testdata-place`,
  `real-dependency-test`, `test-no-outside-service` and `mock-in-package`
  0 → 0; `moq` 0 with the text, as no run without it wrote a mock.
- **`SKILL.md`, the code:** `lgr-setup` and `cli-diagnostic-lines` 10 → 0;
  `file-order` 10 → 1; `wrap-text` 10 → 4; `empty-says-why` 10 → 6;
  `error-no-failed-to` and `strict-decode` 9 → 0; `named-results` 8 → 5;
  `param-limit-no-ctx` 6 → 5; `unexported-default` 5 → 5; `fix-before-nolint`
  5 → 2; `file-concern`, `zero-defaults` and `check-names` 4 → 0;
  `component-fields` and `pointer-receiver` 4 → 1; `constructor-name` and
  `provider-interface` 3 → 0; `config-field-comment` and `reject-invalid`
  3 → 3; `log-levels` 7 → under 3; `library-logf` under 3 with the text.
- **`program.md`:** `cli-error-line` and `shutdown-limit` 10 → 0; `bind-first`
  8 → 0; `option-checks` 5 → 0; `run-main` 3 → 0.
- **`tests.md`:** `daemon-test` 10 → 0; `recorded-payloads` 9 → 0;
  `test-names` 8 → 0; `no-sleep-test` 6 → 0; `test-tables` 3 → 0;
  `testing-t-helpers` and `handler-test` 3 → 1; `real-cli-test` under 3 with
  the text.
- **`http.md`:** `handler-names`, `request-limits`, `cross-origin` and
  `security-headers` 10 → 0; `middleware-order` 6 → 0; `no-trusted-proxy`
  0 → 0.
- **`storage.md`:** `sqlite-one-conn` and `sqlite-locked-retry` 10 → 0;
  `row-structs` 5 → 0; `db-rules` 3 → 0; `sqlite-wal-busy` 2 → 0;
  `embed-assets` 0 with the text.
- **`concurrency.md`:** `retry-helper` 10 → 0; `process-stop-grace` 9 → 0;
  `process-group` 8 → 1; `no-ctx-field` 7 → 0; `timeouts-as-options` and
  `client-timeout` 5 → 0; `retry-backoff`, `parallel-limit` and
  `lookpath-start` 0 → 0.
- **`library.md`:** `library-examples` 7 → 0; `library-forgiving` 6 → 0;
  `library-flat`, `library-std-shapes` and `library-log-rarely` 3 → 0;
  `go-directive-library` 2 → 0; `library-functional-options` 1 → 0;
  `library-stdlib`, `library-opts-struct` and `library-setup-panic` 0 → 0.
- **`release.md`:** `bin-folder`, `build-rename`, `revision-var`,
  `revision-format`, `make-targets`, `version-ci-check`, `readme-options`,
  `ci-one-job`, `ci-permissions`, `ci-test-tz`, `docker-workflow`,
  `goreleaser-builds`, `changelog-app`, `readme-order` and `license` 10 → 0;
  `goreleaser` 10 → 2; `version-flag`, `binary-version-test`, `image-pin`,
  `docker-revision-arg` and `daemon-packages` 9 → 0; `ci-go-version-file`
  7 → 0; `revision-commit-time` 5 → 0; `goreleaser-check` 2 of 2 → 0;
  `docker-go-version` 8 of 9 → 6 and `ci-coverage-optional` 0 → 8, both before
  their sentence; `changelog-format` and `workflow-run-no-branch` 0 → 0;
  `go-version-local` and `workflow-run-push` have no count yet.

In the last batches of #585, `empty-says-why` broke in 8 of 10 runs of a task,
and `recorded-payloads`, `fix-before-nolint` and `param-limit-no-ctx` in 6.

The 57 lines with the result `lint` are checks of the gate, and count in
`lint-clean`. 155 lines have the result `kept`: the runs seldom broke them,
so they have no sentence, and the judge does not read them.

## What it does not do

- **Commits and the process.** `craft:github` and craft's own process set
  them.
- **A default size.** The skill sets no limit on the length of a function, a
  file or a package. A limit of your project holds.
- **A library for retries.** The skill names none.
- **The 146 candidates with the result `out`.** No task of the eval meets 100
  of them. The rest are a style with no defect, are covered by another line,
  or lost to a choice of the person. The result of each one in
  `tests/go_conventions_rules.txt` gives its reason.
