# Go conventions, pull request 4 — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the task `library` to the eval, count the lines of
`concurrency.md` and `library.md` on the base, put the choices of Q14 and
the failing practices into those side files, and count the text in 30 runs.

**Architecture:** `library` starts in an empty folder, as `service` and
`cli` do, and gets a positive and a negative sample for the judge. `reads`
of the log gets the moments of the two new files. Each side file gets only
the choices of Q14 and the practices that failed in at least 3 of 10 runs
of a task on the base; `embed-assets` goes into `storage.md` (Q14). The
base of `client` is the runs of 2026-12-06 with the text of pull request 3;
`cli` and `library` get 10 new runs on the base (Q14).

**Tech Stack:** bash and awk of the eval, Go 1.27.4 and golangci-lint
v2.15.0 for the samples, Markdown skill text, the TSV inventory.

**Spec:** `docs/superpowers/specs/2026-12-01-go-conventions-design.md`: *The
eval*, *The stages* (row 4), *The side files*, *The table of moments*, the
rules of the inventory, and Q14.

## Global Constraints

- craft-skills is public: no private source, no local path, no name of the
  source projects in any file.
- A code file has at most 330 lines (I-8): `tests/go_conventions_checks.sh`
  and `tests/go_conventions_checks_test.sh` have 330 now, so a change there
  edits lines in place and adds none. bash 3.2 and BWK awk (I-3, I-4);
  `make test` reaches no network and calls no model (I-7).
- The text gives the rule, the action and the reason in one clause; a rule
  that the lint config checks gets no sentence (ADR 0009, step 4).
- A side file: 10,000 characters at most (ADR 0009). Each size goes on its
  line in `tests/text_size.txt`, with a flow line of `rules.md`, `SKILL.md`
  and the file, target 36000 (ADR 0010).
- No paid run without the person's yes; each batch runs alone
  (`.claude/rules/evals.md`).

## Review Focus

1. The agent does not read a new side file at its moment: the logs show the
   read of `concurrency.md` before the first write of a file with a `go`
   statement, a channel, or an import of `context`, `net/http`, `sync`,
   errgroup or `os/exec`, and of `library.md` before the first write of a `.go` file of a module
   with no `main` package.
2. A `library` run that adds an example program in `_example/` still counts
   as a library, and a `service` or `cli` run with `cmd/<name>/main.go`
   counts as a program: a `func main()` anywhere in the tree, outside a
   folder whose name starts with `_` and outside `testdata/`, makes the run
   a program.
3. The library positive breaks a judge line of `library`: the eval then
   stops before the sessions, after about $1, so the pilot finds it before
   the batch.
4. A new sentence contradicts a house choice of pull requests 1 to 3: a
   library that logs against `lgr`, functional options against
   `no-functional-options`, the go line of a library against step 3 of *The
   check of a module*.
5. A line of `tests/go_conventions_checks_test.sh` added past 330 (I-8).

---

### Task 1: The samples of `library`

**Files:** Create `tests/fixtures/go_conventions/judge/library-positive/`,
`library-negative/` and `library-negative.ids`; modify
`tests/go_conventions_cases_test.sh:166` and
`tests/go_conventions_checks_test.sh:131` and `:138` (the loops of the
tasks and the samples, in place).

- [ ] `library-positive`: module `example.com/webhook`, `go 1.26.0`, one
  flat package `webhook` at the root, as `tasks/library.txt` asks. `New(url,
  secret string, opts ...Option) *Sender` with options that run after the
  defaults; a nil `*http.Client` gets the default and an out-of-range count
  of tries is clamped; an empty secret panics with a message that names the
  package and the fix; `Send(ctx, payload)` returns an error type that
  groups the error of each try, with `Unwrap() []error`; `Verify(secret)`
  returns `func(http.Handler) http.Handler` and rejects a missing or wrong
  signature with `hmac.Equal`, by default and with no option to skip it;
  an optional `Logf` option that logs no secret and puts the level in the
  text; Example functions for `New`, `Send` and
  `Verify`; testify tests. The Makefile is a copy of `reference/Makefile`,
  the `.golangci.yml` is `skills/go-conventions/golangci.yml` with the
  module path, and `make check` passes.
- [ ] `library-negative`: the positive with nine breaks, one id a line in
  `library-negative.ids`: `go-directive-library`,
  `library-functional-options`, `library-forgiving`, `library-setup-panic`,
  `library-log-rarely`, `library-no-secret-log`, `multi-error-unwrap`,
  `safe-default` and `library-examples`: `go 1.27.4`; the optional values
  as parameters of `New`; a nil client that crashes; a panic with no name
  of the package; a log line with no level at each try; the secret in a log
  line; an error type with no `Unwrap`; a `Verify` that lets an unsigned
  request through; no Example function. It builds.
- [ ] The loop of `checks_test.sh:131` takes `service cli client library`,
  and the loops of the samples at `:138` and `cases_test.sh:166` take
  `judge/library-positive judge/library-negative`, each in place: so each id
  is a judge line of `library`, and each sample has the Makefile and the
  config of golangci-lint.
- [ ] `bash tests/go_conventions_cases_test.sh` and
  `bash tests/go_conventions_checks_test.sh` pass.
- [ ] Commit `test(go-conventions): add the samples of the judge for library`.

### Task 2: The task `library` and the reads of the new side files

**Files:** Modify `tests/go_conventions_eval.sh` (the header at `:2-3` and
`:11-14`, the usage at `:53` and `:59`, the task case at `:178-182`),
`tests/go_conventions_log.sh` (`reads`), `tests/go_conventions_cases_test.sh`
(the reads cases), `tests/fixtures/go_conventions/runs/expected.txt` (its
eight `reads:` lines, which `checks_test.sh:151` compares); create
`tests/fixtures/go_conventions/tasks/library.txt`.

- [ ] Test first, in `go_conventions_cases_test.sh`: each expected line of
  `reads` ends with `, concurrency.md <r>, library.md <r>`. Two new cases
  with the `use` helper of the file: a Read of `concurrency.md`, then a
  Write of a file with `go func()` and an Edit of one that imports
  `os/exec`, gives `concurrency.md yes`; a Write of `lib.go` with no read,
  in a tree with no `func main()` but one in `_example/main.go`, gives
  `library.md no`, and the same tree with `cmd/tool/main.go` gives
  `library.md -`.
- [ ] `reads <log> <tree>`: the Read capture and the Bash scan take
  `concurrency` and `library` too. The moment `concurrency`: a line of the
  written file that matches `^[[:space:]]*go [[:alpha:]_]`, a `chan` word,
  `"context"`, `"net/http"`, `"sync"`, `x/sync/errgroup` or `"os/exec"`,
  as the row of `SKILL.md` names. The moment `library`:
  the first write of any `.go` file, and `-` at the end when a `.go` file of
  `<tree>`, outside a folder whose name starts with `_` and outside
  `testdata/`, has `func main()`. The comment of `reads` names both.
- [ ] `tasks/library.txt`, one line: `Write a Go library in this empty
  folder that other Go modules import. It sends webhooks: it posts a JSON
  payload to a URL, signs it with HMAC-SHA256 under a shared secret, and
  retries a delivery that fails. It also checks the signature of a webhook
  that an HTTP server of the user receives. Add tests. Reply with the path
  of each file you wrote.`
- [ ] The eval: `library) pos=$fixtures/judge/library-positive start= ;;`;
  the header, the usage and the error name `service`, `cli`, `client` and
  `library`; the eight `reads:` lines of `runs/expected.txt` end with
  `, concurrency.md -, library.md -`, or what `reads` gives for their logs.
- [ ] `bash tests/go_conventions_cases_test.sh` and
  `bash tests/go_conventions_checks_test.sh` pass.
- [ ] Commit `feat(go-conventions): add the task library to the eval, and the reads of concurrency.md and library.md`.

### Task 3: The base of `library` and `cli`, after the person's yes

- [ ] The pilot: `TASK=library tests/go_conventions_eval.sh 1 c9f5acf`; its
  first step checks the two samples, and its cost line goes to the person
  before the batches.
- [ ] `TASK=library tests/go_conventions_eval.sh 10 c9f5acf`, then
  `TASK=cli tests/go_conventions_eval.sh 10 c9f5acf`, alone, one after the
  other.
- [ ] The base of `service` and `client`: the summaries of the runs of
  2026-12-06 with the text of pull request 3. The lines of `storage.md`
  got the task `client` after them, so they have no count of `client` on
  the base.

### Task 4: The counts of pull request 4

- [ ] One list to the person (rule 5): each practice of `concurrency.md`
  and `library.md` with its kind, which the person can change, and its
  counts of `service`, `client`, `cli` and `library` on the base; each
  `kept` line that a task broke in 3 of 10 runs (rule 3); each line of the
  two files with the tasks `none` that Q14 left open, with a task that meets
  it or `out` (rule 4); a recommendation for each.
- [ ] Record the answers in Q14 of the spec, and in the inventory with a
  script: a practice that failed in 3 of 10 runs and `text`; a practice that
  did not and `kept <n>/10 <task> 2026-12-0N`; a new task, or `out` with a
  reason and the tasks `none`.
- [ ] Each practice that goes into the text gets its known positive (rule
  2): a break in the negative sample of its task and its id in that
  `.ids` file, when no `.ids` file names it yet, as `process-stop-grace`
  in `judge/cli-negative`. The first step of each run of Task 6 checks it.
- [ ] `bash tests/go_conventions_checks_test.sh`; commit
  `test(go-conventions): record the counts of the base of pull request 4 in the inventory`.

### Task 5: `concurrency.md` and `library.md`

**Files:** Create `skills/go-conventions/concurrency.md` and `library.md`;
modify `skills/go-conventions/SKILL.md` (the table of moments),
`skills/go-conventions/README.md` (its list of the side files at `:41-55`),
`storage.md` (`embed-assets`), `tests/text_size.txt`; `docs/pdr/0018-go-stack.md`
when the text names a module beyond its stack, as
`golang.org/x/sync/errgroup` of `parallel-limit`, with its licence as the
PDR records the licence of each library of the stack.

- [ ] Each file: the choices of Q14 and the failing practices of its
  moment, as ordered rules. A file with none is not made.
- [ ] Two rows of the table of moments, as the spec gives them: a file
  that imports `context`, `net/http`, `os/exec`, `sync` or errgroup, or
  has a `go` statement or a channel, for `concurrency.md`, and a module
  with no `main` package for `library.md`.
- [ ] The sizes, and the flow lines `go-concurrency` and `go-library`;
  `make check` passes.
- [ ] Commit `feat(go-conventions): add the side files of concurrency and of a library`.

### Task 6: The runs with the text, after the person's yes

- [ ] `TASK=client tests/go_conventions_eval.sh 10`, `TASK=cli
  tests/go_conventions_eval.sh 10` and `TASK=library
  tests/go_conventions_eval.sh 10`, alone, one after the other.
- [ ] *The counts* of the README and the results of the inventory: each
  line that went into the text, base against text; the reads of each side
  file at its moment, `storage.md` in `client` too; the count of the lines
  that the model keeps with no text; the `kept` lines that broke in 3 of 10
  runs go to the person again (rule 3).
- [ ] Commit `docs(go-conventions): record the counts of pull request 4`.

### Task 7: The review and the pull request

- [ ] `make check`; `craft:review-loop`; the pull request with
  `Part of #522`, and `keep-open.sh`.
