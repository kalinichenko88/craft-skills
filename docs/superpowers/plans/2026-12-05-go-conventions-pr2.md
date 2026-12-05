# Go conventions, pull request 2 — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Put the person's stage-2 choices (Q12) and the five practices that
failed in the runs of pull request 1 into `craft:go-conventions`, record Q12
in the inventory, fix step 3 for a pin that an older Go built, and fix #532.

**Architecture:** The text goes where the spec's map puts it: the practices of
each edit into `SKILL.md`, the practices of a program's `main`, options and
stop into a new side file `program.md`, with a row in the table of moments.
`structure.md` waits: its two failing practices are about input, which each
edit meets, so they go into `SKILL.md` (my call, recorded in the spec). The
inventory records each decision; the eval then counts the new text.

**Tech Stack:** Markdown skill text, the TSV inventory, bash tests, the paid
eval `tests/go_conventions_eval.sh`.

**Spec:** `docs/superpowers/specs/2026-12-01-go-conventions-design.md`, with
Q12 and rule 3 as amended on 2026-12-05.

## Global Constraints

- craft-skills is public: no private source, no local path, no name of the
  source projects in any file.
- The text gives the rule, the action and the reason in one clause; a rule
  that the lint config checks gets no sentence (ADR 0009, step 4).
- `SKILL.md`: cap 20,000 characters, target 15,000; a side file 10,000.
  Each changed size goes on its line in `tests/text_size.txt` (ADR 0010).
- `.claude/rules/skill-text.md` and `.claude/rules/evals.md` hold for each
  edit of the text and each run.
- No paid run without the person's yes.

## Review Focus

1. The agent does not read `program.md`: the eval log shows each Read of it;
   a run that writes `main.go` and never reads it is a failure of the step
   of reading (ADR 0009, step 3), not of the rule.
2. A new sentence contradicts a house choice of pull request 1, as a
   component's unexported fields against the settings of an adapter, or the
   lgr options against `lgr.SetupStdLogger`.
3. A rule whose check is `judge` that the judge cannot see in the files of a
   run.
4. The new `lint-install` recipe on macOS `sh` and on Linux `dash`, with a
   failing download and with a good one.
5. A kind or a result in the inventory that the shape check refuses.

---

### Task 1: The inventory records Q12

**Files:** Modify `tests/go_conventions_rules.txt`.

- [ ] Apply Q12 with a script, from the counts of the runs of 2026-12-03:
  - the 20 choices: kind `choice`, result `text`; `provider-interface` gets
    the file `SKILL.md`, and `strict-decode` and `reject-invalid` too;
  - the 5 failing practices: result `text`;
  - the 12 other broken `open` lines, the 26 `open` lines and 12 practices
    with the tasks `none`, and `platform-files`, `option-list-delim` and
    `fs-errnotexist`: result `out Q12: <reason>`, tasks `none`;
  - the 83 kept `open` lines: `kept <n>/10 <task> 2026-12-03`, with the
    task that kept it in the fewest runs, its tasks unchanged;
  - `mask-secrets` and `validate-settings` get the task `client`.
- [ ] Add the lines of #522 for setters (`SetX`, `WithX`) and the details of
  go-flags: kind `open`, result `out Q12: no task meets it`. The line of an
  adapter's settings goes `out` by the person's answer, as
  `component-fields` and `zero-defaults` cover it.
- [ ] Run `bash tests/go_conventions_checks_test.sh`: last line
  `go_conventions_checks_test: ok`.
- [ ] Commit `test(go-conventions): record the decisions of the list of pull request 2 in the inventory`.

### Task 2: `SKILL.md` and `program.md`

**Files:** Modify `skills/go-conventions/SKILL.md`; create
`skills/go-conventions/program.md`; modify `tests/text_size.txt`.

- [ ] `SKILL.md`: a row in the table of moments for `program.md`; the house
  choices gain the files, the names, the types and functions, the errors,
  the CLI lines and the lgr options of Q12, and the two practices of input;
  Q3 gains `provider-interface`; the lint bullet says that each issue is
  fixed in the code and only a false finding goes out.
- [ ] `program.md`: `run-main` with `cli-error-line`, `option-checks`,
  `bind-first` and `shutdown-limit`, as ordered steps of writing `main`.
- [ ] Step 3: a pin whose release an older Go built moves to the latest
  release; `golangci-lint version` names that Go.
- [ ] Record the sizes in `tests/text_size.txt`, with the flow line
  `go-program` of `rules.md`, `SKILL.md` and `program.md`; `make check`
  passes.
- [ ] Commit `feat(go-conventions): add the choices of the list of pull request 2 and the side file of a program`.

### Task 3: `lint-install` fails when the download fails (#532)

**Files:** Modify the fragment in `skills/go-conventions/SKILL.md`,
`tests/fixtures/go_conventions/reference/Makefile` and its three copies in
`judge/`; modify `tests/go_conventions_cases_test.sh`.

- [ ] Test first: the `lint-install` recipe of `reference/Makefile` is the
  one of the fragment in `SKILL.md`; with a `curl` stub that fails, `make
  lint-install` exits non-zero; with a stub that prints a script, `sh` gets
  `-b <dir> <version>`. See it fail on the old recipe.
- [ ] Recipe: the script of the pinned tag from
  `https://raw.githubusercontent.com/golangci/golangci-lint/$(GOLANGCI_LINT_VERSION)/install.sh`,
  downloaded into a variable before `sh` runs it, as #532 gives it.
- [ ] Test passes; commit `fix(go-conventions): stop lint-install when the download of the install script fails`.

### Task 4: The README and the spec

**Files:** Modify `skills/go-conventions/README.md`, the spec.

- [ ] *What you get*: the new choices in a few lines, and `program.md`.
- [ ] *What it does not do*: the lines that went `out` in Q12, by the
  inventory, as `.claude/rules/skill-text.md` asks for a declined candidate.
- [ ] Commit `docs(go-conventions): describe the choices of pull request 2`.

### Task 5: The runs, after the person's yes

- [ ] `TASK=service tests/go_conventions_eval.sh 10` and `TASK=cli
  tests/go_conventions_eval.sh 10`, alone, one after the other.
- [ ] *The counts* of the README: each choice of Q12 and each practice of
  the text, with the runs of 2026-12-03 as the base; whether each run read
  `program.md`; the count of the `kept` lines, 97 after Q12. A practice
  still at 3 of 10 or more goes to the summary.
- [ ] Each `kept` line that a new run of its task breaks in 3 of 10 runs
  goes to the person again (rule 3); its result keeps the new count.
- [ ] Commit `docs(go-conventions): record the counts of pull request 2`.

### Task 6: The review and the pull request

- [ ] `make check`; `craft:review-loop`; the pull request with `Part of
  #522` and `Closes #532`.
