# Go conventions, pull request 3 — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the task `client` to the eval, count the lines of `tests.md`,
`http.md` and `storage.md` on the base, put the person's list of pull
request 3 into those side files, and count the text in 20 runs.

**Architecture:** The prompt of each task moves out of
`tests/go_conventions_eval.sh` into `tests/fixtures/go_conventions/tasks/`,
as the script is at 324 of the 330 lines of I-8. `client` starts from a copy
of `reference/`, as the spec's table of tasks says, and gets a positive and
a negative sample for the judge. The base of `service` is the 10 runs of
2026-12-05 with the text of pull request 2: no file that the task reads
changed since (the spec's *The stages*). Each side file gets only the
choices of the person's list and the practices that failed in at least 3 of
10 runs of a task on the base; a file with none comes in no pull request.

**Tech Stack:** bash and awk of the eval, Go 1.27 and golangci-lint v2.15.0
for the samples, Markdown skill text, the TSV inventory.

**Spec:** `docs/superpowers/specs/2026-12-01-go-conventions-design.md`: *The
eval*, *The stages* (row 3), *The side files*, rules 1 to 5 of the inventory
with rule 3 as amended on 2026-12-05, and Q12.

## Global Constraints

- craft-skills is public: no private source, no local path, no name of the
  source projects in any file.
- A code file has at most 330 lines (I-8); bash 3.2 and BWK awk (I-3, I-4);
  `make test` reaches no network and calls no model (I-7).
- The text gives the rule, the action and the reason in one clause; a rule
  that the lint config checks gets no sentence (ADR 0009, step 4).
- A side file: cap 10,000 characters; the targets of the spec are about
  8,500 for `tests.md`, 5,100 for `http.md` and 4,400 for `storage.md`. Each
  size goes on its line in `tests/text_size.txt`, with a flow line for each
  moment that reads more than one file (ADR 0010).
- No paid run without the person's yes; each batch runs alone
  (`.claude/rules/evals.md`).

## Review Focus

1. The agent does not read a side file at its moment: the logs show each
   read of `tests.md` before the first write of a `_test.go` file, of
   `http.md` before the first write of a file that imports `net/http`, and
   of `storage.md` before the first write of a file that imports
   `database/sql` or a driver.
2. A `client` run starts from `reference/`, which keeps each line: a count
   of `client` on a line that the copy already holds, as `check-target`,
   says nothing of the run. The README names such lines.
3. The client positive breaks a judge line of `client`: the eval then stops
   before the sessions, after about $1.
4. A new sentence contradicts a house choice of pull requests 1 and 2.
5. A kind or a result in the inventory that the shape check refuses.

---

### Task 1: The prompts of the tasks move into fixtures

**Files:** Modify `tests/go_conventions_eval.sh`; create
`tests/fixtures/go_conventions/tasks/service.txt` and `cli.txt`.

- [ ] Each prompt goes, word for word, into `tasks/<task>.txt`; the eval
  reads `ask` from it, and a task with no such file exits 2 with the usage.
- [ ] `bash tests/go_conventions_checks_test.sh`: its stub run keeps the
  prompt in `ask-<task>-<n>`; the test passes unchanged.
- [ ] Commit `refactor(go-conventions): move the prompts of the eval's tasks into fixtures`.

### Task 2: The task `client`

**Files:** Modify `tests/go_conventions_eval.sh`,
`tests/go_conventions_checks_test.sh`; create `tasks/client.txt`.

- [ ] Test first, with the stub claude: a run of `TASK=client` finds the
  files of `reference/` in its folder before the session, and a run of
  `service` finds an empty folder.
- [ ] `tasks/client.txt`: the service in this folder keeps bookmarks; add a
  client of an external API that gives the title of a page, as
  `GET <base>/v1/title?url=<url>` with a key in the header
  `Authorization: Bearer <key>`; the service fetches the title of each new
  bookmark in the background, with retries and a time limit; its settings
  are the base URL and the key of the API. It says nothing of how.
- [ ] `client` copies `reference/` into the run's folder before the session;
  its positive is `judge/client-positive`. The usage names `client`.
- [ ] Commit `feat(go-conventions): add the task client to the eval`.

### Task 3: The samples of `client`

**Files:** Create `tests/fixtures/go_conventions/judge/client-positive/`,
`client-negative/` and `client-negative.ids`; modify
`tests/go_conventions_cases_test.sh` (the loop of the Makefiles).

- [ ] `client-positive`: `reference/` with a package of the title API: an
  interface in the consumer, a retry helper with a doubling delay up to a
  limit and a sleep that ends with the context, an `http.Client` with a
  timeout, a send of the bookmark's id that never blocks, the key through
  `lgr.Secret`, one `Validate` for the two settings, and tests that read
  recorded payloads from `testdata/`. Its `make check` passes.
- [ ] `client-negative`: the positive with six breaks, one id a line in
  `client-negative.ids`: `client-timeout`, `cancel-sleep`,
  `nonblocking-event-send`, `retry-backoff`, `mask-secrets`, `decorator`.
- [ ] `bash tests/go_conventions_cases_test.sh` passes with the two new
  Makefiles in its loop.
- [ ] Commit `test(go-conventions): add the samples of the judge for client`.

### Task 4: The base of `client`, after the person's yes

- [ ] `TASK=client tests/go_conventions_eval.sh 10 <the base commit of the
  branch>`, alone. Its first step checks the two samples.
- [ ] `--check` of the runs of 2026-12-05 for `service`, and of the new
  logs for `client`: the count of each line of `tests.md`, `http.md` and
  `storage.md`, of `decorator`, `mask-secrets` and `validate-settings`, and
  of each `kept` line that `client` breaks in 3 of 10 runs (rule 3).

### Task 5: The list of pull request 3

- [ ] One list to the person (rule 5): each `open` line of the three files
  and each other line above with its counts and a recommendation; each
  practice of the three files with its count.
- [ ] Record the answers as Q13 in the spec, and in the inventory with a
  script, as Q12 was: `choice` and `text`, `kept`, or `out` with a reason.
- [ ] `bash tests/go_conventions_checks_test.sh`; commit
  `test(go-conventions): record the decisions of the list of pull request 3 in the inventory`.

### Task 6: `tests.md`, `http.md` and `storage.md`

**Files:** Create the three side files that the list fills; modify
`skills/go-conventions/SKILL.md` (the table of moments),
`tests/text_size.txt`.

- [ ] Each file: the choices and the failing practices of its moment, as
  ordered rules. A file with none is not made.
- [ ] Rows of the table of moments, as the spec gives them: a `_test.go`
  file; a file that imports `net/http`; a file that imports `database/sql`,
  `sqlx` or a SQL driver.
- [ ] The sizes, and a flow line `go-tests`, `go-http`, `go-storage` of
  `rules.md`, `SKILL.md` and the file; `make check` passes.
- [ ] Commit `feat(go-conventions): add the side files of tests, HTTP and storage`.

### Task 7: The runs with the text, after the person's yes

- [ ] `TASK=service tests/go_conventions_eval.sh 10`, then `TASK=client
  tests/go_conventions_eval.sh 10`, alone, one after the other.
- [ ] *The counts* of the README: each line that went into the text, base
  against text; the reads of each side file at its moment; the `kept`
  lines that broke in 3 of 10 runs go to the person again (rule 3).
- [ ] Commit `docs(go-conventions): record the counts of pull request 3`.

### Task 8: The review and the pull request

- [ ] `make check`; `craft:review-loop`; the pull request with
  `Part of #522`.
