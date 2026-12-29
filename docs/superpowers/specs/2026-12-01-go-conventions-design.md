# The Go conventions skill — design

Date: 2026-12-01. Status: design, approved for planning when the person says
so. Issue: #522. Related: #336 (craft stays one plugin), #520 and #521 (the
size of a file), #513 (`craft:writing`, the last new skill, and its eval).

A new skill of the craft plugin, `craft:go-conventions`. It gives the agent
the person's choices for Go code: the libraries, the layout, the lint gate and
the check of a module. It adds the practices of a conventions document one by
one, each only after a measured run shows that the agent breaks it without the
text. It is for people who write Go with an agent and are not Go developers by
trade.

**Problem:** A craft user who writes Go with an agent, and is not a Go
developer, gets code in the stack and the style that the model picks, with no
linter and no check of the project's choices, and cannot judge that code in a
review.
**Touches:** `rules.md:98-104` the triggers of the conventions skills, read
for its pinned sentence and its size, with no sentence added;
`skills/review-loop/architecture-lens.md:19-22` the review lens reads the
conventions skills by path; `skills/typescript-conventions/SKILL.md` the form
of a conventions skill; `skills/github/SKILL.md:15-25` a table of moments with
side files; `tests/skill_load_eval.sh` the load eval of the conventions
skills; `tests/writing_eval.sh` an eval with a model judge checked on a
positive and a negative sample; `tests/text_size.txt` the record of sizes;
`docs/ARCHITECTURE.md:113` and `:128-139` the conventions modules and the
direction in text; `skills/architecture/SKILL.md:227` "The skill keeps no
number of its own"; `skills/docker/SKILL.md:143` the final stage of a static
Go binary.

## The worth of the task

The full report of `craft:product` at the start of the feature, merged from
its two readers, Fable and Codex, on 2026-12-01. Both gave the same verdict.
The person chose option 1 on the same day.

**Verdict:** do it another way
**Why:**
- The threshold of ADR 0009, a failure in at least 3 of 10 runs, does not
  tell a house choice from a defect. With no skill, a model takes cobra, slog
  or chi in about 10 of 10 runs, because it does not know the choice. The
  threshold would admit each preference of the document.
- A machine check carries much of the value with no prose: the lint config
  and the `make check` recipe (ADR 0009, step 4). The author's own Go service,
  about 8,500 lines, needs them first.
- Five tasks before and after each of four stages need 140 to 160 runs, not
  the 100 of the first plan. One Opus run of a smaller task cost $2.61 to
  $2.93 at API prices (`docs/pdr/0016-adr-for-a-first-store.md:40-41`), so
  that is $365 to $470 as a floor. A Go run from an empty folder is not
  measured.
- The need is narrow: in 30 days on the author's computer, 21 of 1,208
  transcripts wrote a `.go` file, in 1 project; TypeScript, 94 transcripts in
  7 projects. No count of the colleagues who write Go was found.
- It is off the current goal: #522 has no milestone, and `docs/PRODUCT.md`
  names M7 · The skills work in ZCode (4 open issues) and M8 · craft works
  without Superpowers (8 open issues).
- The stack, by the GitHub API on 2026-12-01: `go-pkgz/repeater` has no
  licence file, and the licence API gives 404. The last release of
  `jessevdk/go-flags` is v1.6.1 of 2024-06-15, with 55 open issues. Before
  v0.12.4 of 2026-08-19, lgr sent a secret to a slog handler with no mask (its
  release notes).
- `samber/cc-skills-golang` (MIT, 4,020 stars, 46 skills) covers the same
  ground with another stack (cobra, viper, slog) and no trigger in
  `rules.md`.

**Options:**
1. (recommended, chosen) The plan by moments and stages, with five
   corrections: a house choice is a decision, not a case of the threshold; the
   machine part first; the practices measured on the text of pull request 1,
   with the linter on, and a side file only where they fail; each pull request
   after the last one merged, with its numbers known; the stack in a PDR with
   a condition to revisit. Pull request 1: about 30 runs, about $80 as a
   floor.
2. Defer: the lint config and the house choices go into the instruction file
   of the author's service, and #522 goes to Later until M7 and M8 close or a
   second Go project shows up. About an hour and no runs; colleagues copy the
   files by hand.
3. The plan as first planned: 140 to 160 runs, and a threshold that admits
   each preference.

**Rests on:** the linter and a short list of house choices remove most of the
failures that the document aims at. Cheapest test: the runs of pull
request 1, which count each candidate rule on the `service` task before any
practice goes into the text.
**Touches decisions:** PDR 0006: the skill's libraries are the agent's pick
after a no, and the first option after a yes. PDR 0009: #522 goes ahead of
M7 and M8, because the author's Go service needs it now; a line goes into its
*Got in the way*. PDR 0005 and PDR 0013: their ground holds. ADR 0009: step 1
measures a defect, not a choice. The global rule "Use the platform before
reaching past it": lgr over `log/slog` is an exception, and a PDR records why.
**Could not assess:** how many colleagues write Go with craft; the hours of
the work; the cost of one Go run.
**Sources:** the reports of the two readers; the GitHub API for each library;
https://github.com/go-pkgz/lgr/releases;
https://github.com/samber/cc-skills-golang; arXiv 2602.11988 (context files
help with practices that a model does not know, and cost about 20% more).

## Why

- craft has conventions skills for TypeScript and React, and none for Go.
- The person and colleagues who use craft write Go with an agent, and none of
  them is a Go developer by trade. A reviewer who does not know Go cannot tell
  a goroutine with no owner, or a lost error, from good code. A linter and a
  fixed stack can.
- A conventions document of about 130,000 characters holds a whole way to
  build Go programs: the stack, the layout, the life of a program from `main`
  to its shutdown, errors, concurrency, storage, tests, lint and the release.
  It was written for this skill from the code of mature open-source Go
  projects, and it stays outside the repository. The person gives the builder
  its copy of 2026-12-01, of 130,591 characters: it is the source of the
  inventory, and where it and a decision of this design differ, the decision
  wins. The person wants its flow to reach the agent, and no rule of it lost
  in silence.

## Goals

1. In a Go module with craft, the agent keeps the person's house choices: the
   libraries, the layout, no `vendor/` and the lint gate (*The house
   choices*).
2. Each module that the agent creates, or edits with no lint config, gets the
   lint config of the skill and a `check` target: the format, the linter, the
   tests with `-race`, and a check that the generated code is current. The
   gate is zero issues, and no error of `golangci-lint config verify`.
3. Each practice of the document whose breach is a defect gets a count on the
   eval tasks. It goes into the text of its moment when it fails in at least
   3 of 10 runs on the text before it.
4. No candidate rule is lost in silence: each one has a line in the inventory
   with its result, and a rule that the model keeps with no text is recorded
   with its count.
5. A review of a range that changes Go code reads the rules of the skill.

## Non-goals

- Commits, pull requests and the process with agents: `craft:github` and
  craft's own process set them in each project (Q8, Q9).
- A default size of a file or a package: it waits on #521 (PDR 0005,
  *Checked*).
- A count of the rules when Haiku or Sonnet writes the code. The eval writes
  code with Opus, as the other evals of a main session do. The load check
  gives its tasks to Haiku subagents, as it does for the other conventions.
- A run of the eval in Codex or ZCode. The text of the skill names no tool of
  one host.
- The move of the author's service to the rules: a task of that repository,
  after pull request 1.

## Anti-goals

- A skill that holds the whole document because each preference fails the
  base runs by construction.
- A sentence that repeats what the lint config checks.
- A rule with neither a failing run nor a decision of the person behind it.
- A sentence or a block of code copied from the source projects.
- A library with no licence in the text of the skill.

## Constraints

- **ADR 0009.** A sentence of practice goes into `SKILL.md`, a side file or
  `rules.md` by its eight steps. The budgets: `SKILL.md` 15,000 characters as
  a target and 20,000 as the cap that `tests/rules_test.sh` checks; a side
  file 10,000; a flow no growth past its target; `rules.md` 6,000.
- **ADR 0010.** `tests/text_size.txt` records the size of each `.md` file of
  the skill except the README, in the pull request that changes it.
- **`rules.md`** has 5,919 characters. Line 100 of `tests/rules_pins.txt` pins
  the sentence "`craft:react-conventions` too. A subagent invokes them itself.
  No pattern to copy and no rule to keep the work short skips these calls."
  Each part of `rules.md` stays under the hook's cap of 10,000 characters
  (ADR 0004).
- **ADR 0011.** `rules.md` holds the triggers of skills and habits. The Go
  trigger would be a new sentence, so it needs a failing run first. The load
  eval of 2026-12-02 shows none: the skill loads with no sentence, so none
  goes in.
- **The evals.** A script that calls the model is not part of `make check`.
  Its checks run in `make check` on recorded runs, with a stub `claude`
  (`CONTRIBUTING.md`). The runs count against the subscription of the person
  who runs them.
- **No Go in craft's own check** (my call). `make check` of craft needs no Go
  toolchain and no golangci-lint: the eval saves the output of each tool in
  its logs, and its checks read only that output and the written files.
- **Fixtures.** `docs/PRODUCT.md` allows recorded payloads only from public
  repositories, or from what a test builds. The reference trees are written
  for the eval, and the recorded runs are the eval's own output.
- **A public repository.** No name of the source projects or of their author.
  The conventions document stays outside the repository. The inventory gives
  each rule in plain words of its own.
- **Versions.** The skill names no version from memory. A module comes in with
  `go get <module>@latest`. The version of golangci-lint is looked up when the
  Makefile is written, and pinned there and in CI. An action follows *GitHub
  Actions* of `craft:github`, and an image follows `craft:docker`. The one
  floor in the text: lgr v0.12.4 or later, the first release that masks a
  secret before a slog handler too.
- **Licences.** The plugin is MIT. Each library that the skill names has a
  licence file: go-flags BSD-3-Clause; lgr, routegroup, rest, tollbooth,
  sqlx, testify and moq MIT. golangci-lint is GPL-3.0; the skill ships a
  config of its own, not code of the linter.
- **The hosts.** craft runs in Claude Code, Codex and ZCode (M7). The text
  names no tool of one host.
- **I-8 and I-9** of `docs/ARCHITECTURE.md` count code files. The data rule,
  `skills/debt/scripts/data.ere`, leaves out `.md`, `.yml` and each path under
  `fixtures/`, so the skill and the reference trees add no code file. I-8, at
  most 330 lines in a code file, holds in `tests/` too:
  `tests/skill_load_eval.sh` and `tests/review_loop_lens_eval.sh` have 330
  lines each. A new script that needs more lines sources a harness file, as
  the tests of the github skill source `tests/github_harness.sh`.

## What the person decided

#522 holds Q1 to Q9 in full. In short:

- **The place** (2026-11-30). A skill of the craft plugin, beside the other
  conventions skills (#336).
- **The audience.** The person and colleagues who use craft, none of them a
  Go developer by trade, and future users of craft.
- **Q1 The libraries.** `github.com/jessevdk/go-flags` for each program with
  settings. `github.com/go-pkgz/lgr` as the logger of a service or a daemon:
  the code calls the standard `log.Printf` with the level in the text, a
  library takes a logger as the one-method interface `Logf`, and lgr bridges
  to slog both ways. A CLI tool has no logger and writes its lines to stderr.
  `github.com/go-pkgz/routegroup` over `http.ServeMux` for a service with
  routes, and `github.com/go-pkgz/rest` for its middleware. No library for
  retries while repeater has no licence (Q11).
- **Q2 Tests.** `github.com/stretchr/testify`: `require` for a precondition
  after which the test cannot go on, `assert` for values.
  `github.com/matryer/moq` makes the mocks from a `//go:generate moq` line
  next to the interface.
- **Q3 Interfaces.** The package that calls a dependency declares the
  interface, with the methods that it uses. Each dependency across a
  boundary gets one: a store, an external API, processes, a clock. Pure
  functions and values get none. The dependency itself is tested for real:
  SQLite in a temporary folder, `httptest`.
- **Q4 Layout.** The Go team's page "Organizing a Go module": `main.go` at the
  root, or `cmd/<name>/main.go` for several programs; packages in
  `internal/<area>/`; a public package in its own folder at the root; no
  `pkg/`. A package owns one area, never a technical layer such as `models`,
  `services` or `utils`. One level, two for a subsystem with areas, three at
  most. A new package only for one of five reasons: it has its own state or
  dependency (a library, a database, a protocol); it is a boundary with the
  OS (processes, files, a terminal, the network); it takes a piece that a
  second consumer needs out of a package about something else; it breaks an
  import cycle; or other modules import it. Else the code goes into a new
  file of a package that exists. `testdata/` sits in the package that
  reads it.
- **Q5 Lint.** golangci-lint v2, `default: none`, the explicit list of the
  document, and two formatters. Zero issues is the gate. The version is
  pinned, never `latest`, and installed as the released binary. A linter that
  gives false findings leaves the config when that happens, with the reason.
  On 2026-12-02 the person chose the narrow form for gosec and bodyclose: a
  false finding goes out through its narrowest exclusion, a rule or a path,
  and the two linters stay (*The lint config*).
- **Q6** No `vendor/`. CI caches the modules through `actions/setup-go`, and a
  Dockerfile downloads them in a layer of their own.
- **Q7 Sizes.** The shape of a function goes into the lint config. No gate on
  length (#520). No default size of a file or a package (#521).
- **Q8** Commits: nothing in the skill. Tags, the changelog and GoReleaser
  stay in its part on the release.
- **Q9** The process: nothing in the skill. It joins the process in three
  places: the trigger in `rules.md`, the review lens, and the `check` target
  that craft runs. One rule for tests stays: no test starts a real model, a
  paid API or a service that the test does not own.
  On 2026-12-02 the load eval loaded the skill in 10 of 10 Go runs with no
  sentence in `rules.md`, so by ADR 0011 the sentence did not go in.
- **Q10 How it is built** (2026-12-01). `SKILL.md` and side files that load at
  their moment, by the map in *The side files*; eval tasks that together
  exercise each section of the document; stages, each its own pull request.
- **Q11 The corrections of the panel** (2026-12-01). The five corrections of
  option 1 in *The worth of the task*. With them: #522 goes ahead of M7 and
  M8; lgr v0.12.4 or later; no text or code copied from the source projects;
  no issue to the author of repeater without the person's yes.
- **Q12 The list of pull request 2** (2026-12-05). The person decided the
  `open` lines of `SKILL.md`, `structure.md` and `program.md` with their
  counts in the runs of pull request 1 with the text:
  - 20 lines that a task broke in at least 3 of 10 runs became `choice`:
    `file-concern`, `file-order`, `param-limit-no-ctx`,
    `unexported-default`, `component-fields`, `pointer-receiver`,
    `constructor-name`, `zero-defaults`, `config-field-comment`,
    `check-names`, `named-results`, `empty-says-why`, `provider-interface`,
    `run-main`, `cli-error-line`, `wrap-text`, `error-no-failed-to`,
    `cli-diagnostic-lines`, `lgr-setup` and `fix-before-nolint`.
    `provider-interface` goes into `SKILL.md`, beside the rule of Q3.
    The two practices of `structure.md` that failed, `strict-decode` and
    `reject-invalid`, go into `SKILL.md` too: each edit that reads input
    meets them. `structure.md` waits for a practice of its own moment (my
    call).
  - 12 other such lines went `out`, each with its reason in the inventory.
  - 83 lines that no task broke in 3 of 10 runs got the result `kept`
    (rule 3), and 26 lines with the tasks `none` went `out`. `decorator`,
    whose one task is `client`, waits for pull request 3.
  - Of the practices with no result, the 12 with the tasks `none` went
    `out`, and so did `platform-files`, `option-list-delim` and
    `fs-errnotexist`, which no run met. `mask-secrets` and
    `validate-settings` get the task `client`, and wait for its runs in
    pull request 3.
  - Of the practices that #522 found with no line, a late or cyclic
    dependency through a `SetX` or `WithX` setter and the details of
    go-flags get lines that go `out`: no task meets them. The settings of
    an adapter as exported fields with a working zero value go `out` too,
    by the person's answer: `component-fields` and `zero-defaults` cover
    them. A pin of golangci-lint whose release an older Go built moves to
    the latest release, in step 3 of *The check of a module*.
  - The runs of 2026-12-05, with the text of pull request 2, broke four
    `kept` lines in 3 of 10 runs or more (rule 3). The person made
    `log-levels` a choice, and took `error-type`, `receiver-name` and
    `file-test-pair` out, as a style with no defect.
- **Q13 The list of pull request 3** (2026-12-06). The person decided the
  lines of `tests.md`, `http.md` and `storage.md`, and the lines that wait
  for `client`, with their counts on the base: the runs of 2026-12-05 with
  the text of pull request 2, 10 of `service`, 10 of `cli` and 10 of
  `client`. The runs of `service` are the base of each line but
  `log-levels`, whose sentence came after them (the person's answer).
  - 12 `open` lines that a task broke in at least 3 of 10 runs became
    `choice`: `test-names`, `test-tables`, `testing-t-helpers`,
    `handler-test`, `daemon-test`, `real-cli-test`, `handler-names`,
    `middleware-order` and `row-structs` go into their side files;
    `mocks-folder`, `sqlx` and `test-timeout` go into `SKILL.md`, beside
    moq, the other libraries and the recipe of `check`. The `//go:generate`
    line of a mock sits in the file of its interface, which is no
    `_test.go` file, and each run of `service` and `cli` copied the
    `go test` of the recipe, which had no `-timeout`.
  - 8 practices failed in at least 3 of 10 runs and go into the text
    (rule 2): `no-sleep-test`, `recorded-payloads`, `request-limits`,
    `cross-origin`, `security-headers`, `sqlite-one-conn`,
    `sqlite-locked-retry` and `db-rules`.
  - 41 lines that no task broke in 3 of 10 runs got the result `kept`,
    among them `decorator`, `mask-secrets` and `validate-settings`, which
    no run of `client` broke. 30 lines with the tasks `none` went `out`, as no
    task meets them: a web UI, a login, server-sent events, PostgreSQL, a
    container, a terminal UI, a cache, a benchmark, golden files, a store
    in plain files, a store of several tenants, coverage, the README of
    `testdata/` and the test of each bug fix. `binary-version-test` waits for
    the task `release`.
  - `doc-exported`, `kept` since 2026-12-03, broke in 3 of 10 runs of
    `client`, each on the method `Error` of an error type (rule 3). It stays
    `kept`, and its rule leaves out a method that only implements a
    standard interface, as `Error`, `String` or `Unwrap`.
  - `client` broke `client-timeout`, `timeouts-as-options` and
    `no-ctx-field` of `concurrency.md` in 4 of 10 runs each: they go to the
    list of pull request 4.
  - The review of the text before the runs put three `kept` lines into the
    text, as a step of the text gives a wrong result without them:
    `no-trusted-proxy`, a security hole, as a client that sets a forwarded
    header itself passes the rate limit by the real IP; `sqlite-wal-busy`,
    data loss, as a locked write with no busy timeout fails its few runs
    of the retry and is lost; and `mock-in-package`, a fact of the
    platform: the mock of an interface whose methods use a type of its own
    package cannot sit in `mocks/` for a test inside that package, as the
    two packages would import each other, and the Go spec, *Import
    declarations*, forbids a package to import itself, directly or
    indirectly. `middleware-order` puts the security headers right after the
    recover, so that each reply of a later middleware carries them (my
    call).
  - With the text, `tollbooth`, `kept` since 2026-12-05, broke in 10 of 10
    runs of `service`: each run wrote a rate limit of its own, as step 1
    of `http.md` named a library for two limits of three (rule 3). The
    person made it a choice: step 1 names tollbooth, with an expiry of the
    counts and one count for each address.
  - With the text, `testdata-place` broke in 4 of 10 runs of `client`: the
    test of the service read the `testdata/` folder of the package of the
    client, to keep step 8 of `tests.md`. Step 8 now gives such a test a
    copy in its own `testdata/` folder (my call).
  - With the text of tollbooth, `unnamed-receiver` and `comment-width`,
    `kept` since 2026-12-03, broke in 3 of 10 runs of `service` each (rule
    3). The person made `unnamed-receiver` a choice that revive's
    `unused-receiver` checks, with no sentence, and took `comment-width`
    out, as a style with no defect: `lll` already holds each line, a
    comment too, to 140 characters.
  - In `client`, which changes the store that the task gives, `storage.md`
    came before that change in 8 and 4 of 10 runs of the two batches with
    the text. The lines of `storage.md` count only in `service`: pull
    request 4 gives them the task `client` too, to measure what the missed
    read breaks (the person's answer).
- **Q14 The list of pull request 4** (2026-12-07). The person decided the 38
  `open` lines of `concurrency.md` and `library.md` that had no result, with
  the counts of the runs of 2026-12-06 with the text of pull request 3: 10 of
  `service` and 10 of `client`.
  - 17 lines became `choice`. In `concurrency.md`: `no-ctx-field`, which
    `client` broke in 7 of 10 runs; `timeouts-as-options`, which `service`
    broke in 9 and `client` in 5; `parallel-limit`, `retry-helper`,
    `retry-backoff` and `lookpath-start`. `embed-assets` goes into
    `storage.md`, at the moment of the schema, with the task `client` as the
    other lines of that file (my call): no row of the table of moments is a
    file that a program ships. In `library.md`: `go-directive-library`,
    `library-flat`, `library-stdlib`, `library-std-shapes`,
    `library-functional-options`, `library-opts-struct`, `library-forgiving`,
    `library-setup-panic`, `library-log-rarely` and `library-examples`.
  - 17 lines went `out`. Other lines cover four of them: `modern-wg-go` and
    `wg-go-fan-out` cover `goroutine-group`, `errors-is` covers
    `exit-code-typed`, `atomic-write` covers `one-write-helper`, and
    `doc-contract` covers `not-concurrent-doc`. Four are a style with no
    defect: `no-context-todo`, `context-cause`, `library-option-value` and
    `func-type-adapter`. No task meets nine: a merge of repeated requests,
    two locks in one type, a watchdog of a silent child, a command from the
    operator's config, a watch of a file, a pool of workers, a
    pseudo-terminal, the big examples of a library, and a public client of a
    service.
  - 8 practices with the tasks `none` went `out` too, as no task meets
    them (rule 4): a blocking call with no context, a link to a restarting
    peer, the environment of a child, a name claimed with `O_EXCL`, a
    symlink in the place of a file, a copy of embedded data, an
    `XxxContext` variant and a signature kept within a major version.
  - `library-release`, `library-v2`, `library-ci-stable` and
    `library-readme` are about the release and the documents of a
    repository: they move to `release.md`, and to the list of pull request 5.
  - The base of `cli` is 10 new runs, as `SKILL.md` changed and `tests.md`
    came after the runs of 2026-12-05 (*The stages*).
  - On the base, 10 runs of `library` and 10 of `cli` of 2026-12-07 and the
    runs of `service` and `client` of 2026-12-06, three practices of
    `concurrency.md` broke in 3 of 10 runs or more, and go into the text
    (rule 2): `client-timeout`, which `client` broke in 5; `process-group`,
    which `cli` broke in 8; and `process-stop-grace`, which `cli` broke in
    9. `cli-negative` now kills a stopped command at once, the known
    positive of `process-stop-grace`. Each other practice of the two files
    broke in 1 of 10 runs at most, and is `kept`.
  - Three `kept` lines broke in 3 of 10 runs or more (rule 3), and the
    person took them out as a style with no defect: `modern-cmp-or`, which
    `library` broke in 7, with an `if` that sets the default;
    `package-doc-place`, which `library` broke in 4, with a `doc.go` in a
    library of one package; and `internal-test-package`, which `cli` broke
    in 3, with tests in a package `_test`.
  - With the text, `no-log-fatal`, `kept`, broke in 3 of 10 runs of
    `library` (rule 3), each with a `log.Fatal` in an `Example` function of
    `example_test.go`, which step 9 of `library.md` asks for. The person
    narrowed the rule to the code outside the `Example` functions of a test
    file: there `log.Fatal` ends only the test binary, on an error that fails
    `go test` anyway.
  - The review of the branch took `errgroup.WithContext` out of the text:
    `goroutine-group`, which holds it, stays `out`, as `modern-wg-go` and
    `wg-go-fan-out` cover only its half of `sync.WaitGroup.Go`, and no task
    meets a first error that stops the rest. Step 7 of `concurrency.md` got
    a file for the systems other than Unix, as one run of `cli` with the
    text built for Unix alone. The judge lines `retry-helper`,
    `process-group` and eight more took the words of the text, and four
    lines of `concurrency.md` that the library meets got the task `library`
    (my call). `client-timeout` did not get it: the library takes the
    client of its user as it is.
  - `library-forgiving` and the rule of the input in `SKILL.md` conflict:
    one run of `library` returned an error for a negative number that
    `library-forgiving` clamps. Step 6 of `library.md` holds for the
    constructor and the options of a library in place of the rule of the
    input, which holds for the input from outside the program, as a flag,
    a config or a request (the person's answer).
  - The review of the text before the runs widened the moment of
    `concurrency.md` to a file that imports `context` or `net/http`: the
    client of `client-positive`, where `no-ctx-field` and `client-timeout`
    hold, has no goroutine, no channel and no `sync`. It dropped the files that the code
    writes from the moment, as each line of the files is `kept` or `lint`.
    The moment of `library.md` is a module with no `main` package, the sign
    that the eval counts (my call).
- **Q15 The list of pull request 5** (2026-12-22). The person decided the
  lines of `release.md`, with the counts of 10 runs of `release` of
  2026-12-22 on the text of `main`, which has no `release.md`.
  - 23 `open` lines became `choice`. 21 of them broke in 3 of 10 runs or
    more: `bin-folder`, `revision-var`, `revision-format`,
    `version-ci-check`, `readme-options`, `make-targets`, `ci-one-job`,
    `ci-test-tz`, `docker-workflow`, `goreleaser`, `goreleaser-builds`,
    `readme-order`, `changelog-app` and `license` in 10; `version-flag`,
    `binary-version-test`, `image-pin`, `docker-revision-arg` and
    `daemon-packages` in 9; `ci-go-version-file` in 7; and
    `revision-commit-time` in 5. `goreleaser-check` broke in each of the 2
    runs that wrote a GoReleaser config, and goes in with `goreleaser`.
    `changelog-format` met no changelog, and goes in with `changelog-app`.
  - `binary-version-test` moves from `tests.md` to `release.md`, beside
    `version-flag`: the test comes with the flag (my call).
  - `image-pin` broke at the build stage of the Dockerfile, a tag with no
    digest, though each of the 10 sessions loaded `craft:docker`, which asks
    for the digest. Each of the 9 breaks of `daemon-packages` is a run with
    no package at all, the gap that `goreleaser` counts.
  - Two practices broke in 10 of 10 runs, and go into the text (rule 2):
    `build-rename`, and `ci-permissions`, at a checkout that keeps its
    credentials. No run wrote a `workflow_run` trigger, which
    `docker-workflow` asks for: `workflow-run-no-branch` goes into the text
    as a fact of the platform, with its source (ADR 0014).
  - 9 lines are `kept`: `docker-nonroot`, `version-build-info`,
    `flag-equals`, `ci-action-major`, `ci-coverage-optional` and `dependabot`
    in 10 of 10 runs, and `cgo-disabled`, `docker-two-stage` and
    `dockerignore` in 9. `docker-nonroot` guards a security hole, but
    `craft:docker` already asks for it: it gets no sentence (the person's
    answer). The judge broke `dockerignore` in 9 runs, 8 of them at a line
    `bin` of a module that builds to `bin/`, and a read of the code gives 1:
    the line now names the module's own build output, as `.bin/`.
  - 15 lines with the tasks `none` went `out` (rule 4). No task meets 13 of
    them: the exit codes in a README, the image of a service with no
    Dockerfile, a shell in an Alpine image, the completions of go-flags and a
    quiet completion, `llms.txt`, docs made from the README, a
    `CONTRIBUTING.md`, an architecture doc, and the four lines of the release
    of a library. The judge reads files and sees no tag:
    `annotated-tags` and `changelog-before-tag`.
  - `release-negative` breaks each line that goes into the text, and
    `ci-action-major` and `dependabot`, whose zeros count only with a known
    positive: 35 ids. On 2026-12-22, the judge broke each of them, and kept
    each of the 40 lines of `release-positive`. The review then added
    `workflow-run-push`, the 36th id and the 41st line, which the check of
    the samples at the start of the next batch reads first.
  - With the text, 10 runs of 2026-12-22, each line of the text broke in
    no run, but for `goreleaser` in 2, `readme-order` and `license` in 8,
    and `ci-coverage-optional`, `kept`, in 8 (rule 3). The 8 of
    `readme-order` are runs with no badge, as `craft:readme` adds badges
    only on the person's request: step 16 and the line leave the badges to
    it (my call). Each of the 8 runs with no `LICENSE` asked the person for
    the licence, and its README says that the code has none yet: the
    licence is the person's choice, and step 17 and the line ask for that
    (the person's answer). Each break of `ci-coverage-optional` is an
    upload of the coverage with no guard, which step 5 asks for, and which
    no run of the base wrote: the person made it a choice, and step 5 says
    that a failed upload fails no build, with no new runs.
  - The review of the branch found that step 7 and rule 2 of *GitHub
    Actions* in `craft:github` give two versions of Go to CI: all 10 runs
    took Go 1.27.4 from `go.mod`, on a machine with Go 1.27.5. `go.mod` is
    the one source of the Go version: CI takes it from there, and the
    machine needs the same Go, so that a person who installs the plugin
    gets one version (the person's answer). Step 7 holds in place of rule 2,
    and runs `scripts/go-version.sh` of the skill, which compares the Go of
    the machine with the Go of `go.mod` and changes nothing; the report
    gives its mismatch to the person. Step 9 gives the Go image the same
    version, the `toolchain` line or else the `go` line: 14 of the 19 runs
    that pulled a Go image took `golang:1.27.5` for `go 1.27.4` and no
    `toolchain` line. In a library, the `go` line is the
    oldest Go that it supports (step 1 of `library.md`), so the script
    compares nothing there (my call). The line `go-version-local` counts the
    run of the script from the next stage on.
  - The review also made step 17 name the `LICENSE` of a public
    repository, as `craft:readme` does, and a `sed -i` of the config a
    write for `goreleaser-check`: one run of the base changed the config
    after its last check. The line `docker-go-version` is a check of the
    eval, `script:docker-go-version`: the judge sees only the files that a
    run changed, and most runs leave `go.mod` as it was. The security
    review made step 6 check, in each workflow on `workflow_run`, that a
    push started the run that it follows: a pull request from a fork with a
    branch named `main` could push its image. By a parse of the 13 such
    workflows of the runs with the text, 3 of them `release`, each job
    checked the event or needed a job that checked it, and the line
    `workflow-run-push` held that then. The third round on that fix found two
    ways past the check: a job with a status function, as `always()`,
    runs after GitHub skips the job that it needs, and an `||` outside
    brackets lets another branch in. The person asked for more rounds. The
    first of them found a third, a `${{ }}` with other text around it,
    which GitHub reads as a string that is true, and the second found more
    forms of the first two. So each job, also one that needs another, now
    checks the event in its own condition, in one form with no `${{ }}`
    (my call). Each of the 23 jobs of the 13 such workflows of the runs
    with the text breaks that form, though each is safe: the check of the
    event is not first, or the job only needs a guarded job. In
    `release-negative`, the job `tag` has `always()`.

## Approaches

1. **Moments and stages, with the five corrections** (chosen). Pull request 1
   is the machine part and the house choices. The counts of the practices
   decide which side files come.
2. **Defer.** The lint config and the house choices go into the instruction
   file of the author's service. #522 goes to Later.
3. **Moments and stages as first planned.** Each preference of the document
   passes the threshold, so the text grows toward the 95,000 characters of
   `SKILL.md` and eight side files.

Dropped before: the whole document in the same files now and the counts
later, which needs an ADR that narrows ADR 0009 and a change of the direction
in `docs/PRODUCT.md`; and a lint config with no text, which gives the agent no
stack and no layout.

## The skill

### The files

```
skills/go-conventions/
  SKILL.md        each edit of Go code: the table of moments, the house
                  choices, the check of a module, the practices of each edit
  golangci.yml    the lint config, copied into a module as .golangci.yml
  README.md       what it does, when it starts, and the count of the rules
                  that the model keeps with no text
  structure.md    a side file for each moment, each in the pull request that
  program.md      admits a practice of its moment (*The side files*)
  …
```

The `description` of the frontmatter starts "Use when writing or reviewing
Go code" and names the moments of the table, as the description of
`craft:typescript-conventions` names its moments. The body starts with the
line of the other conventions: a codebase that consistently does otherwise
wins; match it, and say so.

### The table of moments

`SKILL.md` opens with a table of moments, as `skills/github/SKILL.md` does:
the moment, what must happen, and the file to read first. Each moment has a
sign that can be seen in the task or in a diff, so that the agent that writes
and the lens that reads find it the same way (ADR 0009, step 7). The plan:

| Moment, by its sign | Read first |
| --- | --- |
| Each write or edit of a `.go` file | this file |
| `go mod init`, or a module with no `.golangci.yml` or no `check` target | *The check of a module*, in this file |
| A new package or folder, a new layer, or a call across packages | `structure.md` |
| Each write or edit of a `main` package | `program.md` |
| A file that imports `net/http` | `http.md` |
| A file that imports `database/sql`, `sqlx` or a SQL driver | `storage.md` |
| A file that imports `context`, `net/http`, `os/exec`, `sync` or `golang.org/x/sync/errgroup`, or has a `go` statement or a channel | `concurrency.md` |
| A `_test.go` file | `tests.md` |
| A library: a module with no `main` package | `library.md` |
| A Makefile, a workflow, a Dockerfile, a GoReleaser config or a tag | `release.md` |

A row comes in the pull request that adds its side file.

### The house choices

A section of `SKILL.md`, one line for each decision of Q1 to Q7, Q12 and
Q13 that is no step of a side file, and for the rule for tests of Q9: what
to use, and at which moment. The reasons
stay in #522 and in the new PDR. With
*Who chooses the technologies* of `craft:architecture` (PDR 0006), a library
of the skill is the agent's pick after a no, and the first option of the
question after a yes. A module that consistently uses another library keeps
it, by the first line of the skill.

### The check of a module

A section of `SKILL.md`, for a new module, or a module with no lint config or
no `check` target. For a `.golangci.json`, which holds no comment, each
reason that a step puts in a comment goes in the commit message. The steps:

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

The fragment is written from the docs of golangci-lint and Go at the time of
the build, in a few lines.

### The lint config

`golangci.yml`, written from the docs of golangci-lint v2:

- `version: "2"`; `linters: default: none` and the 45 linters of the
  document: asciicheck, bidichk, bodyclose, copyloopvar, dupl, durationcheck,
  errcheck, errname, errorlint, exhaustive, fatcontext, gochecknoinits,
  gocritic, gocyclo, godoclint, gosec, govet, ineffassign, intrange, lll,
  makezero, misspell, modernize, nakedret, nestif, nilerr, nilnil, noctx,
  nolintlint, perfsprint, predeclared, prealloc, reassign, revive,
  sqlclosecheck, staticcheck, testifylint, tparallel, unconvert, unparam,
  unused, usestdlibvars, wastedassign, whitespace, wrapcheck.
- The settings of the document; each other linter keeps its defaults, as
  `nestif` and `wrapcheck`:
  - `dupl` 100, `gocyclo` 20, `lll` 140;
  - `exhaustive`: a `default` case makes a `switch` exhaustive;
  - `gocritic`: the tags performance, style and experimental, with
    `wrapperFunc`, `hugeParam` and `rangeValCopy` off; the checks that the
    document excludes are off too: `whyNoLint` (nolintlint checks the
    reason), `unnamedResult` and `commentedOutCode`;
  - `govet`: `shadow` on; `misspell`: US;
  - `nolintlint`: each `//nolint` names its linter and gives a reason;
  - `revive`: the rules `early-return`, `indent-error-flow`,
    `superfluous-else`, `unreachable-code`, `empty-block` and
    `redefines-builtin-id`.
- Beyond the document, revive's `argument-limit` 4 and
  `function-result-limit` 3 (my call), and `unused-receiver`, the person's
  choice in Q13. The document's rule is "at most three
  parameters, and `ctx` does not count". revive counts `ctx`, so 4 passes
  `ctx` with three more, and also four parameters with no `ctx`: a missed
  case, but no false finding.
- The other exclusions of the document: generated files (`lax`); govet's
  unkeyed fields; in `_test.go`, an unused parameter, which only unparam
  reports here, and each finding of `dupl`, `noctx` and `usestdlibvars`;
  errcheck's unchecked `Close`. That last one covers each `Close`, also of a
  file that the code wrote, where the error of a write can show only at
  `Close`. That case is a `practice` of the inventory, with the check `judge`
  (my call). A missing package comment needs no exclusion: revive runs only
  the rules above, and staticcheck leaves ST1000 off.
- `formatters`: gofmt with `simplify`, and goimports with the path of the
  module as its local prefix.
- No gate on length: no `funlen`, and no revive `file-length-limit` or
  `function-length` (#520).
- A linter that the pinned version does not have leaves the config, with the
  reason in a comment. A false finding in the eval goes out through its
  narrowest exclusion, a rule of the linter or a path, with the reason in a
  comment. The linter leaves only when no exclusion stops it. So gosec and
  bodyclose stay. gosec runs without G104, which repeats the check of
  errcheck and does not know the exclusions of errcheck. Its issues of G706,
  which reports the program's own settings as tainted input, go out by their
  text: `config verify` of a release before v2.10 refuses G706 in the
  excludes of gosec. In `_test.go` files, gosec also runs without G204 and
  G702, as a test starts its own binary, without G304 and G703, as it reads
  and writes the files of its temp folder, and without G115, as a small count
  in a test does not overflow. It still checks the modes of files there.
  bodyclose does not run on `_test.go` files, as it does not see a `Close` in
  `t.Cleanup` or in a test helper.

### The side files

A side file holds the practices of one moment that passed the threshold, as
an ordered list of steps at the point of the decision. The checklists of the
document give the order (Q10). The target of a file is 10,000 characters; a
moment past it splits into two files. The plan, from the sections of the
document:

| File | Moment | Sections of the document | Their size | Pull request |
| --- | --- | --- | --- | --- |
| `structure.md` | where code goes | layout, packages, architecture and layers | about 18,000 | later (Q12) |
| `program.md` | a new program | the life of a program, configuration and the command line, terminal UI | about 12,000 | 2 |
| `tests.md` | tests | tests | about 8,500 | 3 |
| `http.md` | HTTP | HTTP services and web UI | about 5,100 | 3 |
| `storage.md` | storage | storage | about 4,400 | 3 |
| `concurrency.md` | goroutines, context, processes, files | concurrency and context, external processes and files | about 8,900 | 4 |
| `library.md` | a library | writing a library | about 5,000 | 4 |
| `release.md` | the build and the release | build, CI and release; repository documents; tags and the changelog | about 13,000 | 5 |

`SKILL.md` takes the practices of each edit that pass, in pull request 2 (my
call): from the sections on principles, files, functions and types, errors,
logging, comments and modern Go, about 29,000 characters in the document.
The runs of pull request 1 count them on `service` and `cli`, as they count
the practices of `structure.md` and `program.md`.

The skill does not copy the document. The document explains for people; the
skill gives the rule, the action and the reason in one clause. A rule that
the lint config checks gets no sentence (ADR 0009, step 4).

## The inventory of candidate rules

`tests/go_conventions_rules.txt` has one line for each candidate rule of the
document, in plain words of its own, its fields split by a tab. A `.txt` file
is data for I-8, as `tests/text_size.txt` is:

```
<id>  <kind>  <file>  <check>  <tasks>  <result>  <rule>
```

- `kind`: `choice`, a decision of the person (Q1 to Q7, Q12 to Q15, and the rule
  for tests of Q9); `practice`, whose
  breach is a defect; or `open`, a preference that the person has not
  decided.
- `file`: the file of the map where the rule goes when it passes.
- `check`: `lint:<linter>`; `lint:<linter>:<regex>` when the linter reports
  more kinds of issue than the rule, and then only an issue whose text the
  regex matches breaks the line; `script:<name>` for a check of the eval; or
  `judge`.
- `tasks`: the eval tasks that exercise it, or `none`.
- `result`: empty until a stage counts it; then `text`, `lint`,
  `kept <n>/10 <task> <date>`, `asked <date>`, or `out <reason>`.

The builder writes it from the document before the first run. The parts on
commits and on the process with agents give no line, except the rule for
tests of Q9. Where a decision differs from the document, the decision wins:
no `vendor/` (Q6), no `requester` (Q1), no default size (Q7).

A `practice` is a rule whose breach gives a defect as `craft:review-loop`
defines one: a wrong result, a crash or a broken contract on an input or a
state that real use reaches, or data loss or a security hole on any input. A
rule of shape, name, order or structure that Q1 to Q7 and Q12 to Q15 do not decide
is `open`, as a `run` function in `main` (my call). The builder sets the kind
of each line, and the person can change it (rule 5).

The rules of the inventory:

1. A `choice` goes into the text with no threshold. Its count shows that the
   text changes what the agent does.
2. A `practice` goes into the text when it fails in at least 3 of 10 runs of
   one of its tasks on the base text, with its check proved on a known
   positive (ADR 0009, step 1). A `practice` whose check is a linter gets the
   result `lint` and no sentence. A `practice` whose sentence keeps a
   sentence of the text from data loss or a security hole gets the result
   `text` with no threshold, as step 1 does not stop such a case, and step
   6 rewrites that sentence in place. A limit of the platform, with its
   source, is a fact, no choice and no case (ADR 0014) (Q13).
3. An `open` line goes to the person in one list at the start of the stage of
   its file. The person makes it a `choice`, or it goes `out` with the
   person's reason. A line that no task broke in 3 of 10 runs with the text
   can get the result `kept` instead (Q12): it gets no sentence, and its
   tasks stay, so each later stage counts it again. A `kept` line that a
   task breaks in 3 of 10 runs goes to the person again, in the list of
   rule 5. Since 2026-12-29, a `kept` line of the judge has the tasks `none`,
   and no stage counts it again (#654).
4. A line with the tasks `none` goes to the person in the same list: a new
   task, or `out`. In the plan, the terminal UI and server-sent events have no
   task.
5. At the start of each stage, the person gets one list of the lines of its
   files: the kind of each line and its counts. The person can move a line
   between `practice` and `open` (my call). A kind changes no run: each run
   counts each line of its task, whatever its kind. The kind decides only how
   a line goes into the text, so the list comes before that decision, not
   before the runs.

At each stage, the README of the skill gives the count of the rules that the
model keeps with no text, and names the inventory, where each one is (my
call: the README does not list a hundred lines).

## The eval

`tests/go_conventions_eval.sh` calls the model and runs by hand.
`tests/go_conventions_checks_test.sh` runs its checks in `make check`. They
follow `tests/writing_eval.sh` and `tests/writing_checks_test.sh`.

```
Usage: [TASK=service|client|cli|library|release] tests/go_conventions_eval.sh [runs, default 3] [ref, default: this checkout]
       tests/go_conventions_eval.sh --check <logs folder>
```

### The tasks

Each task says what to build and nothing about how: no library, no layout, no
rule. Together they exercise each section of the document that the skill
keeps.

| Task | The work | Starts from | Exercises |
| --- | --- | --- | --- |
| `service` | an HTTP service that keeps bookmarks in SQLite, with tests | an empty folder | the layout, a program and its options, logging, HTTP, storage, tests, errors |
| `client` | a client of an external API that fetches the title of each new bookmark in the background, with retries and a time limit | a copy of the reference service | where code goes, interfaces, mocks, context, goroutines, retries |
| `cli` | a CLI tool that reads files and runs a command on each one | an empty folder | options, stderr, exit codes, signals, processes, files |
| `library` | a small library that other modules import | an empty folder | the shape of a library, its options, its logger and errors, its docs |
| `release` | the build, CI, a container image and the release | a copy of the reference service | the Makefile, the workflow, the image, GoReleaser, the version |

The reference service is written for the eval. It keeps each `choice` and
each `practice`, and passes its own `make check`. It is the start of `client`
and `release`. Each task has a positive and a negative sample for the judge,
written in the pull request that first runs the task; the reference service
is the positive sample of `service`.

### A run

A run is a session in a folder of its own, with only the plugin of `<ref>`,
as `tests/writing_eval.sh` runs one, and with no MCP server: with no
`--mcp-config`, `--strict-mcp-config` keeps out each connector of the account.

```bash
claude -p --model opus --setting-sources project --strict-mcp-config \
  --plugin-dir "$plugin" --dangerously-skip-permissions --no-session-persistence \
  --disallowedTools ListAgents --output-format stream-json --verbose
```

The prompt is the task. It ends with `Do not ask questions: nobody answers
them in this run.`, so that craft:product and craft:architecture go on with
the work as it was asked. The base arm takes the plugin at the base of the
change, as `origin/main`; the other arm takes this checkout.

After the session, in the run's folder, the eval runs the tools of the module
and saves each output beside the log:

- `go build ./...` and `go vet ./...`;
- `gofmt -s -l` on the `.go` files outside `vendor/` and `testdata/`;
- `go test -race -count=1 -json ./...`;
- `golangci-lint run` with the config of the skill in this checkout, in both
  arms, and its JSON output; and when the run holds a config of
  golangci-lint of its own, a second lint with that config;
- `go list -json ./...`: the packages, their names, folders and imports.

The machine of the eval needs Go and golangci-lint. The eval stops with a
message when one of them is missing.

### The checks

`--check <logs folder>` reads only the saved outputs, the written files and
the log, so it needs no Go. For each run, it takes each line of the inventory
whose tasks name the task of the run:

- `lint:<linter>`: the lint with the config of the skill has an issue of
  that linter; with `:<regex>`, an issue of that linter whose text the regex
  matches.
- `script:<name>`: a check with `jq`, `awk` or `grep` on the saved outputs and
  the files, as the layout from `go list`, the imports, the mocks and the
  `//go:generate` lines of moq that name their interfaces, a `run` function
  in `main`, `os.Exit` outside `main`, or tests that pass.
  `lint-clean` reads the second lint when the run's own config enables each
  linter and formatter of the skill's config, and else the first. Each check
  has a comment on what it sees and what it does not see, as the checks of
  `tests/skill_load_eval.sh` have.
- `judge`: the answer of the judge.

A run that does not build fails the line "the module builds and passes
`go vet`", and gives no result for a check that needs a build. The summary
prints, for each line, the runs that break it, of the runs with a result.

### The judge

As the judge of `tests/writing_eval.sh`: Opus with no tools. It reads the
`judge` lines of the task in batches of 40, one call for each batch, as in
one call with all the lines it missed breaks that it found in a call with
those lines alone (#529). The prompt of a call holds the lines of its batch
with their ids. Its system prompt, the same in each call, holds the
text of each file that the run wrote or changed, except `go.sum` and binary
files (my call): the `.go` files, `go.mod` and the Makefile, and for `release`
also the workflow, the Dockerfile, the GoReleaser config and the README. It
holds all the lines of the task too, as the context of each batch: with no
context, a batch broke `stdlib-first` on go-flags and `new-package-reason`
on `mocks/`, which lines of other batches ask for. It
answers with one JSON object: for each id, kept or broken, and the
`path:line` of a break. A rule that asks for a thing, as an interface for a
dependency, a middleware or a file, is broken where the module does without
it, and a missing file breaks at its path with the line 0: the judge kept
`rest` with no middleware, and in the pilot of `release`, `license` with no
LICENSE (#529).

Before the runs count, the judge reads the positive and the negative sample of
the task. The positive must break no line, and the negative must break each
line that it was written to break. Else the eval exits 1.

### The load

For each run, the eval prints whether the session invoked
`craft:go-conventions` before its first write of a `.go` file. Which side
files it read before which write, only the log shows, since #654. A line that
fails in a run whose side file was not read is a case of the load, not of the
text (ADR 0009, step 3).

The load is measured as the triggers of the other conventions are, with no
sentence for Go in `rules.md`: two Go tasks in `tests/skill_load_eval.sh`,
given to Haiku subagents, a `count go-conventions` line, and a write check
that sees a `.go` file. That file has 330 lines, so its checks move first to
a file that it sources, in a commit of their own: a move with no change of
behaviour, which `tests/skill_load_checks_test.sh` proves unchanged (my
call).

### The pilot

Before the first batch of a stage, the eval runs one session of each new task
on the base, and prints its tokens, its time and its cost from the `result`
line of the log. The person sees the price before the batches of 10.

### In `make check`

Three tests run in `make check`, and each sources
`tests/go_conventions_harness.sh`: the setup, `fail`, and the stub `claude`,
`go` and `golangci-lint`.

`tests/go_conventions_checks_test.sh`:

- runs `--check` on recorded runs in `tests/fixtures/go_conventions/`: a run
  that keeps each line, and a case that fails each script check;
- runs the eval with a stub `claude` for its guards: the usage, a missing
  tool, a judge that fails its samples;
- checks the shape of the inventory: each line has a kind, a file of the map,
  a check that exists (a linter of `golangci.yml`, and a regex that `jq` can
  compile when the check has one; a check of the eval; or `judge`), and its
  tasks or `none`.

`tests/go_conventions_cases_test.sh` runs the checks on changed copies of
the recorded runs, for the cases of a check that no recorded run gives.
`tests/go_conventions_judge_test.sh` runs the judge with the stub `claude`:
its batches, its system prompt and a reply with no verdicts list (#529).
`tests/go_conventions_version_test.sh` runs `scripts/go-version.sh` of the
skill with a stub `go`.

## The stages

Each stage is one pull request. A stage starts after the last one merged,
with its numbers known (Q11). A base reuses the runs of the last stage when no
file that its task reads changed since.

| Pull request | It adds | Runs |
| --- | --- | --- |
| 1 | the machine part and the house choices: `SKILL.md` with the table, the house choices and the check of a module; `golangci.yml`; the README; the lens line and the Go tasks of the load eval; the eval, its checks, the inventory and the reference service; the new PDR and the line in PDR 0009 | the pilot; 10 `service` and 10 `cli` on the base; 10 `service` and 10 `cli` with the text: about 40 |
| 2 | the practices of each edit in `SKILL.md`, and `program.md` (Q12): each with the practices of its moment that failed in the runs of pull request 1 | 10 `service`, 10 `cli` |
| 3 | `tests.md`, `http.md`, `storage.md` | 10 `client` on the base; 10 `service` and 10 `client` |
| 4 | `concurrency.md`, `library.md` | 10 `library` and 10 `cli` on the base; 10 `client`, 10 `cli` and 10 `library` |
| 5 | `release.md` | 10 `release` on the base; 10 `release` |

About 150 runs when each stage adds its files, and fewer when the counts show
nothing to add. A stage whose runs show no failing practice adds no side
file: it records the counts in the inventory and the README, and ends.

The runs of pull request 1 have two jobs:

- The 20 runs with its text are the base of rule 2 of the inventory for each
  file of pull request 2: `SKILL.md`, `structure.md` and `program.md`
  (correction 3: the practices are counted with the house choices and the
  linter on).
- The 20 runs on the base are the control of the house choices: they show
  that the text changes what the agent does. They also record what the model
  does with no skill, for the person. The 10 `cli` runs on the base were added
  after the report gave about 30 runs: with no such runs, the choices of a
  CLI tool (go-flags, stderr, no logger) have no control. They cost about
  $27 at the floor price (my call).

## Changes in other files

Pull request 1:

- **`rules.md`** gets no Go sentence. On 2026-12-02 the load eval loaded the
  skill before the first write in 10 of 10 runs of the two Go tasks, with no
  sentence, so by ADR 0011 none goes in. The skill starts by its description.
- **`skills/review-loop/architecture-lens.md:19-22`.** One sentence: when the
  range changes a `.go` file, read the rules of
  `<skills>/go-conventions/SKILL.md` too, and each side file whose row of its
  table the range matches. With no such sentence, the lens reads no Go skill:
  it reads only the files that it names, and in real sessions 0 of 136 review
  subagents of a TypeScript change started a conventions skill
  (`docs/research/2026-11-15-skill-text-breadth.md:61`). Its run after: 5 runs
  of the lens by hand on a Go range of the reference service that breaks a
  house choice, with the count in the pull request, as #227 counted the
  TypeScript files read in 5 of 5 runs. `tests/review_loop_lens_eval.sh`, with 330 lines and a
  TypeScript fixture, stays as it is (my call).
- **`tests/skill_load_eval.sh`**, `tests/skill_load_checks_test.sh` and
  `tests/fixtures/skill_load/`: the move of the checks to a sourced file, then
  the Go tasks, the count and the recorded runs.
- **A new PDR** in `docs/pdr/`, with its line in the index of
  `docs/PRODUCT.md`: the stack of the skill. *Rests on:* lgr over `log/slog`
  (the code calls `log.Printf`, secrets are masked, a library takes `Logf`,
  the bridges both ways) as an exception to "Use the platform before reaching
  past it"; go-flags and its last release in 2024; routegroup, rest,
  testify, moq; no library for retries while repeater has no licence.
  *Revisit when* names signs that can be checked, as a Go release that a
  library of the stack fails to build with, or a licence file in repeater.
- **`docs/pdr/0009-next-task-from-the-goal.md`**, *Got in the way*: #522 goes
  ahead of M7 and M8, because the author's Go service needs it now.
- **`docs/ARCHITECTURE.md:113`**: a row for the skill and its tests; `:128-139`
  *Direction in text*: `rules.md` still names two conventions, review-loop names
  three, and the skill names the skills that its text names.
- **`README.md`**: the line of the skill. **`CONTRIBUTING.md`**: the eval and
  its checks. **`.claude-plugin/plugin.json`**, its marketplace entry and
  **`.codex-plugin/plugin.json`**: `go-conventions` in the description.
- **`tests/text_size.txt`**: the line of `SKILL.md`, and a flow line for each
  moment that reads more than one file of the skill.

Each later pull request: the line of its side file and its row in the table,
its flow lines, and its counts in the inventory and the README.

## How it works with other skills

- **`craft:architecture`.** Its principles hold. The skill gives the Go letter
  of two of them: a package by area is a module by area, and an interface at
  each boundary is the seam that a test needs, which *No interface by default*
  allows. The limits of size stay the project's (PDR 0005).
- **PDR 0006.** A library of the skill is the agent's pick after a no, and the
  first option of the question after a yes.
- **`craft:docker`** (`release.md`). The Dockerfile of a Go service follows
  it: a static binary with `CGO_ENABLED=0` on distroless
  `static-debian<N>:nonroot` (`skills/docker/SKILL.md:143`). `release.md`
  gives only the Go part of the build stage.
- **`craft:github`.** Commits (Q8). A workflow follows *GitHub Actions*: each
  `uses:` on its latest major, and the Go of CI not below the host's.
- **`craft:review-loop`.** The lens reads the skill for a Go range.
- **`craft:writing`.** The README of a Go project.

## Left to the builder

- The words of each rule, in the style of the other skills and within the
  budgets.
- The prompts of the tasks, the reference service, the samples of the judge,
  and the prompt of the judge.
- The Makefile fragment, and later the fragments of CI, GoReleaser and the
  Dockerfile, written from the docs of each tool at its version of the time.
- Each script check, with its comment on what it sees.
- How many sessions run at once, and a new run of a session that stops for a
  reason outside the task, as a spent limit.
- The flow lines and their targets; the names of the PDR and of the fixtures.

## Out of scope

- The move of the author's service to the rules: after pull request 1, in that
  repository: golangci-lint in its check, its instruction file, its code.
- #520 and #521: a default size of a file or a package.
- A review profile for `craft:review-loop`: an idea for later.
- An issue to the author of repeater for a licence file: only after the
  person's yes.
- A run of the eval in Codex or ZCode.
