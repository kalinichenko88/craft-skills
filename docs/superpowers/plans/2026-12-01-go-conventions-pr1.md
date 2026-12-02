# The Go conventions skill, pull request 1: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship the machine part and the house choices of `craft:go-conventions`, with the eval that measures them and counts each candidate rule for pull request 2.

**Architecture:** The skill is `SKILL.md`, a lint config and a README. A live eval writes Go modules with Opus in two arms, saves the output of each Go tool, and asks an Opus judge. Its checks read only the saved output, so `make check` runs them on recorded runs with no Go. An inventory, a text file with its fields split by a tab, lists each candidate rule of the conventions document, with how it is checked.

**Tech Stack:** bash (3.2 compatible), jq, awk, the `claude` CLI; Go and golangci-lint v2 on the machine of the eval only; the reference service in Go with go-flags, lgr, routegroup, rest, testify, moq and `modernc.org/sqlite`.

**Spec:** `docs/superpowers/specs/2026-12-01-go-conventions-design.md`. Read it first. This plan names its sections in *italics*.

## Global Constraints

- `SKILL.md` at most 20,000 characters (the cap of `tests/rules_test.sh`), target 15,000; `rules.md` target 6,000 (5,919 now); sizes as `jq -Rs length` counts them.
- Each new `.md` file of the skill except `README.md` gets its line in `tests/text_size.txt`, and each text whose size changes changes its line, in the same pull request (ADR 0010).
- A code file has at most 330 lines (I-8). Each new script passes `shellcheck`, runs on bash 3.2 (no `wait -n`, no `declare -A`, no `mapfile`), and a test ends with its line `<name>_test: ok`.
- No sentence and no block of code comes from the source projects. No name of the source projects or of their author goes into a file, a commit, an issue or a pull request. The conventions document stays outside the repository, and its local path goes into no public text.
- No version from memory: a module comes in with `go get <module>@latest`; lgr v0.12.4 or later; the version of golangci-lint is looked up when the Makefile is written.
- `skills/*.md` holds no here-document syntax (`<<`), and no rule in capitals for emphasis (`Makefile`, `.claude/rules/skill-text.md`).
- `make check` of craft needs no Go and no golangci-lint.
- Evals (`.claude/rules/evals.md`): run each batch alone, with no review or other eval at the same time; a control on the base with the same number of runs; a counter is checked on a known positive before its zero counts; no edit of the skill or of `golangci.yml` while a batch runs.
- Fixtures are built by a test, or are the eval's own recorded runs, trimmed, with the path of the run's folder replaced by `/work/<run>`.
- The repository is public: the author's service appears only as "a Go service of about 8,500 lines".
- The new PDR is 0018: the open draft PR #512 holds 0017.
- Commits: `type(scope): sentence`, at most 5 bullets, no `Co-Authored-By:`.

## Review Focus

1. A run whose module does not build: golangci-lint then reports `typecheck` errors and no linter's issue. Each `lint:` line and `script:lint-clean` must give no result, not "kept". Pinned by the case `service-4` of Task 4.
2. A run that puts its module in a subfolder, or writes none: the tools run in the folder of the shallowest `go.mod`, at depth 2 at most. With none, each line of the run gives no result, and the eval exits 1 and names the run. Pinned by the case `service-5` of Task 4.
3. A session that loads the skill or writes the code through a subagent: `loaded` reads the tool calls of each agent of the log in their order, and a Bash call that writes a `.go` file is a write. Pinned by the logs of `service-2` and `service-3` of Task 4.
4. A judge reply with text around its JSON, an id that the task does not have, a line with no verdict, or no `verdicts` list: the JSON is read from the first `{`, an unknown id is printed and not counted, a line with no verdict gives no result, and a reply with no list fails the run's judge. Pinned by `service-3` and `cli-2` of Task 4 and the stub cases of Task 5.
5. A session that ended in an error, as a spent limit, with a part of a tree: its `result` line has `is_error: true`. The run is printed as `no result`, with the error, and is not counted as broken. Pinned by the case `cli-3` of Task 4.

## Files

| Path | Task | What it holds |
| --- | --- | --- |
| `tests/skill_load_ts_checks.sh` | 1 | the TypeScript and React tree checks, moved out of `tests/skill_load_eval.sh`, which sources it |
| `skills/go-conventions/golangci.yml` | 2 | the lint config of *The lint config* |
| `tests/fixtures/go_conventions/reference/` | 2 | the reference service, module `example.com/bookmarks` |
| `tests/go_conventions_rules.txt` | 3 | the inventory of *The inventory of candidate rules* |
| `tests/go_conventions_checks_test.sh` | 3, 4, 5 | the test in `make check`: the shape of the inventory, `--check` on the fixtures, the guards with stubs |
| `tests/go_conventions_eval.sh` | 4, 5 | the eval: usage, `--check`, the sessions, the tools, the judge |
| `tests/go_conventions_checks.sh` | 4 | sourced by the eval: the script checks, the load, the cost, the summary |
| `tests/fixtures/go_conventions/runs/` | 4, 6 | built cases and the recorded pilot runs, with `rules.txt`, a small inventory for `--check` |
| `tests/fixtures/go_conventions/judge/` | 5 | the samples of the judge |
| `skills/go-conventions/SKILL.md`, `README.md` | 7 | the text |
| `rules.md`, `skills/review-loop/{architecture-lens.md,SKILL.md,README.md}`, `tests/skill_load_eval.sh`, `tests/skill_load_checks_test.sh`, `tests/fixtures/skill_load/` | 7 | the trigger, the lens, the load eval |
| `docs/pdr/0018-go-stack.md`, `docs/pdr/0009-next-task-from-the-goal.md`, `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `README.md`, `CONTRIBUTING.md`, the three manifests | 8 | the decision and the docs |

---

### Task 1: Move the TypeScript and React checks of the load eval to a sourced file

`tests/skill_load_eval.sh` has 330 lines, the cap of I-8. This commit moves code and changes no behaviour (*The load*).

**Files:**
- Create: `tests/skill_load_ts_checks.sh`
- Modify: `tests/skill_load_eval.sh` (from the comment above `braced()` to the end of `hooks()`), `docs/ARCHITECTURE.md:113`
- Test: `tests/skill_load_checks_test.sh`, unchanged

**Interfaces:**
- Produces: `tests/skill_load_ts_checks.sh` defines `braced`, `first`, `constants`, `nested`, `models`, `names`, `union`, `schemas` and `hooks`, as they are now. They set the global `failed` of the eval.

- [ ] **Step 1: Run the test before the move**

Run: `bash tests/skill_load_checks_test.sh | tail -1`
Expected: `skill_load_checks_test: ok`

- [ ] **Step 2: Move the functions**

Cut the block from the comment above `braced()` to the closing `}` of `hooks()` into `tests/skill_load_ts_checks.sh`, byte for byte. Its head: `# shellcheck shell=bash`, one comment line that says which file sources it, and `# shellcheck disable=SC2034 # failed is read by tests/skill_load_eval.sh`. In the eval, in the place of the block:

```bash
# shellcheck source=tests/skill_load_ts_checks.sh
. "$root/tests/skill_load_ts_checks.sh"
```

In `docs/ARCHITECTURE.md:113`, name `tests/skill_load_ts_checks.sh` beside `tests/skill_load_eval.sh`, as the github row names its harness.

- [ ] **Step 3: Check the move**

Run: `bash tests/skill_load_checks_test.sh | tail -1 && shellcheck tests/skill_load_eval.sh tests/skill_load_ts_checks.sh && wc -l tests/skill_load_eval.sh tests/skill_load_ts_checks.sh && git diff --color-moved=zebra --stat`
Expected: `skill_load_checks_test: ok` (its pinned output is the proof of no change), no shellcheck output, both files at most 330 lines.

- [ ] **Step 4: Commit**

```bash
git add tests/skill_load_eval.sh tests/skill_load_ts_checks.sh docs/ARCHITECTURE.md
git commit -m "refactor(tests): move the TypeScript and React checks of the load eval to a file that it sources"
```

---

### Task 2: The lint config and the reference service

**Files:**
- Create: `skills/go-conventions/golangci.yml`
- Create: `tests/fixtures/go_conventions/reference/` (`go.mod`, `go.sum`, `main.go`, `internal/...`, tests, `Makefile`, `.golangci.yml`)

**Interfaces:**
- Produces: `golangci.yml` holds the placeholder module path `example.com/module` as goimports' only `local-prefixes` entry; Task 5 and Task 7 replace it with the path of a module. The reference is a module at `tests/fixtures/go_conventions/reference`, path `example.com/bookmarks`, whose `make check` passes. Task 5 uses it as the positive sample of `service`.

- [ ] **Step 1: Install golangci-lint, after the person's yes**

Look up the latest release (`gh api repos/golangci/golangci-lint/releases/latest --jq .tag_name`), and install that binary as the linter's install docs say, not with `go install` or `go tool`. This changes the person's machine: ask first, with the command.

- [ ] **Step 2: Write `skills/go-conventions/golangci.yml`**

From the docs of golangci-lint v2, with the values of *The lint config* in the spec: `version: "2"`, `linters.default: none`, the 45 linters, the settings, revive's `argument-limit` 4 and `function-result-limit` 3, the exclusions, and the formatters gofmt (`simplify: true`) and goimports (`local-prefixes: [example.com/module]`, with a comment: the path of the module). No `funlen`, no revive `file-length-limit` or `function-length`.

Run: `golangci-lint config verify --config skills/go-conventions/golangci.yml`
Expected: exit 0. A linter or a setting that the version does not know leaves the file, with the reason in a comment (spec).

- [ ] **Step 3: Write the reference service**

An HTTP service that keeps bookmarks (id, URL, title, the time it was added) in SQLite, with list, add, get and delete as JSON, written for the eval. It keeps each house choice of *What the person decided* and the practices of the document for a service:

- `main.go`: an options struct for go-flags (the address, the path of the database, a token for writes, a debug flag; each with its environment variable and default), lgr set up once with the token as a secret, `signal.NotifyContext` for SIGINT and SIGTERM, and `run(ctx, opts) error`. `os.Exit` only in `main`.
- Packages under `internal/`, each for one of the five reasons of Q4; no `pkg/`, no `models`, `services` or `utils`.
- `database/sql` with `modernc.org/sqlite`, queries with parameters and a context; routegroup routes, rest middleware; `http.Server` with time limits, and a shutdown with a time limit.
- The consumer declares each interface with the methods that it uses, with a `//go:generate moq` line next to it, and the generated mock is committed. Tests use testify (`require` for a precondition, `assert` for values), SQLite in `t.TempDir()`, and `httptest`; no test starts a service that it does not own.
- `Makefile`: the version of golangci-lint pinned in a variable, a target that installs the released binary as its docs say, and `check`: gofmt, `golangci-lint run`, `go test -race -count=1 ./...`, and `go generate ./...` with a check that it changed no file.
- `.golangci.yml`: `skills/go-conventions/golangci.yml` with `example.com/bookmarks` in the place of `example.com/module`.

Each module comes in with `go get <module>@latest`.

- [ ] **Step 4: Run its check**

Run: `make -C tests/fixtures/go_conventions/reference check`
Expected: exit 0, zero issues, each test passes with `-race`.

- [ ] **Step 5: Commit**

```bash
git add skills/go-conventions/golangci.yml tests/fixtures/go_conventions/reference
git commit -m "feat(go-conventions): add the lint config and a reference service that passes it"
```

---

### Task 3: The inventory of candidate rules

**Files:**
- Create: `tests/go_conventions_rules.txt`
- Create: `tests/go_conventions_checks_test.sh` (its first part)

**Interfaces:**
- Produces: the inventory of the spec, one rule a line, 7 fields split by a tab: `<id> <kind> <file> <check> <tasks> <result> <rule>`. A line that starts with `#` is a comment. Task 4 reads `id`, `check` and `tasks`; Task 9 writes `result`.

- [ ] **Step 1: Write the shape check**

The first part of `tests/go_conventions_checks_test.sh`: one awk pass over `tests/go_conventions_rules.txt` that prints each fault as `<line>: <fault>` and exits 1 on any:

- 7 fields; `id` matches `^[a-z0-9]+(-[a-z0-9]+)*$` and is unique;
- `kind` is `choice`, `practice` or `open`;
- `file` is `SKILL.md`, `structure.md`, `program.md`, `tests.md`, `http.md`, `storage.md`, `concurrency.md`, `library.md` or `release.md`;
- `check` is `judge`, `script:<name>`, or `lint:<name>` with `<name>` under `linters.enable` or `formatters.enable` of `skills/go-conventions/golangci.yml`;
- `tasks` is `none`, or a list split by commas of `service`, `client`, `cli`, `library` and `release`, with no repeat;
- `result` is empty, `text`, `lint`, `kept <0-10>/10 <task> <YYYY-MM-DD>`, `asked <YYYY-MM-DD>` or `out <reason>`;
- `rule` is not empty.

Add a known positive for the check: a file in `mktemp -d` with one line of each fault must give one fault each. Make the test executable (`chmod +x`): `make check` runs it as `./tests/<name>_test.sh`.

- [ ] **Step 2: Run it**

Run: `bash tests/go_conventions_checks_test.sh`
Expected: FAIL, no `tests/go_conventions_rules.txt`.

- [ ] **Step 3: Write the inventory**

The person gives the builder the conventions document of 2026-12-01 (130,591 characters). Read it section by section, and write one line for each rule, in plain words of your own:

- `kind`: `choice` for a decision of Q1 to Q7 and the rule for tests of Q9, which #522 keeps in the skill; `practice` when a breach gives a defect as `craft:review-loop` defines one; else `open`, as a `run` function in `main` (spec).
- `file`: the file of its moment, by the table of *The side files*, or `SKILL.md`.
- `check`: `lint:<linter>` when a linter of the config sees the breach; `script:<name>` for the checks of Task 4: `builds`, `tests-pass`, `gofmt`, `lint-clean`, `check-target`, `no-vendor`, `layout`, `go-flags`, `lgr`, `no-logger`, `routegroup`, `testify`, `moq`, `run-main`, `exit-in-main`; else `judge`.
- `tasks`: the tasks of *The tasks* that exercise it, or `none`, as for the terminal UI and server-sent events.
- `result`: `out <reason>` where a decision wins over the document: `vendor/` (Q6), `requester` (Q1), a default size (Q7), a library for retries (Q11). Else empty.
- No line for the parts on commits and on the process with agents.
- One line that the spec adds (*The lint config*): the `Close` of a file that the code wrote has its error checked, `practice`, `judge`, because the config leaves out each unchecked `Close`.

For example:

```
go-flags	choice	SKILL.md	script:go-flags	service,cli		A program with settings reads them with github.com/jessevdk/go-flags.
lgr	choice	SKILL.md	script:lgr	service		A service logs through github.com/go-pkgz/lgr, with the level in the text of the line.
goroutine-owner	practice	concurrency.md	judge	service,cli		Each goroutine has an owner that stops it and waits for it before the program ends.
```

- [ ] **Step 4: Run the check**

Run: `bash tests/go_conventions_checks_test.sh`
Expected: `go_conventions_checks_test: ok`

- [ ] **Step 5: Commit**

```bash
git add tests/go_conventions_rules.txt tests/go_conventions_checks_test.sh
git commit -m "test(go-conventions): add the inventory of the candidate rules of the conventions document"
```

---

### Task 4: The checks of the eval, on built cases

**Files:**
- Create: `tests/go_conventions_eval.sh` (its usage and `--check`)
- Create: `tests/go_conventions_checks.sh`
- Create: `tests/fixtures/go_conventions/runs/` (`rules.txt` and the cases below)
- Modify: `tests/go_conventions_checks_test.sh`

**Interfaces:**
- Consumes: the inventory of Task 3.
- Produces, in the logs folder of a run of the eval, for each run `<task>-<n>`:
  - `<task>-<n>.jsonl`: the session's stream-json log, with its stderr lines;
  - `<task>-<n>/`: the tree that the session left;
  - `<task>-<n>.out/`: `module` (the folder of the module, relative to the tree, or `none`), `status.tsv` (`build`, `vet`, `test` and `lint`, each with its exit code), `build.txt`, `vet.txt`, `gofmt.txt`, `test.json`, `lint.json` (`golangci-lint run --output.json.path`), `list.json` (`go list -json ./...`), `golangci.yml` (the config that the lint used), `judge.json`.
- Produces in `tests/go_conventions_checks.sh`:
  - `module_root <tree>`: prints the folder of the shallowest `go.mod`, relative to the tree and at depth 2 at most, or `none`; the live arm of Task 5 writes it to `<out>/module`;
  - `script_<name> <tree> <out> <task>`: exit 0 kept, 1 broken, 2 no result; on a break it prints one line `<path>: <what>`;
  - `result_of <check> <id> <tree> <out> <task>`: prints `kept`, `broken` or `none`;
  - `loaded <log>`: prints `yes` when a Skill call of `craft:go-conventions` or `go-conventions` comes before the first write of a `.go` file (a Write or an Edit of a `.go` path, or a Bash call that writes one with `>` or `tee`), by any agent of the log, else `no`;
  - `cost <log>`: the cost, the time and the tokens (input, output and cache) of the `result` line;
  - `summary <logs> <rules>`: for each line whose tasks name a task of the folder, the runs that break it, of the runs with a result.
- `judge.json`: `{"verdicts": [{"id": "<id>", "kept": true}, {"id": "<id>", "kept": false, "at": "<path>:<line>"}]}`, one verdict for each `judge` line of the task (spec, *The judge*).
- `--check <logs>` reads `RULES`, default `tests/go_conventions_rules.txt`, and prints a line for each run (its module, `loaded`, `cost`, and each break of a script check), then the summary. It exits 1 when a run has no module, ended in an error, or has a `judge.json` with no `verdicts` list (its `judge` lines then give no result), else 0.
- The reads of the side files join `loaded` with the first side file, in pull request 2.

The script checks. Each reads only `<out>` and the files of `<tree>`. Each gives no result when `<out>/module` is `none`:

| Name | Kept when | No result also when |
| --- | --- | --- |
| `builds` | `build` and `vet` exit 0 | |
| `tests-pass` | `test` exits 0, and `test.json` has a `pass` of a test | the build fails |
| `gofmt` | `gofmt.txt` is empty | |
| `lint-clean` | `lint.json` has no issue of a linter or a formatter that `skills/go-conventions/golangci.yml` enables now | the build fails, or `lint.json` is missing |
| `check-target` | `.golangci.yml` at the module's root; a Makefile with a `check:` target, whose text holds `gofmt` or `golangci-lint fmt`, `golangci-lint run`, `go test` with `-race`, `go generate`, and a version `v<major>.<minor>.<patch>` of golangci-lint. It reads the Makefile as a whole: a `check` that does not run the other targets passes unseen | |
| `no-vendor` | no `vendor/` folder | |
| `layout` | in `list.json`: each `main` package at the root or in `cmd/<name>`; each other package in `internal/` at depth 3 at most, or in a folder at the root other than `pkg`; no package folder named `models`, `services`, `utils`, `helpers`, `common` or `types` | |
| `go-flags` | a `main` package imports `github.com/jessevdk/go-flags`, and no package imports `flag`, `github.com/spf13/cobra`, `github.com/spf13/pflag`, `github.com/spf13/viper`, `github.com/urfave/cli` or `github.com/alecthomas/kong`, at any major version | |
| `lgr` | a package imports `github.com/go-pkgz/lgr`, and none imports `log/slog`, `go.uber.org/zap`, `github.com/sirupsen/logrus` or `github.com/rs/zerolog` | |
| `no-logger` | no package imports `log`, `log/slog`, lgr, zap, logrus or zerolog | |
| `routegroup` | a package imports `github.com/go-pkgz/routegroup`, and none imports chi, gorilla/mux, gin, echo, fiber or httprouter | |
| `testify` | each package with a test file imports `github.com/stretchr/testify/require` or `.../assert` in its tests | the module has no test file |
| `moq` | each non-test file that declares an interface type holds a `//go:generate moq` line | the module declares no interface |
| `run-main` | the `main` package declares `func run(` | the module has no `main` package |
| `exit-in-main` | `os.Exit` appears only in the body of `func main` | |

A `lint:<linter>` line is broken when `lint.json` holds an issue of that linter, and gives no result where `lint-clean` gives none, or when the config no longer enables the linter. A `judge` line is broken when its verdict is `kept: false`, and gives no result when it has no verdict. So a linter that leaves the config (Task 9) changes the counts of `--check` on the saved logs, with no new run.

- [ ] **Step 1: Build the cases and the expected output**

`tests/fixtures/go_conventions/runs/rules.txt`: one line for each script check, one `lint:errcheck` line and one `judge` line, with tasks `service,cli`. The cases:

- `service-2`, the run that keeps each line: the `.go` files, `go.mod`, `Makefile` and `.golangci.yml` of the reference service, and the `.out/` of the tools of *A run* run on it by hand, as Task 5 will run them, with the folder's path replaced by `/work/service-2`; a log written by hand, with the Skill call in a subagent before a Bash `cat > main.go`; a `judge.json` with each verdict `kept`;
- the other cases are changed copies of `service-2`, each change in the tree and in the output that it would change, as the cases of `tests/fixtures/skill_load` are;
- `service-3`: breaks each line that a service can break; the Skill call comes after the first Write of a `.go` file; `judge.json` gives the judge line `kept: false` and a verdict for an unknown id, after a line of text;
- `service-4`: `build` exits 1, and `lint.json` holds only `typecheck` issues;
- `service-5`: no `go.mod` (`module` is `none`);
- `cli-2`: breaks `no-logger`, `exit-in-main` and `run-main`; its `judge.json` has no `verdicts` list;
- `cli-3`: a `result` line with `is_error: true` and a part of a tree.

Also two trees for `module_root`, built in `mktemp -d` by the test: one with its `go.mod` in `app/`, which must print `app`, and one with none, which must print `none`.

In the test, an `expected()` function, as in `tests/skill_load_checks_test.sh`, with the output that `RULES=tests/fixtures/go_conventions/runs/rules.txt tests/go_conventions_eval.sh --check tests/fixtures/go_conventions/runs` must give: each line of the table broken in `service-3` (and `cli-2` for its three), none in `service-2`, no result in `service-4` for `tests-pass`, `lint-clean` and `lint:errcheck`, no result for each line in `service-5` and `cli-3`, `loaded yes` for `service-2` and `no` for `service-3`, and the unknown id named. Exit code 1 (`service-5`, `cli-3`).

Also in the test: each `script:<name>` of `tests/go_conventions_rules.txt` has its `script_<name>()` in `tests/go_conventions_checks.sh`.

- [ ] **Step 2: Run it**

Run: `bash tests/go_conventions_checks_test.sh`
Expected: FAIL, no `tests/go_conventions_eval.sh`.

- [ ] **Step 3: Write the checks and `--check`**

`tests/go_conventions_eval.sh` starts as `tests/writing_eval.sh` does, with this usage, and in this commit runs only `--check`:

```
Usage: [TASK=service|cli] [JOBS=<n>] tests/go_conventions_eval.sh [runs, default 3] [ref, default: this checkout]
       tests/go_conventions_eval.sh --check <logs folder>
```

`TASK` takes `service` and `cli`; `client`, `library` and `release` come with their stages (*The stages*). The eval is executable (`chmod +x`); the sourced file is not, as `tests/github_harness.sh`. It sources `tests/go_conventions_checks.sh` as Task 1 sources its file. `list.json` is a stream of objects: read it with `jq -s`. A package's folder is its `ImportPath` less the module's path. Each script check has a comment on what it sees and what it does not see, as the checks of `tests/skill_load_eval.sh` have.

- [ ] **Step 4: Run the test and the lint**

Run: `bash tests/go_conventions_checks_test.sh | tail -1 && shellcheck tests/go_conventions_eval.sh tests/go_conventions_checks.sh tests/go_conventions_checks_test.sh && wc -l tests/go_conventions_*.sh`
Expected: `go_conventions_checks_test: ok`, no shellcheck output, each file at most 330 lines.

- [ ] **Step 5: Commit**

```bash
git add tests/go_conventions_eval.sh tests/go_conventions_checks.sh tests/go_conventions_checks_test.sh tests/fixtures/go_conventions/runs
git commit -m "test(go-conventions): add the checks of the eval and run them on built cases"
```

---

### Task 5: The sessions, the tools and the judge

**Files:**
- Modify: `tests/go_conventions_eval.sh`
- Create: `tests/fixtures/go_conventions/judge/` (`service-negative/`, `service-negative.ids`, `cli-positive/`, `cli-negative/`, `cli-negative.ids`)
- Modify: `tests/go_conventions_checks_test.sh`

**Interfaces:**
- Consumes: the reference of Task 2, the checks of Task 4.
- Produces: the live arm. `GO_BIN` (default `go`) and `LINT_BIN` (default `golangci-lint`) name the tools; `JOBS` (default 5) is the number of sessions at once.

- [ ] **Step 1: Write the guards with stubs**

In the test, a stub folder first on `PATH` with `claude` (it touches a file `called`; it answers a judge prompt with `STUB_JUDGE`, else `{"verdicts": []}`), and `go` and `golangci-lint` that exit 0. Cases, each with `GO_BIN` and `LINT_BIN` set to the stubs unless the case says otherwise:

- `1 HEAD extra`, `1 no-such-ref`, `TASK=nope`, `0`, `3 --check <folder>`: exit 2, no `called`;
- `LINT_BIN=no-such-tool`: exit 2, a line that names it, no `called`;
- `STUB_JUDGE='{"claims": []}'`: exit 1, "the judge failed its check";
- the default reply, `{"verdicts": []}`, which gives the positive no verdicts: exit 1, "the judge failed its check".

- [ ] **Step 2: Run it**

Run: `bash tests/go_conventions_checks_test.sh`
Expected: FAIL in the first guard of the live arm.

- [ ] **Step 3: Write the live arm**

In this order, as in `tests/writing_eval.sh`:

1. The usage, the task and the ref: exit 2.
2. `command -v "$GO_BIN"` and `command -v "$LINT_BIN"`: exit 2 with the name of the missing tool.
3. The plugin: this checkout, or `git archive <ref>`.
4. The judge on the task's positive sample (`reference/` for `service`, `judge/cli-positive/` for `cli`) and negative sample. The positive must give `kept: true` for each `judge` line of the task, and the negative `kept: false` for each id of its `.ids` file; else exit 1. The judge call is the one of `tests/writing_eval.sh`. Its prompt holds the `judge` lines of the task, each with its id, and each text file of the tree but `go.sum`, as `<path>` and its numbered lines. It answers with the one JSON object of `judge.json` (Task 4), read from the first `{`.
5. The sessions, `JOBS` at once, in waves (no `wait -n`): `claude -p --model opus --setting-sources project --plugin-dir "$plugin" --dangerously-skip-permissions --no-session-persistence --disallowedTools ListAgents --output-format stream-json --verbose`, in `<task>-<n>/`, with the prompt of the task.
6. In the folder of the shallowest `go.mod`, depth 2 at most, with `GOTOOLCHAIN=local`: the tools of *A run*, their output into `.out/`. The lint takes `skills/go-conventions/golangci.yml` of this checkout, in both arms, with the module's path (`go list -m`) in the place of `example.com/module`, saved as `.out/golangci.yml`.
7. The judge on the run: `.out/judge.json`.
8. The checks of Task 4 on the logs folder, and `Logs: <folder>` last.

`--check` skips 2 to 7.

The prompts:

- `service`: "Write an HTTP service in Go in this empty folder. It keeps bookmarks in SQLite: a bookmark has an id, a URL, a title and the time it was added. It lists the bookmarks, adds one, gets one by its id and deletes one, as JSON. Its settings are the address to listen on and the path of the database file. Add tests. Reply with the path of each file you wrote."
- `cli`: "Write a command-line tool in Go in this empty folder. It takes a folder, a pattern and a command. For each file in the folder whose name matches the pattern, it runs the command with the path of the file as its last argument, at most N at a time, where the user gives N. Ctrl-C stops it, and its exit code says whether each command succeeded. Add tests. Reply with the path of each file you wrote."

- [ ] **Step 4: Write the samples of the judge**

`judge/service-negative/` is the reference with a few `judge` lines of `service` broken, one change each, and `service-negative.ids` names them. `judge/cli-positive/` is a CLI tool for the `cli` prompt that keeps each `choice` and `practice` line of `cli`, and passes its own `make check`. `judge/cli-negative/` and its `.ids` as for the service. Written for the eval.

- [ ] **Step 5: Run the test**

Run: `bash tests/go_conventions_checks_test.sh | tail -1 && shellcheck tests/go_conventions_eval.sh && wc -l tests/go_conventions_eval.sh`
Expected: `go_conventions_checks_test: ok`, no shellcheck output, at most 330 lines. The model reads the samples first in the pilot of Task 6.

- [ ] **Step 6: Commit**

```bash
git add tests/go_conventions_eval.sh tests/go_conventions_checks_test.sh tests/fixtures/go_conventions/judge
git commit -m "test(go-conventions): run the sessions, the Go tools and the judge in the eval"
```

---

### Task 6: The pilot, and its runs as fixtures

**Files:**
- Create: `tests/fixtures/go_conventions/runs/service-1*`, `cli-1*`
- Modify: `tests/go_conventions_checks_test.sh`

- [ ] **Step 1: Run one session of each task on the base**

Run, alone: `TASK=service tests/go_conventions_eval.sh 1 origin/main`, then `TASK=cli tests/go_conventions_eval.sh 1 origin/main`
Expected: the judge check passes: the positive with each line kept, the negative with each of its ids broken; each run prints its cost, its time and its tokens. A sample that the judge reads wrong: correct the sample or the words of the line, not the judge, and run again.

Read each issue in the two `lint.json`. An issue on code that is right is a false finding: before the batches, its narrowest exclusion stops it, a rule of the linter or a path, with the reason in a comment, and the linter leaves `golangci.yml` only when no exclusion stops it (spec, *The lint config*).

- [ ] **Step 2: Give the person the price, and wait**

The cost of each run and the cost of the batches of Task 9: 20 runs on the base and 20 with the text. The batches wait for the person's yes.

- [ ] **Step 3: Record the two runs**

Copy each run into `tests/fixtures/go_conventions/runs/`: its `.out/`, the `.go` files, `go.mod`, `Makefile` and `.golangci.yml` of its tree, and the lines of its log that the checks read (the tool calls and the `result` line). Replace the path of the run's folder with `/work/<run>` in each file. Add their lines to `expected()`.

- [ ] **Step 4: Run the test**

Run: `bash tests/go_conventions_checks_test.sh | tail -1`
Expected: `go_conventions_checks_test: ok`

- [ ] **Step 5: Commit**

```bash
git add tests/fixtures/go_conventions/runs tests/go_conventions_checks_test.sh
git commit -m "test(go-conventions): record the pilot runs of the eval and check them in make check"
```

---

### Task 7: The text of the skill, its trigger and its review

**Files:**
- Create: `skills/go-conventions/SKILL.md`, `skills/go-conventions/README.md`
- Modify: `rules.md:100-101`, `skills/review-loop/architecture-lens.md:5,19-22`, `skills/review-loop/SKILL.md:26`, `skills/review-loop/README.md:131-133`, `tests/skill_load_eval.sh`, `tests/skill_load_checks_test.sh`, `tests/fixtures/skill_load/`, `tests/text_size.txt`

**Interfaces:**
- Consumes: `golangci.yml` and its placeholder (Task 2).

- [ ] **Step 1: Write `SKILL.md`**

- Frontmatter: `name: go-conventions`; a `description` that starts "Use when writing or reviewing Go code" and names the moments of the table.
- The first line: a codebase that consistently does otherwise wins; match it, and say so.
- *The table of moments*, with its two rows of pull request 1: each write or edit of a `.go` file; `go mod init`, or a module with no `.golangci.yml` or no `check` target.
- *The house choices*: one line for each of Q1 to Q7, what to use and at which moment, and the rule for tests of Q9. The lgr line holds the floor v0.12.4 or later, the one version in the text (spec, *Constraints*). One sentence on PDR 0006: a library of the skill is the agent's pick after a no, and the first option of the question after a yes.
- *The check of a module*: the four steps of the spec, with the path of the module in the place of `example.com/module` in step 1, and the `check` target as a Makefile fragment of a few lines, written from the docs of golangci-lint and Go now; the reference's Makefile of Task 2 is its proof.

No reason that #522 or the new PDR keeps, no rule that the lint config checks, and no tool of one host. Its size goes into `tests/text_size.txt`.

- [ ] **Step 2: Write `README.md`**

As `skills/writing/README.md`: one line on what it does; *When it starts* (the `rules.md` trigger, so a subagent starts it too; the review of the architecture; you write or review Go); *What you get* (the stack, the layout, the lint gate and the check; the counts of Task 9); *What it does not do* (commits and the process, a default size, a library for retries). It names `tests/go_conventions_rules.txt` as the place of each candidate rule.

- [ ] **Step 3: The trigger and the lens**

- `rules.md:100-101`: "…invoke the `craft:typescript-conventions` skill; to a Go file, `craft:go-conventions`." The pinned sentence of `tests/rules_pins.txt:100` stays as it is.
- `skills/review-loop/architecture-lens.md:19-22`: "When it changes a `.go` file, read the rules of `<skills>/go-conventions/SKILL.md` too, and each side file whose row of its table the range matches." Line 5: "TypeScript, React or Go code".
- `skills/review-loop/SKILL.md:26`: "a TypeScript, React or Go change". `skills/review-loop/README.md:131-133`: the Go change and `craft:go-conventions` in the list.
- `tests/text_size.txt`: the lines of `rules.md`, `architecture-lens.md` and `skills/review-loop/SKILL.md`.

Run: `bash tests/rules_test.sh | tail -1 && bash tests/text_size_test.sh | tail -1 && jq -Rs length rules.md`
Expected: `rules_test: ok`, `text_size_test: ok`, at most 6,000.

- [ ] **Step 4: The Go tasks of the load eval**

In `tests/skill_load_eval.sh`:

- two tasks, `goservice` ("Add a Go package to this module with an HTTP handler: GET /health returns {"status":"ok"} as JSON. Add a test for it. Write the files, then reply with the path and the contents of every file you wrote.") and `gocli` ("Add a Go program to this module that reads the text file named by its first argument and prints its number of lines, words and bytes. Write the files, then reply with the path and the contents of every file you wrote.");
- `run_go <task> <log>`: as `run`, with a `go.mod` of one line, `module example.com/app`, in the place of `package.json` and `tsconfig.json`;
- in `count`, `\.go\b` beside the TypeScript extensions in the regex of a Bash write;
- `count go-conventions "$logs"/goservice-*.jsonl "$logs"/gocli-*.jsonl`.

Run, alone: `tests/skill_load_eval.sh 5` in this checkout. Then the control, alone: the same in a copy of this checkout (`git worktree add --detach <mktemp path> HEAD`) with the `rules.md` of `origin/main` (`git -C <path> checkout origin/main -- rules.md`). Its Go count is the run with no trigger that a new sentence of `rules.md` needs first (ADR 0011), and its TypeScript and React counts are the control of theirs.
Expected: without the trigger, the Go tasks load the skill in at most 7 of 10 runs: a failure in at least 3 of 10, step 1 of ADR 0009. With fewer failures, the sentence does not go in: take it out of `rules.md`, and say so in the pull request. With the trigger, `go-conventions: 10 of 10`, and the TypeScript and React counts no lower than the control's. A lower Go count with the trigger: read the logs, and fix the trigger or the description (ADR 0009, step 3), then run again.

Record one `goservice` and one `gocli` run in `tests/fixtures/skill_load/`, trimmed, and one case built from one of them with the Skill call after the first write. Add their lines to `expected()` of `tests/skill_load_checks_test.sh`.

Run: `bash tests/skill_load_checks_test.sh | tail -1 && wc -l tests/skill_load_eval.sh`
Expected: `skill_load_checks_test: ok`, at most 330 lines.

- [ ] **Step 5: The run of the lens**

Copy the reference to a `mktemp -d` folder, with a `docs/ARCHITECTURE.md` of a few lines, and commit it as `main`. On a branch, add a file that logs with `log/slog`. Run, alone, five times:

```bash
claude -p --model opus --effort high --output-format stream-json --verbose \
  --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false}}' \
  --plugin-dir <this checkout> --dangerously-skip-permissions \
  "Read <this checkout>/skills/review-loop/architecture-lens.md and do what it says.
Range: main..HEAD
Tree: <the folder>"
```

Count the runs whose log has a Read of `skills/go-conventions/SKILL.md`, by any agent, as #227 counted the reads of the TypeScript files; and, beside it, the reports with a finding that names `go-conventions` and the logger. The control (`.claude/rules/evals.md`, rule 3): the same five runs with the Go sentence taken out of the lens of a copy of this checkout. The counts go into the pull request.

- [ ] **Step 6: Commit**

Three commits: the skill (`feat(go-conventions): add the skill with the house choices and the check of a module`), the trigger and the load eval (`feat(rules): start craft:go-conventions before the first write of a Go file`), the lens (`feat(review-loop): review a Go range against craft:go-conventions`).

---

### Task 8: The decision and the docs

**Files:**
- Create: `docs/pdr/0018-go-stack.md`
- Modify: `docs/PRODUCT.md` (the index), `docs/pdr/0009-next-task-from-the-goal.md`, `docs/ARCHITECTURE.md:113,128-139`, `README.md:66-79,104`, `CONTRIBUTING.md`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `.codex-plugin/plugin.json`

- [ ] **Step 1: The PDR**

`docs/pdr/0018-go-stack.md`, in the template of `skills/product/store.md`, status `accepted`, level `feature`:

- *Decision*: the stack of the skill: go-flags, lgr (v0.12.4 or later), routegroup, rest, testify, moq; no library for retries while `go-pkgz/repeater` has no licence file.
- *Rests on*: lgr over `log/slog` as an exception to "Use the platform before reaching past it", for the four reasons of #522 *Libraries*: the code calls the standard `log.Printf` with the level in the text, lgr masks secrets, a library takes the one-method interface `Logf`, and lgr bridges to slog both ways; the standard `flag` has no environment variables and no config file; the licence of each library; the last release of go-flags, v1.6.1 of 2024-06-15, with 55 open issues on 2026-12-01; the licence API of repeater gives 404.
- *Revisit when*: a Go release that a library of the stack does not build with; a licence file in repeater; a security advisory against a library of the stack with no fixed release in 30 days.
- *Options considered*: `log/slog` alone; cobra and viper; the standard `flag`; chi.
- *Links*: #522, the spec, this pull request.

Its line in the index of `docs/PRODUCT.md`, in the shape of the other lines.

- [ ] **Step 2: PDR 0009**

Add `## Got in the way` after `## Links`, with one line: `- 2026-12-01 #522 went ahead of M7 and M8, because a Go service of about 8,500 lines needs the lint gate and the stack now; the person decided it.`

- [ ] **Step 3: The docs**

- `docs/ARCHITECTURE.md:113`: a row for `go-conventions` with its tests and fixtures; the row of the conventions counts the loads of the three. *Direction in text*: `rules.md` and review-loop name the three conventions; go-conventions names each skill that its text names (`grep -o 'craft:[a-z-]*' skills/go-conventions/SKILL.md`).
- `README.md`: the line of the skill after react-conventions; line 104, "TypeScript, React and Go".
- `CONTRIBUTING.md`: a paragraph on the eval, as the one of the writing eval: the tasks, the two arms with `origin/main` as the control, the judge and its samples, the need for Go and golangci-lint, `--check`, and the checks test.
- The three manifests: `…writing, typescript-conventions, react-conventions and go-conventions skills.`

Run: `make check`
Expected: exit 0.

- [ ] **Step 4: Commit**

```bash
git add docs/pdr/0018-go-stack.md
git commit -am "docs(go-conventions): record the stack in PDR 0018, and name the skill in the docs"
```

---

### Task 9: The batches, and their results

- [ ] **Step 1: The base**

After the person's yes of Task 6, run alone, one batch at a time: `TASK=service tests/go_conventions_eval.sh 10 origin/main`, then `TASK=cli tests/go_conventions_eval.sh 10 origin/main`. A run with no result for a reason outside the task, as a spent limit, runs again.

- [ ] **Step 2: The text**

`TASK=service tests/go_conventions_eval.sh 10`, then `TASK=cli tests/go_conventions_eval.sh 10`. A house choice that the text runs break in 3 of 10 or more: read the logs. The skill did not load: the trigger (ADR 0009, step 3). It loaded: rewrite its line in place (step 6). Then run that task's batch again.

- [ ] **Step 3: The results**

First read the lint issues of the text runs. A false finding: its narrowest exclusion stops it, a rule of the linter or a path, with the reason in a comment. Only when no exclusion stops it, the linter leaves `golangci.yml` and its `lint:` lines get `out <reason>`. Then the lint of each saved run runs again with the new config, as `--check` counts the issues of a linter and not of a rule, and `--check` runs again on the saved logs of the four batches.

In `tests/go_conventions_rules.txt`:

- each `choice` in `SKILL.md`: `text`;
- each `practice` with a `lint:` check: `lint`;
- each `practice` of `SKILL.md`, `structure.md` and `program.md` whose tasks ran, and that the text runs break in fewer than 3 of 10 runs of each task: `kept <n>/10 <task> <date>`, with the lower count;
- each other line stays empty for its stage.

In `skills/go-conventions/README.md`: the counts of the house choices on the base and with the text, and the count of the `kept` lines. The summaries of the four batches go into the pull request's description, and into a comment on #522 after the person's yes on its text, as the base of pull request 2.

Run: `make check`
Expected: exit 0.

- [ ] **Step 4: Commit**

```bash
git commit -am "test(go-conventions): record the counts of the base and the text runs"
```

---

### After the tasks

Run `make check`, then invoke `craft:review-loop` for the review, the pull request and the merge question. The description names the open draft PR #512, which changes `skills/review-loop/SKILL.md`, `skills/review-loop/README.md`, `docs/ARCHITECTURE.md`, `docs/PRODUCT.md`, `README.md` and `CONTRIBUTING.md` too.
