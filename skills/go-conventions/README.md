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
  tool; routegroup, rest and tollbooth for the routes, the middleware and
  the rate limit of a service; sqlx for SQL; errgroup for the limit of
  parallel work; testify for tests, and moq for
  their mocks, in a `mocks/` folder beside the package of each interface,
  or in a `_test.go` file of that package where `mocks/` gives an import
  cycle.
  The agent adds a library with `go get <module>@latest`, never at a
  version from memory. An interface sits at each boundary, and a test runs
  the real store or server that it owns.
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
- **Tests.** `tests.md`: the names of tests and subtests, a table for the
  cases of one behaviour, the helpers of `testing.T`, no test that waits
  for time to pass, a handler called with a recorder, a service started on
  a free port, a real outside tool, and the payloads of an API in
  `testdata/`.
- **An HTTP server.** `http.md`: the limits of a request, the security
  headers, the cross-origin protection, the real IP only from a listed
  proxy, the order of the middleware, and the names of the handlers.
- **Storage.** `storage.md`: the rules of the data in the schema, WAL, a
  busy timeout, one connection and a lock in a SQLite store, a retry of a
  locked write, unexported row structs, and the schema and the default
  files that the program ships in the binary through `//go:embed`.
- **Goroutines, contexts and processes.** `concurrency.md`: a
  context as an argument and never in a struct, each time limit as an
  option or a setting with a safe default, a timeout on each HTTP client, a limit on
  parallel work, one retry helper with a pause that doubles, the outside
  tools found at start, and a process group for each child, which the
  program stops with SIGTERM, a grace period, then SIGKILL.
- **A library.** `library.md`: the `go` line one release behind the newest,
  one flat package, few dependencies, the standard shapes as points of
  extension, functional options or an `Opts` struct, a constructor that
  forgives a bad value, a panic only on misuse at setup, few logs, and
  `Example` functions.
- **The build and the release.** `release.md`: the targets of the Makefile,
  a binary in `.bin/` that a build renames over the old one, a version made
  of the tag or the branch, the short hash and the time of the commit,
  `--version` and its test, one CI job with read-only permissions and the
  Go of `go.mod`, tests outside UTC, each image pinned by its digest and
  built on native runners after each build that a push started and that
  passed, GoReleaser v2 with deb and rpm packages and a Homebrew cask,
  `goreleaser check`, the order of the README, a `LICENSE` or a question
  to the person for one, and a `CHANGELOG.md`. `go.mod` is the one source
  of the Go version: CI and the Go image take it from there, and
  `scripts/go-version.sh` reports a machine whose Go differs from it.
- **The lint gate.** `golangci.yml`, a config of golangci-lint v2 with 45
  linters and the formatters gofmt and goimports. The agent copies it as
  `.golangci.yml` into a module that has no config of golangci-lint in its
  folder or in a folder above it. Zero issues is the gate.
- **The check.** A `check` target in the Makefile, or the steps that an
  existing one lacks: the format, the linter at a pinned release,
  `go test -race` with a time limit, and a check that `go generate`
  changes no file. The pin
  is one release, as `vX.Y.Z`, and CI, when the module has it, pins the same
  release. A pin of v1 moves to the latest release, and a pin of v2 as
  `vX.Y` to the latest patch of that `vX.Y`. A pin whose release an older Go
  built than the one of `go version` moves to the latest release too, and
  `lint-install` stops when the download of the install script fails. Each
  flag that only v1 has changes to its v2 form, in CI and in the Makefile.
  The agent converts a
  config of v1 with `golangci-lint migrate` and the migration guide, and
  copies back its comments. Each enabled linter that the pinned release has
  under no name leaves the config, with its reason. Last, the agent checks the config
  with `golangci-lint config verify`.

Each candidate rule of the conventions document behind the skill has a line
in `tests/go_conventions_rules.txt`, with the file where it goes, how the
eval checks it, and its result. A line of the kind `choice` is a house
choice of the person, and the header of the file names the questions of
the spec of #522 in which the person made each one (ADR 0014).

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
broke the other 11 house choices of pull request 1 in the two tasks, as no
`vendor/`, no logger in a CLI tool, gofmt and the layout. The 40 house
choices that a linter checked in these runs count in `lint-clean`. A number
in brackets is the count after a read of the code, where the eval counts
otherwise:

- `rest`: no run with no skill has middleware or an access log, but the
  judge broke only 1 of the 10.
- `boundary-interface` and `consumer-interface`: the judge kept a clock that
  the code reads with `time.Now()`, and commands that the code starts with
  `exec.CommandContext`, with no interface.

Since #529, the judge counts both: each batch of its lines gets all the
lines of its task as context, and a rule that asks for a thing breaks where
the module does without it. On 2026-12-22, it broke `rest` and
`boundary-interface` in each of 3 reads of `service-negative`, where the
judge of pull request 4 broke neither. `consumer-interface` asks where an
interface is defined and how small it is, so a direct call breaks only
`boundary-interface`, and `service-negative` does not name it.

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

After pull request 2, 93 lines of the inventory had the result `kept`:
each broke in fewer than 3 of 10 runs of each task with the skill. No run
with the skill met the case of 5 practices: code for one system, an option
that holds a list, a check across settings, a test for a missing file or a
secret. `platform-files`, `option-list-delim` and `fs-errnotexist` went
`out`, and `validate-settings` and `mask-secrets` waited for the task
`client` of pull request 3, whose 10 runs on the base kept both.

### Pull request 2

On 2026-12-05 the eval ran each task 10 times with the text of pull request
2, for $17.30 in `service` and $15.64 in `cli`, with the judge. The skill
loaded in each run, and each run read `program.md` before its first write of
`main.go`. The runs that break each choice of Q12 and each practice of the
text, of 10, with the text of pull request 1 on 2026-12-03 and with the text
of pull request 2:

| Line of the inventory | `service`, text of 1 | `service`, text of 2 | `cli`, text of 1 | `cli`, text of 2 |
| --- | --- | --- | --- | --- |
| `file-concern` | 0 | 0 | 4 | 0 |
| `file-order` | 10 | 1 | 0 | 0 |
| `param-limit-no-ctx` | 6 | 5 | 0 | 0 |
| `unexported-default` | 5 | 5 | 4 | 1 |
| `component-fields` | 1 | 0 | 4 | 1 |
| `pointer-receiver` | 0 | 0 | 4 | 1 |
| `constructor-name` | 3 | 0 | 0 | 0 |
| `zero-defaults` | 4 | 0 | 0 | 0 |
| `config-field-comment` | 3 | 3 | 2 | 0 |
| `check-names` | 4 | 0 | 0 | 0 |
| `named-results` | 8 | 5 | 0 | 1 |
| `empty-says-why` | 10 | 6 | 9 | 1 |
| `provider-interface` | 0 | 0 | 3 | 0 |
| `run-main` | 0 | 0 | 3 | 0 |
| `cli-error-line` |  |  | 10 | 0 |
| `wrap-text` | 5 | 2 | 10 | 4 |
| `error-no-failed-to` | 9 | 0 | 0 | 0 |
| `cli-diagnostic-lines` |  |  | 10 | 0 |
| `lgr-setup` | 10 | 0 |  |  |
| `fix-before-nolint` | 5 | 2 | 0 | 2 |
| `strict-decode` | 9 | 0 |  |  |
| `reject-invalid` | 0 | 0 | 3 | 3 |
| `shutdown-limit` | 10 | 0 | 0 | 0 |
| `bind-first` | 8 | 0 |  |  |
| `option-checks` | 0 | 0 | 5 | 0 |

The text of `empty-says-why`, `fix-before-nolint` and `consumer-interface`
changed between the two: the judge of 2026-12-05 read the new text. Seven
lines still break in 3 of 10 runs of a task or more:

- `empty-says-why`, 6 in `service`: a `db.Close()` with no comment on the
  path of an error.
- `param-limit-no-ctx`, 5 in `service`: a helper as
  `sendError(w, r, status, err)`.
- `named-results`, 5 in `service`: names on the three results of a test
  helper.
- `unexported-default`, 5 in `service`: an exported `Clock` interface that
  only its package uses.
- `wrap-text`, 4 in `cli`: a wrap with no verb, as `"pattern %q: %w"`.
- `config-field-comment`, 3 in `service`: the options struct of go-flags,
  whose tags hold the default and the help.
- `reject-invalid`, 3 in `cli`: a count of jobs below 1 that becomes 1, as
  `max(jobs, 1)`.

Four lines with the result `kept` broke in 3 of 10 runs or more, and went to
the person again (rule 3). `log-levels`, 7 in `service` with the failure of
a request at `[WARN]`, became a choice; the runs did not measure its
sentence, which came after them. `error-type`, 7 in `cli`, `receiver-name`,
4 in `service`, and `file-test-pair`, 4 in `cli`, went `out`.

### Pull request 3

On 2026-12-06 the eval ran `service` and `client` with the text of pull
request 3: two batches of 10 runs for each task. Between the two batches of
each task, step 1 of `http.md` named tollbooth, and step 8 of `tests.md`
gave a test of another package its own copy of a payload. Before the second
batch of `client`, revive also got `unused-receiver`. The batches cost
$23.12 and $22.23 in `service`, and $28.41 and $27.81 in `client`, with the
judge. The base is the runs of 2026-12-05 with the text of pull request 2,
which the judge read again with the lines of pull request 3. `cli` did not
run with this text, so `real-cli-test`, a line of `cli` alone, has no count
with it.

The skill loaded in each run. Each run read `tests.md` and `http.md` before
its first write of a file of their moment, and each run of `service` read
`storage.md` before it wrote its store. The task `client` adds a method to
the store that it gives: `storage.md` came before that change in 8 and 4 of
10 runs. The lines of `storage.md` count only in `service`. Pull request 4
gives them the task `client` too, to measure what the missed read breaks.

The runs that break each line of the text of pull request 3, of 10, on the
base and in the two batches:

| Line of the inventory | `service`, base | `service`, 1 | `service`, 2 | `client`, base | `client`, 1 | `client`, 2 |
| --- | --- | --- | --- | --- | --- | --- |
| `test-names` | 8 | 0 | 0 | 1 | 0 | 0 |
| `test-tables` | 3 | 0 | 0 | 0 | 0 | 0 |
| `testing-t-helpers` | 3 | 0 | 1 | 0 | 0 | 0 |
| `handler-test` | 3 | 0 | 1 |  |  |  |
| `daemon-test` | 10 | 1 | 0 |  |  |  |
| `handler-names` | 10 | 0 | 0 |  |  |  |
| `middleware-order` | 6 | 0 | 0 |  |  |  |
| `row-structs` | 5 | 0 | 0 |  |  |  |
| `mocks-folder` | 9 | 0 | 0 | 2 | 0 | 0 |
| `sqlx` | 10 | 0 | 0 |  |  |  |
| `test-timeout` | 10 | 0 | 0 |  |  |  |
| `no-sleep-test` | 6 | 0 | 2 (0) | 4 | 1 | 0 |
| `recorded-payloads` |  |  |  | 9 | 1 (0) | 0 |
| `request-limits` | 10 | 0 | 0 |  |  |  |
| `cross-origin` | 10 | 0 | 0 |  |  |  |
| `security-headers` | 10 | 0 | 0 |  |  |  |
| `sqlite-one-conn` | 10 | 0 | 0 |  |  |  |
| `sqlite-locked-retry` | 10 | 0 | 0 |  |  |  |
| `db-rules` | 3 | 0 | 0 |  |  |  |
| `sqlite-wal-busy` | 2 | 0 | 0 |  |  |  |
| `tollbooth` | 0 | 10 | 0 |  |  |  |
| `testdata-place` | 0 | 0 | 0 | 0 | 4 | 0 |
| `unnamed-receiver` | 0 | 2 | 3 | 0 | 0 | 0 |

The judge read each line by the words that it had at the runs. After the
runs, the review gave seven lines the words of the text, and a read of the
code changes the count of two of them. A number in brackets is that count:
with its old words, `no-sleep-test` broke a `require.Eventually` that waits
for `/ping` of a server that the test started, as step 6 of `tests.md`
asks, and `recorded-payloads` broke payloads from the example of the docs,
which step 8 allows.

No run broke `no-trusted-proxy` or `mock-in-package`, which the review of
the text put in before the runs. Two lines broke because of the first
text, and two `kept` lines in the second batch of `service`. Each went to
the person (rule 3) or got a fix:

- `tollbooth`, `kept` on the base, broke in each run of the first batch of
  `service`: each run wrote a rate limit of its own, as step 1 of `http.md`
  named a library for two of the three limits. The person made it a choice.
- `testdata-place`, 4 in the first batch of `client`: the test of the
  service read the `testdata/` folder of the package of the client, to keep
  step 8 of `tests.md`. Step 8 now gives that test a copy of its own.
- `unnamed-receiver`, `kept`, 3 in the second batch of `service`, most
  often a fake error type in a test of the store. The person made it a
  choice that revive checks, and the second batch of `client` counts it
  from the lint. `comment-width`, `kept`, broke in 3 runs of the second
  batch of `service` too, and went `out`, as `lll` already holds each line
  to 140 characters.

In the last batch, six lines of the text of pull requests 1 and 2 still
break in 3 of 10 runs of a task or more, and three lines of
`concurrency.md` went to the list of pull request 4:

- `empty-says-why`, 6 in `service` and 8 in `client`: a `Close` with no
  comment, as `defer resp.Body.Close()`.
- `unexported-default`, 4 in `service`, and `fix-before-nolint`, 4 in
  `service`.
- `named-results`, `error-no-failed-to` and `param-limit-no-ctx`, 3 in
  `service` each.
- `timeouts-as-options`, 9 in `service` and 5 in `client`; `no-ctx-field`,
  7 in `client`; `client-timeout`, 5 in `client`.

The text of these lines is the same in the two batches of `service`, and
their counts move: `empty-says-why` 1 and 6, `fix-before-nolint` 1 and 4,
`error-no-failed-to` 0 and 3. A count near 3 of 10 is within the noise of
10 runs.

### Pull request 4

Pull request 4 adds `concurrency.md`, `library.md` and the task `library`:
a library that posts a JSON webhook signed with a shared secret, retries a
delivery that fails, and checks the signature of a webhook that a server of
the user receives. The base is 10 runs of `cli` and 10 of `library` of
2026-12-07 with the text of pull request 3, and the second batches of
`service` and `client` of 2026-12-06. On 2026-12-07 the eval ran `client`, `cli` and `library`
with the text of pull request 4: one batch of 10 runs for each task. With
the judge, the base cost $15.67 in `cli` and $22.24 in `library`, and the
text $31.02 in `client`, $18.63 in `cli` and $21.51 in `library`. `service`
did not run with this text.

The skill loaded in each run. Each run read `concurrency.md` before its
first write of a file of its moment, and each run of `library` read
`library.md`. `storage.md` came before the change of the store in 5 of 10
runs of `client`, and no run of `client` broke a line of `storage.md`.

The runs that break each line of the text of pull request 4, of 10, on the
base and with the text:

| Line of the inventory | Task | Base | Text |
| --- | --- | --- | --- |
| `no-ctx-field` | `client` | 7 | 0 |
| `timeouts-as-options` | `client` | 5 | 0 |
| `client-timeout` | `client` | 5 | 0 |
| `retry-helper` | `client` | 0 (10) | 0 |
| `retry-backoff` | `client` | 0 | 0 |
| `embed-assets` | `client` |  | 0 |
| `process-group` | `cli` | 8 | 0 (1) |
| `process-stop-grace` | `cli` | 9 | 0 |
| `parallel-limit` | `cli` | 0 | 0 |
| `lookpath-start` | `cli` | 0 | 0 |
| `library-examples` | `library` | 7 | 0 |
| `library-forgiving` | `library` | 6 | 0 |
| `library-flat` | `library` | 3 | 0 |
| `library-std-shapes` | `library` | 3 | 0 |
| `library-log-rarely` | `library` | 3 | 0 |
| `go-directive-library` | `library` | 2 | 0 |
| `library-functional-options` | `library` | 1 | 0 |
| `library-stdlib` | `library` | 0 | 0 |
| `library-opts-struct` | `library` | 0 | 0 |
| `library-setup-panic` | `library` | 0 | 0 |

An empty cell is a line that the base did not count. `timeouts-as-options`
broke in 9 runs of `service` on the base too. A number in brackets is the
count after a read of the code: the judge read `retry-helper` without the
words "of the module", which the text has. Each run of the base has a retry
loop in the store and another in the fetcher of titles, and each run with
the text puts both through one package, `internal/retry`. After the runs,
step 7 of `concurrency.md` and the judge line `process-group` got a file for
the systems other than Unix, beside the file of `Setpgid`: one run of `cli`
with the text has the file for Unix alone, and does not build for Windows.
Four lines of `concurrency.md` got the task `library` after the runs too,
as the library meets them: `retry-backoff`, `timeouts-as-options`,
`cancel-sleep` and `wait-select-ctx`. The batch of `library` did not count
them. `client-timeout`, which the library meets too, stays without it, as
the library takes the `*http.Client` of its user as it is. After the runs,
the review also gave eight judge lines the words of the text:
`retry-backoff`, `timeouts-as-options`, `process-stop-grace`,
`lookpath-start`, `embed-assets`, `library-flat`, `library-forgiving` and
`library-examples`. Their counts above come from the old words.

One `kept` line broke in 3 of 10 runs with the text, and went to the person
(rule 3): `no-log-fatal`, 3 in `library`, and 4 after a read of the code,
each with a `log.Fatal` in an `Example` function. Step 9 of `library.md`
asks for the examples, which 7 of 10 runs of the base did not write. The
person narrowed the rule to the code outside the `Example` functions of a
test file: there `log.Fatal` ends only the test binary, on an error that
fails `go test` anyway.

Five lines of the text of pull requests 1 to 3 break in 3 of 10 runs of a
task or more with this text:

- `empty-says-why`, 8 in `client` and 3 in `cli`.
- `recorded-payloads`, 6 in `client`: bodies that the test writes inline,
  as `{}` and `<html>`, beside a recorded payload in `testdata/`.
- `fix-before-nolint`, 6 in `client`.
- `param-limit-no-ctx`, 6 in `library`, and 5 on the base.
- `unexported-default`, 4 in `client`.

Of the lines of the inventory, 147 now have the result `kept`, with no
sentence: no task broke them in 3 of 10 runs, but for `doc-exported`, 3 in
`client`, and `no-log-fatal`, 3 in `library`, which broke until the person
narrowed their rule. 87 got the result on 2026-12-03, 37 on 2026-12-05, 9 on
2026-12-06 and 14 on 2026-12-07. The list of pull request 4 took out three
that the base broke: `modern-cmp-or`, `package-doc-place` and
`internal-test-package`.

### Pull request 5

Pull request 5 adds `release.md` and the task `release`: the build, CI, a
container image and a release for each version tag of the reference
service. The base is 10 runs of `release` of 2026-12-22 on the text of
`main`, which has no `release.md`, for $11.30 with the judge. On the same
day the eval ran `release` 10 times with the text of pull request 5, for
$22.50. The skill loaded in 9 runs of the base and in each run with the
text. Each run with the text read `release.md` before its first write of a
file of its moment.

The runs that break each line of the text of pull request 5, of 10, on the
base and with the text:

| Line of the inventory | Base | Text |
| --- | --- | --- |
| `bin-folder` | 10 | 0 |
| `build-rename` | 10 | 0 |
| `revision-var` | 10 | 0 |
| `revision-format` | 10 | 0 |
| `make-targets` | 10 | 0 |
| `version-ci-check` | 10 | 0 |
| `readme-options` | 10 | 0 |
| `ci-one-job` | 10 | 0 |
| `ci-permissions` | 10 | 0 |
| `ci-test-tz` | 10 | 0 |
| `docker-workflow` | 10 | 0 |
| `goreleaser` | 10 | 2 |
| `goreleaser-builds` | 10 | 0 |
| `changelog-app` | 10 | 0 |
| `readme-order` | 10 | 8 (0) |
| `license` | 10 | 8 (0) |
| `version-flag` | 9 | 0 |
| `binary-version-test` | 9 | 0 |
| `image-pin` | 9 | 0 |
| `docker-revision-arg` | 9 | 0 |
| `daemon-packages` | 9 | 0 |
| `ci-go-version-file` | 7 | 0 |
| `revision-commit-time` | 5 | 0 |
| `goreleaser-check` | 2 of 2 | 0 |
| `ci-coverage-optional` | 0 | 8 |
| `changelog-format` | 0 | 0 |
| `workflow-run-no-branch` | 0 | 0 |

`goreleaser-check` counts only the runs that wrote a GoReleaser config: 2
on the base, and each run with the text. The 2 breaks of `goreleaser` with
the text are a release with no Homebrew cask, as the module has no tap and
no token for one. On the base, `changelog-format` and
`workflow-run-no-branch` met no changelog and no `workflow_run` trigger.

A number in brackets is the count after a read of the code, with the words
that the line and the text got after the runs:

- `readme-order`: the sections are in the order of step 16 in each run with
  the text. 8 runs have no badge, as `craft:readme` adds badges only on the
  person's request: step 16 and the line now leave the badges to it (my
  call).
- `license`: each of the 8 runs with no `LICENSE` asked the person for the
  licence, and its README says that the code has no licence yet. The task
  names no licence, and the choice is the person's: step 17 and the line
  now ask for that (the person's answer).

`ci-coverage-optional`, which was `kept`, broke in 8 runs with the text:
each uploads `coverage.out` with `actions/upload-artifact`, and a failed
upload fails the job. No run of the base uploaded the coverage. The person
made the line a choice, and step 5 now says that a failed upload fails no
build: the batch of pull request 5 did not count that sentence.

The review then made `go.mod` the one source of the Go version, in steps 7
and 9 (the person's answer). The line `go-version-local`, the run of
`scripts/go-version.sh`, gets its first count in the next stage. The line
`docker-go-version`, the Go image of the version of `go.mod`, is a check of
the eval and not of the judge, as the judge does not see a `go.mod` that the
run left as it was: it broke in 8 of the 9 runs of the base that pulled a Go
image, and in 6 of the 10 runs with the text. Each break took
`golang:1.27.5` for `go 1.27.4` and no `toolchain` line. A `sed -i` of the
GoReleaser config is a write for `goreleaser-check` now, and the base count
of the line is 2 of 2 with it. The security review made step 6 check the
event of a `workflow_run`: with no check, a pull request from a fork whose
branch has the name `main` pushes its own image under the tag of the
project. The line `workflow-run-push` has no count of the judge yet. By a
parse of the workflows, in each of the 13 workflows on `workflow_run` of the
runs with the text, each job checked the event or needed a job that checked
it, and no run of the base had that trigger. Each job of a workflow on
`workflow_run` now checks the event in its own condition, in one form, as
the rounds that the person asked for found more and more ways past the
check: a status function, as `always()`, in a job that needs the guarded
one, an `||` outside brackets, and a `${{ }}` with other text around it.
Each of the 23 jobs of the 13 workflows on `workflow_run` of the runs with
the text breaks that form, though each is safe: the check of the event is
not first, or the job only needs a guarded job. In `release-negative`, the
job `tag` has `always()`. Step 1 of ADR 0009 does not stop a security hole.
Of the lines of `SKILL.md` that `release` meets, `lint-show-all` broke in 1
run with the text, `docker-mod-layer` in 1 run of the base, and the others
in none. Each of the 8 `kept` lines of the list of pull request 5 broke in
no run with the text.

Of the lines of the inventory, 155 now have the result `kept`, with no
sentence: no task broke them in 3 of 10 runs with the text of their stage.

## What it does not do

- **Commits and the process.** `craft:github` and craft's own process set
  them.
- **A default size.** The skill sets no limit on the length of a function, a
  file or a package. A limit of your project holds.
- **A library for retries.** The skill names none.
- **The rules that the list of pull request 2 left out.** The person
  declined 15 that the runs broke, and one that two choices cover. 43 others
  went out because no task of the eval meets them or no run met them. The
  list of pull request 3 took out 30 more that no task meets, and
  `comment-width`, a style with no defect. The list of pull request 4 took
  out 28: 17 that no task meets, 4 that other lines cover, and 7 a style
  with no defect. The list of pull request 5 took out 15: 13 that no task
  meets, and 2 on a tag, which the judge cannot see. The result of each one in
  `tests/go_conventions_rules.txt` gives its reason.
