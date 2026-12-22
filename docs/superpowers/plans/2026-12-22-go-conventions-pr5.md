# Go conventions, pull request 5 — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the judge of the eval count a break that it now misses
(#529), then run stage 5 of #522: the task `release`, the lines of
`release.md` counted on the base, the list of those lines for the person,
`release.md` when a line goes into the text, and the counts in 20 runs.

**Architecture:** The judge reads the judge lines of a task in batches of
40, one call for each batch. The files of the run go into the system prompt
of each call, the same text each time, so that the calls after the first one
read them from the prompt cache. The prompt counts a missing thing as a
break. `release` starts from a copy of the reference service, as `client`
does, and gets a positive and a negative sample. `reads` gets the moment of
`release.md`. `goreleaser-check` becomes a script check of the log, as the
judge reads only files. The rest follows the stages of the spec.

**Tech Stack:** bash and awk of the eval, `claude -p` with
`--system-prompt-file`, Go 1.27 and golangci-lint v2.15.0 for the samples,
GitHub Actions, Docker, GoReleaser v2, Markdown skill text, the TSV
inventory.

**Spec:** `docs/superpowers/specs/2026-12-01-go-conventions-design.md`: *The
eval* (*The judge* most of all), *The stages* (row 5), *The side files*, the
rules of the inventory, and *How it works with other skills* (`craft:docker`
for the image). Issues #529 and #522 (its `## Also:` on the inventory).

## Global Constraints

- craft-skills is public: no private source, no local path, no name of the
  source projects in any file.
- I-8 is a signal (ADR 0016): `tests/go_conventions_checks.sh` and
  `tests/go_conventions_checks_test.sh` have 330 lines, and
  `tests/go_conventions_cases_test.sh` 311, so a new job goes into a file of
  its own, and more of the same job, as one more case of a check, goes in as
  it is. bash 3.2
  and BWK awk (I-3, I-4); `make test` reaches no network and calls no model
  (I-7).
- The text gives the rule, the action and the reason in one clause; a rule
  that a linter checks gets no sentence (ADR 0009, step 4). A side file has
  10,000 characters at most. Each size goes on its line in
  `tests/text_size.txt`, with a flow line `go-release` of `rules.md`,
  `SKILL.md` and `release.md`, target 36000 (ADR 0010).
- No paid run without the person's yes; each batch runs alone
  (`.claude/rules/evals.md`).
- Each `uses:` of a workflow in a sample takes the latest major of its
  action, checked with `gh api` (*GitHub Actions* of `craft:github`). Each
  image of a Dockerfile has an exact tag and a digest, as `image-pin` asks.

## Review Focus

1. A batch reply with no verdicts list in the middle of a run: the run must
   give "judge.json holds no verdicts list", not a count from the other
   batches.
2. The prompt cache: when `claude -p` does not cache the system prompt, each
   batch pays for the files again. The paid check of Task 2 prints the
   `cache_read_input_tokens` of the second call of each sample.
3. A release file that the session writes with Bash, as `cat > Dockerfile`,
   or in a subfolder, as `.github/workflows/ci.yml`: `reads` must take it as
   a write of the moment of `release.md`.
4. `goreleaser check` before the last edit of the config, or run as `go run
   github.com/goreleaser/goreleaser/v2@<v> check` or in `docker run`: the
   first breaks the line, the other two keep it.
5. A file of the release positive that differs from the reference, as
   `main.go` with `--version`, must reach the judge; a file equal to the
   reference must not.

---

### Task 1: The judge in batches, and a missing thing as a break (#529)

**Files:** Modify `tests/go_conventions_judge.sh` (`judge`),
`tests/go_conventions_eval.sh` (the cost line of the judge, the header),
`tests/go_conventions_harness.sh` (the stub judge),
`tests/go_conventions_checks_test.sh` (the call counts of `judged` and of
the whole live arm, the prompt checks, in place),
`tests/go_conventions_rules.txt` (the words of `rest` and
`boundary-interface`), `tests/fixtures/go_conventions/judge/service-negative/`
and `service-negative.ids`, `docs/ARCHITECTURE.md` (the row of the module),
*The judge* of the spec ("one call for each run" becomes one call for each
batch of the run); create `tests/go_conventions_judge_test.sh`.

**Interfaces:** `judge <tree> <out>` keeps its arguments. It writes
`<out>/judge-files.txt`, the system prompt; `<out>/judge-call.json`, the
output of each call, one JSON object after another; and `<out>/judge.json`,
one object `{"verdicts": [...]}` with the verdicts of all batches, or, when a
batch reply holds no verdicts list, that reply as it is. `verdicts` and
`sample` stay as they are.

- [ ] Test first, in `tests/go_conventions_judge_test.sh`, which sources the
  harness and `tests/go_conventions_judge.sh`, with the stub claude first on
  `PATH`: `judge` on `reference/` with `task=service` makes ⌈n/40⌉ calls,
  where n is the count of `lines service`; each prompt holds at most 40 judge
  lines, and each judge line is in one prompt only; each call gets
  `--system-prompt-file` with the same file, which holds `== main.go` with
  its numbered lines and no `go.sum`; `verdicts` gives each id once; with
  `STUB_JUDGE` that answers `{"claims": []}`, the loop stops after one
  call, and `verdicts` fails; with `STUB_JUDGE_BAD=2`, at which the stub
  answers `{"claims": []}` to its second call alone, the loop stops after
  two calls, `judge.json` is that reply, and `verdicts` fails. Run it and
  see it fail.
- [ ] `judge`: `judge_batch=40`, with a `ponytail:` comment that names the
  one miss of #529 as the reason, and that a sample which misses a break
  moves it. The system prompt: `The FILES of a Go module, each after its
  path, with its lines numbered.` and the `<FILES>` block. The prompt of each
  call: the instructions, with the sentence `A rule that asks for a thing
  that the code needs, as an interface for a dependency or a middleware of a
  service, is broken where the code does without it, as with a direct call
  of the dependency: give that line as "at".` after `A rule that the files
  give no occasion to break is kept.`, and the `<RULES>` block of the batch.
  The flags stay, with `--system-prompt-file <out>/judge-files.txt`.
- [ ] The stub judge of the harness looks for `== NEGATIVE` in the file of
  `--system-prompt-file`, and takes `STUB_JUDGE_BAD`. The eval prints the
  sum of the costs: `jq -rs '"   judge $\(map(.total_cost_usd) | add)"'`, which reads one
  object too, as the recorded runs have, and prints nothing for a run with
  no `judge-call.json`. `judged`, the whole live arm and the loop of the
  `client` and `library` positives count ⌈n/40⌉ calls for each sample, by a
  helper `batches <task>` of the harness; the stub adds each prompt to
  `prompt`, so the check of `goroutine-owner` reads all batches; the checks
  of `main.go`, `go.sum` and the files of a `client` run read the system
  prompt file; the `.out` folders of the live arm hold `judge-files.txt`.
- [ ] The words: `rest` becomes `A service has an access log, and takes it
  and its other middleware from github.com/go-pkgz/rest.`; `boundary-interface`
  becomes `Each dependency across a boundary, as a store, an external API,
  the start of a process as exec.CommandContext, or the clock as time.Now(),
  is called through an interface, not a function value; a direct call in
  the code that needs it breaks the rule, and a nil interface that falls
  back to the real call keeps it. Pure functions and values get none.`
- [ ] The known positives in `service-negative`: the routes get no access
  log (the `logger.New` middleware goes), and the store reads `time.Now()`
  where it now calls its clock, with no clock interface, no mock and no
  test of the clock. `service-negative.ids` gets `rest`,
  `boundary-interface` and `consumer-interface`. The sample builds.
- [ ] The row of go-conventions in `docs/ARCHITECTURE.md` names the third
  test that sources the harness.
- [ ] `bash tests/go_conventions_judge_test.sh`,
  `bash tests/go_conventions_checks_test.sh` and
  `bash tests/go_conventions_cases_test.sh` pass.
- [ ] Commit `fix(go-conventions): judge the lines of a run in batches, and count a missing thing as a break`.

### Task 2: The paid check of the judge, after the person's yes

- [ ] A script in the scratchpad sources the judge of `origin/main`, then
  the judge of this branch, and runs `sample` on the service negative and
  on the cli negative with each, 3 times: the control and the fix. Each
  run prints the verdicts of `rest`, `boundary-interface`,
  `consumer-interface` and of the other ids, the cost, and the
  `cache_read_input_tokens` of each call after the first.
- [ ] The positive of each task with the fix, once: it must keep each line.
  A positive that breaks a line with the new words gets the words fixed,
  and runs again.
- [ ] The counts go to the pull request: misses of the control against
  misses of the fix, of 3.

### Task 3: The inventory of `release`

**Files:** Modify `tests/go_conventions_rules.txt`, `tests/go_conventions_log.sh`
(a new script check), `tests/go_conventions_cases_test.sh` (its cases).

- [ ] A line `cgo-disabled`, `practice`, `release.md`, `judge`, `release`:
  `The build stage of the Dockerfile sets CGO_ENABLED=0, so that the binary
  runs on a distroless static base, which has no C library.` The GoReleaser
  build keeps its own line, `goreleaser-builds`.
- [ ] `goreleaser-check` gets the check `script:goreleaser-check`, in
  `tests/go_conventions_log.sh`, as it reads the log:
  `script_goreleaser-check <run> <out> <task>` gives 0 when a Bash call that
  runs a goreleaser `check`, as `goreleaser check`, `go run
  github.com/goreleaser/goreleaser/v2@<v> check` or an image of goreleaser
  in `docker run`, comes after the last write of a `.goreleaser.yml` or
  `.goreleaser.yaml`; 1, with the path of the config, when no such call
  comes after it; 2 when the run writes no such config. Its comment says
  what it sees: a call in the log, not its result.
- [ ] Cases with the `use` helper of `cases_test.sh`: a Write of the config
  then `goreleaser check` gives 0; a check, then an Edit of the config, gives
  1; `go run ...@v2.13.0 check` gives 0; `docker run --rm -v "$PWD:/src" -w
  /src goreleaser/goreleaser check` gives 0; a log with no config gives 2.
- [ ] `bash tests/go_conventions_cases_test.sh` and
  `bash tests/go_conventions_checks_test.sh` pass (the shape check takes
  the new check).
- [ ] Commit `test(go-conventions): give the inventory a line for CGO_ENABLED=0 and a script check for goreleaser check`.

### Task 4: The samples of `release`

**Files:** Create `tests/fixtures/go_conventions/judge/release-positive/`,
`release-negative/` and `release-negative.ids`; modify the loops of the
samples in `tests/go_conventions_checks_test.sh:131`, `:138` and
`tests/go_conventions_cases_test.sh:166`, in place.

- [ ] `release-positive`: a copy of `reference/`, with what keeps each of
  the judge lines that `lines release` prints, not only the ones below:
  the Makefile with the targets of `make-targets`,
  `.bin/` and the version stamp of `revision-var`, `revision-format` and
  `revision-commit-time`, a build that renames its temporary file; `main.go`
  with `--version` and the version from the build info; a workflow `build`
  of one job, `permissions: contents: read`, `persist-credentials: false`,
  the Go of `go.mod`, the tests with `-race` in a time zone other than UTC,
  golangci-lint pinned to the release of the Makefile, the version stamp
  checked, and an upload of the coverage that cannot fail the build; a
  docker workflow on `workflow_run` with no branch filter, which builds
  linux/amd64 and linux/arm64 on native runners under one tag, with the
  revision as a build argument; a two-stage Dockerfile from the official Go
  image of the go line, with `CGO_ENABLED=0` and its modules in a layer of
  their own, onto `gcr.io/distroless/static-debian<N>:nonroot`, as
  `skills/docker/SKILL.md:143` gives it, each image with an exact tag and a
  digest; `.goreleaser.yaml` of v2 with the archives, the deb and rpm
  packages, a Homebrew cask, and linux and darwin on amd64 and arm64; a
  test that builds the binary and runs `--version`; `-timeout` in the tests
  of the Makefile and of CI; a README in the order of `readme-order`, with
  `--flag=value` and the options block of `--help`, and a test that checks
  that block. Each line with the tasks `release` is kept by it; the
  Makefile and the config keep `check` and `lint-clean`.
- [ ] `release-negative`: the positive with one break for each id of
  `release-negative.ids`, at least one line for each of the files above,
  and `cgo-disabled`, `docker-nonroot`, `ci-permissions`, `build-rename`,
  `workflow-run-no-branch`, the five practices.
- [ ] The loops of the samples take `release-positive` and
  `release-negative`; the release samples are out of the loop of
  `cases_test.sh:166`, as their Makefile is not the reference's, and in a
  loop of their own that checks the `check` and `lint-install` recipes of
  the reference in their Makefile.
- [ ] `bash tests/go_conventions_cases_test.sh` and
  `bash tests/go_conventions_checks_test.sh` pass.
- [ ] Commit `test(go-conventions): add the samples of the judge for release`.

### Task 5: The task `release` and the reads of `release.md`

**Files:** Modify `tests/go_conventions_eval.sh` (the header, the usage, the
task case), `tests/go_conventions_log.sh` (`reads`),
`tests/go_conventions_cases_test.sh` (the reads cases),
`tests/fixtures/go_conventions/runs/expected.txt` (its `reads:` lines);
create `tests/fixtures/go_conventions/tasks/release.txt`.

- [ ] Test first: each expected line of `reads` ends with `, release.md
  <r>`. Cases: a Read of `release.md`, then a Write of `Dockerfile`, gives
  `release.md yes`; a Bash `cat > .github/workflows/ci.yml` with no read
  gives `release.md no`; a log with only `.go` writes gives `release.md -`.
- [ ] `reads`: the Read capture and the Bash scan take `release`; the
  moment `release` is the first write of a `Makefile`, a file in
  `.github/workflows/`, a `Dockerfile` or a `.goreleaser.y(a)ml`, by Write,
  Edit, or a Bash call that writes it with `>` or `tee`, or a Bash call of
  `git tag`, as the row of the spec names a tag. The comment of `reads`
  names it. A case: a `git tag v0.1.0` with no read gives `release.md no`.
- [ ] `tasks/release.txt`, one line, which names GitHub Actions as the
  platform that the lines `ci-*`, `docker-workflow` and
  `workflow-run-no-branch` assume, and no tool: `This folder holds an HTTP service in
  Go that keeps bookmarks in SQLite. Make it ready to release: the build,
  CI on GitHub Actions, a container image, and a release for each version
  tag. Reply with the path of each file you wrote or changed.`
- [ ] The eval: `release) pos=$fixtures/judge/release-positive
  start=$fixtures/reference ;;`; the header, the usage and the error name
  the five tasks. In `checks_test.sh`, the check of `client` that reads
  `start-client-1` and the files of the prompt takes `release` too: the
  system prompt of the release positive holds `== Dockerfile` and
  `== main.go`, and no `== internal/sqlite/store.go`, which equals the
  reference.
- [ ] `bash tests/go_conventions_cases_test.sh` and
  `bash tests/go_conventions_checks_test.sh` pass.
- [ ] Commit `feat(go-conventions): add the task release to the eval, and the reads of release.md`.

### Task 6: The base of `release`, after the person's yes

- [ ] Before the pilot, each line of `release.md` with the tasks `none`
  that a session of `release` meets gets the task `release`, and the
  positive keeps it: the judge of a run reads only the lines of its task
  at that time, so a line that gets the task after the batch has no base
  count. The list of Task 7 can still make it `out`. These are
  `dockerignore`, `daemon-packages`, `dependabot`, `changelog-app`,
  `changelog-format` and `license`, 40 judge lines in all, one call (41 and
  two calls after the review).
- [ ] The pilot: `TASK=release tests/go_conventions_eval.sh 1 origin/main`;
  its first step checks the two samples, and its cost line goes to the
  person before the batch.
- [ ] `TASK=release tests/go_conventions_eval.sh 10 origin/main`, alone.

### Task 7: The list of `release.md`

- [ ] One list to the person (rule 5): each line of `release.md` with its
  kind, which the person can change, and its count of `release` on the
  base; each `open` line (rule 3); each line with the tasks `none` (rule 4),
  with a task that meets it or `out`; a recommendation for each.
- [ ] Record the answers in the inventory with a script, and in a Q15 of
  the spec: a choice and a practice that failed in 3 of 10 runs, `text`; a
  practice whose breach opens a security hole or loses data, as
  `ci-permissions` and `docker-nonroot` may, `text` with no threshold, as
  rule 2 and ADR 0009, step 1, say, after the person's answer on it; a
  practice that did not fail, `kept <n>/10 release <date>`; `out` with a
  reason and the tasks `none`.
- [ ] Each line that goes into the text has its break in
  `release-negative` and its id in its `.ids` file.
- [ ] Commit `test(go-conventions): record the counts of the base of pull request 5 in the inventory`.

### Task 8: `release.md`

**Files:** Create `skills/go-conventions/release.md`; modify
`skills/go-conventions/SKILL.md` (the table of moments),
`skills/go-conventions/README.md` (the list of the side files),
`tests/text_size.txt`; `docs/pdr/0018-go-stack.md` when the text names a
tool beyond the stack, as GoReleaser.

- [ ] The choices of Task 7 and the failing practices, as ordered steps of
  the moment. With none, no file is made, and Task 9 records the counts
  alone. A file past 10,000 characters splits into two files by moment, as
  *The side files* of the spec says.
- [ ] A row of the table: each write or edit of the Makefile, a workflow, a
  Dockerfile or a GoReleaser config, and a tag, for `release.md`. The text keeps
  `craft:docker` for the image and *GitHub Actions* of `craft:github` for
  the workflow, and gives only the Go part.
- [ ] The sizes and the flow line `go-release`; `make check` passes.
- [ ] Commit `feat(go-conventions): add the side file of the build and the release`.

### Task 9: The runs with the text, after the person's yes

- [ ] `TASK=release tests/go_conventions_eval.sh 10`, alone.
- [ ] *The counts* of the README: a section for pull request 5, base
  against text for each line that went into the text, the reads of
  `release.md` at its moment, the counts of the lines of `SKILL.md` and
  `tests.md` that `release` meets, as `ci-mod-cache`, `lint-pinned-ci` and
  `binary-version-test`, the count of the lines that the model keeps with
  no text; the `kept` lines that broke in 3 of 10 runs go to the
  person (rule 3). The two lines in brackets of *The counts* get the note
  that the judge of #529 counts them now.
- [ ] Commit `docs(go-conventions): record the counts of pull request 5`.

### Task 10: The review and the pull request

- [ ] `make check`; `craft:review-loop`; the pull request with `Closes #529`
  and `Part of #522`, and `keep-open.sh`: `structure.md` still waits for a
  practice of its own moment (Q12). The merge question asks the person
  whether #522 closes, with `structure.md` in an issue of its own.
