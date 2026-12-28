# Architecture

This file holds what the code cannot tell: the modules, the layers, the
patterns of the scripts and the tests, and the invariants that
`skills/architecture/scripts/invariants.sh` checks in `make check`. The
principles are in `craft:architecture`. The ADRs go in `docs/adr/`.

## Bird's-eye view

The repository is one plugin, `craft`, for three supported hosts: Claude
Code, Codex and ZCode (PDR 0020). Its
product is text that a model reads: `rules.md`, the base prompt, and one
`SKILL.md` per skill. The bash scripts next to a skill do the steps that
have one correct result: read the tracker, write the plan, measure the code,
run the checks. The model does the rest.

The three hosts read the same skills and `rules.md`. Claude Code and Codex
each have their own `plugin.json`, and ZCode reads the one of Claude Code.
`hooks/rules.sh` injects `rules.md` at the
start of each session and each subagent, in two parts split at its marker
line (ADR 0004). An `Explore` subagent of Claude Code gets none (PDR 0012).
ZCode has no hook at the start of a subagent: there `hooks/subagent-rules.sh`
puts a line first in the prompt of each subagent but `Explore` that sends it
to read `rules.md` (ADR 0012). In Claude Code,
`hooks/session-title.sh` names the session after an issue when the prompt
is the issue alone, and shows the person the issue's number and title
(PDR 0014). A skill loads when its
`description` matches the moment. The plugin installs as a copy of the whole
repository.

`scenarios/` says what the flows do as seen from outside, with no word of an
agent host (ADR 0008). No skill reads it: it is the text that craft and any
other implementation of the flows are checked against. It installs with the
copy too.

To the checks, the files that `skills/debt/scripts/data.ere` matches are
data, as Markdown, JSON, YAML, `LICENSE` and everything under `fixtures/`.
The code they see is the other text files: the bash and awk under `skills/`,
`hooks/`, `tests/` and `.claude/skills/`, the jq of
`.claude/skills/sessions/`, the `Makefile`, and small files
as `.gitattributes` and `data.ere`. The text of a skill is the product, but no
`Check:` line sees it: an invariant on it is review only.
`tests/rules_test.sh` checks the size of each `SKILL.md` (ADR 0006) and a
few of its sentences, which `tests/rules_pins.txt` lists with their
reasons, and `tests/text_size_test.sh` fails on a text whose
size is not its recorded size (ADR 0009, ADR 0010).

## Codemap

- `rules.md` — the base prompt. `hooks/rules.sh` and `hooks/hooks.json`
  inject it; in ZCode, `hooks/subagent-rules.sh` sends each subagent but
  `Explore` to read it. `hooks/session-title.sh` names a Claude Code session after an
  issue, and shows the person its number and title.
- `skills/<name>/` — one skill: `SKILL.md`, `README.md`, its other `.md`
  files, `scripts/`, and the config that the skill copies into a project,
  as `golangci.yml` of go-conventions.
- `scenarios/` — what the flows do, as seen from outside, with no word of an
  agent host (ADR 0008): `scenarios/<skill>/<flow>.md`, the shape in its
  `README.md`, the terms in `TERMS.md`, and in `check.md` the prompt that
  reads the scenarios against each other. craft is one implementation of
  them. The pictures of `docs/<skill>/` and the scenario sections of a
  skill's `README.md` show the same flows to a reader; where they differ,
  the file in `scenarios/` holds.
- `tests/<name>_test.sh` — the tests that `make check` runs.
  `tests/<name>_eval.sh` — the evals. They call the model, except in the
  runs that I-7 describes. `tests/fake_gh.sh` — the fake `gh` over a JSON
  tracker that the evals of rules, github, review-loop, product and
  scenarios put first on `PATH`, so a change to it changes the five; what differs from one eval
  to another, as the labels and the visibility, is in that JSON.
  `tests/glm.sh` and `tests/zcode.sh` — the runners of an eval on a GLM
  model (#574): the first runs a whole eval through `claude -p` on the
  address of Z.ai, and the second runs one turn in the ZCode CLI and prints
  it as the stream-json of `claude -p`, so the checks of an eval read it.
  `tests/rules_decision_eval.sh` and `tests/product_takein_eval.sh` run each
  turn with it under `HOST=zcode`.
  `tests/go_conventions_checks.sh`, `tests/go_conventions_log.sh`,
  `tests/go_conventions_judge.sh`, `tests/skill_load_ts_checks.sh` and
  `tests/scenarios_take_in.sh` — the parts of an eval in files of their own:
  its checks, the reads of its log, its judge, or what its cases share.
  `tests/go_conventions_eval.sh` sources the first three,
  `tests/skill_load_eval.sh` sources the fourth, and
  `tests/scenarios_eval.sh` runs the last with `bash`. The last sources each
  case, `tests/scenarios_take_in/<case>.sh`. The tests of an eval reach the
  same files, directly, through the eval or through a harness, so a change
  to one of them changes the eval and its tests.
  `tests/<module>_harness.sh`, as `tests/architecture_harness.sh`,
  `tests/roadmap_harness.sh`, `tests/github_harness.sh` and
  `tests/go_conventions_harness.sh` — the setup and the helpers that tests
  of that module source, so a change to it changes each of them; the
  module's row in *Modules* names them.
  `tests/fixtures/<area>/` — recorded payloads and trees, for the tests
  that read them: `tests/<area>_<kind>_test.sh`, where `<kind>` is the
  last word before `_test.sh`, for example `scripts`, `checks` or
  `fences`, and `tests/<area>_eval.sh` or `tests/<area>_<kind>_eval.sh`. So
  `tests/review_loop_scripts_test.sh` reads `tests/fixtures/review_loop/`,
  and `tests/github_scout_eval.sh` reads `tests/fixtures/github/`.
  A folder takes the underscores of the test's name, never the hyphen of
  a skill's name. An area whose tests read no recorded data has no folder.
- `docs/<skill>/` — the pictures that a README links, and the brief they
  are drawn from. `docs/superpowers/` — the specs and plans of past work.
  `docs/craft/specs/` — the designs that `skills/product/design.md` asks for.
  `docs/research/` — the studies that ADRs and issues cite.
- `docs/migrating-from-kalinichenko.md` — the steps for those who installed
  the plugin under its old name.
- `docs/PRODUCT.md` — the product's direction and constraints, and the
  index of its decisions in `docs/pdr/`.
- `CONTRIBUTING.md` — how to work on the plugin: the checks, the tests and
  the release.
- `.claude/skills/` — `release`, `infographic` and `sessions`: skills of this
  repository, not of the plugin.
- `.claude/CLAUDE.md`, `AGENTS.md` — the instructions for an agent that
  works in this repository. `.claude/rules/` — the rules for an edit of the
  text of a skill or of a scenario, and for an edit or a run of an eval:
  Claude Code loads one when the agent reads a file that its `paths` match,
  and `AGENTS.md` sends Codex and ZCode to them. No host loads them from the installed plugin: its users
  get `rules.md`.
- `.claude-plugin/`, `.codex-plugin/` — the manifests. `Makefile` — `check:
  lint invariants test`. `.github/workflows/check.yml` — CI.

## Modules

Each skill is a module, by the area of work it serves. `scenarios/` is a
module too: the text that the flows are checked against.

| Module | Folder | Its test, fixtures and pictures |
| --- | --- | --- |
| rules | `rules.md`, `hooks/` | `tests/rules_test.sh` with the sentences that it pins in `tests/rules_pins.txt`, `tests/text_size_test.sh` with the recorded size of each text of the plugin in `tests/text_size.txt`, `tests/hooks_scripts_test.sh`, `tests/rules_decision_eval.sh`, `tests/rules_decision_checks_test.sh`, `tests/rules_fork_eval.sh` and `tests/rules_fork_checks_test.sh`, whether `craft:architecture` loads before brainstorming chooses a technology or the place of new code (#616), `tests/fixtures/hooks/`, `tests/fixtures/rules_decision/` |
| github | `skills/github/` | `tests/github_harness.sh` and the four tests that source it: `tests/github_scripts_test.sh`, `tests/github_collect_test.sh`, `tests/github_worktree_test.sh`, `tests/github_citations_test.sh`; `tests/github_scout_eval.sh`, `tests/github_filing_eval.sh`, `tests/github_filing_checks_test.sh`, `tests/fixtures/github/`, `tests/fixtures/github_filing/`, `docs/github/` |
| roadmap | `skills/roadmap/` | `tests/roadmap_harness.sh` and the three tests that source it: `tests/roadmap_scripts_test.sh`, `tests/roadmap_next_test.sh`, `tests/roadmap_plan_test.sh`; `tests/roadmap_lanes_eval.sh`, `tests/roadmap_lanes_checks_test.sh`, `tests/fixtures/roadmap/`, `docs/roadmap/` |
| review-loop | `skills/review-loop/` | `tests/review_loop_scripts_test.sh`, `tests/review_loop_eval.sh`, `tests/review_loop_text_eval.sh`, `tests/review_loop_text_checks_test.sh`, `tests/review_loop_lens_eval.sh`, `tests/review_loop_lens_checks_test.sh`, `tests/review_loop_report_test.sh`, `tests/review_loop_reader_eval.sh`, `tests/review_loop_reader_checks_test.sh`, `tests/superpowers_eval.sh`, which runs the spec check with the superpowers plugin of the machine (#471), `tests/superpowers_checks_test.sh`, the test of its count, `tests/review_loop_pr_eval.sh` and `tests/review_loop_pr_checks_test.sh`, the edit of an open pull request (#459), `tests/review_loop_count_eval.sh` and `tests/review_loop_count_checks_test.sh`, a finding of a check that the change lost and the count of zero (#548), `tests/fixtures/review_loop/`, `tests/fixtures/review_loop_reader/`, `tests/fixtures/review_loop_count/` |
| debt | `skills/debt/` | `tests/debt_scripts_test.sh`, `tests/debt_lens_eval.sh`, `tests/debt_suite_eval.sh`, `tests/fixtures/debt/` |
| architecture | `skills/architecture/` | `tests/architecture_harness.sh` and the three tests that source it: `tests/architecture_scripts_test.sh`, `tests/architecture_since_test.sh`, `tests/architecture_fences_test.sh`; `tests/architecture_eval.sh`, `tests/architecture_checks_test.sh`, `tests/fixtures/architecture/` |
| product | `skills/product/` | `tests/product_eval.sh`, `tests/product_checks_test.sh`, `tests/product_move_eval.sh` and `tests/product_move_checks_test.sh`, the load of `craft:product` at a first architecture file that moves decisions into PDRs (#379), `tests/product_constraint_eval.sh` and `tests/product_constraint_checks_test.sh`, a constraint from outside the code that the report keeps (#501), `tests/product_takein_eval.sh` and `tests/product_takein_checks_test.sh`, the load of `craft:product` at the take-in of a bug fix that changes business logic, in `claude -p` or in ZCode (#550), `tests/design_eval.sh` and `tests/design_checks_test.sh`, the questions, the design and its readers before the code of a feature, with craft alone and with superpowers (#472), `tests/fixtures/product/` |
| bug-fix | `skills/bug-fix/` | `tests/bug_fix_eval.sh` and `tests/bug_fix_checks_test.sh`, whether the real payloads are counted before a report is believed and whether the test of the fix fails first (#639); the eval takes its hook and the read of its log from `tests/flows_edits.sh` and `tests/flows_checks.sh`; `tests/rules_ci_eval.sh` and `tests/rules_ci_checks_test.sh`, whether a fix of the project's own check gets a test of that check (#549); `tests/fixtures/bug_fix/`, `tests/fixtures/rules_ci/` |
| docker, typescript-conventions, react-conventions | `skills/<name>/` | text only; `tests/skill_load_eval.sh`, `tests/skill_load_ts_checks.sh`, `tests/skill_load_checks_test.sh` and `tests/fixtures/skill_load/` count the loads of the three conventions |
| go-conventions | `skills/go-conventions/` | `tests/go_conventions_harness.sh` and the three tests that source it: `tests/go_conventions_checks_test.sh`, `tests/go_conventions_cases_test.sh`, `tests/go_conventions_judge_test.sh`, the batches of the judge (#529); `tests/go_conventions_version_test.sh`, the test of `scripts/go-version.sh`; `tests/go_conventions_eval.sh`, `tests/go_conventions_checks.sh`, `tests/go_conventions_log.sh`, `tests/go_conventions_judge.sh`, `tests/go_conventions_rules.txt`, `tests/fixtures/go_conventions/`, with `shape-rules.txt`, the known positive of the shape check, and `shape-faults.txt`, the fault that the check must give for each bad line |
| writing | `skills/writing/` | text only; `tests/writing_eval.sh` and `tests/fixtures/writing/` count the claims of a post or a PR description that no line of its input holds; `tests/writing_checks_test.sh` runs the eval's guards with a stub claude |
| readme | `skills/readme/` | text only |
| scenarios | `scenarios/` | `tests/scenarios_eval.sh`, which runs craft on each take-in scenario with the fake `gh` of `tests/fake_gh.sh`, `tests/flows_eval.sh`, which runs craft alone on the flows of `scenarios/product/build.md`, with its checks in `tests/flows_checks.sh`, its hook `tests/flows_edits.sh`, which records what had changed when each call started, their test `tests/flows_checks_test.sh` and its app in `tests/fixtures/flows/`, and `tests/scenarios_take_in.sh`, what the take-in cases share: the base of each Given, the snapshot of the git state and the helpers of the checks; `tests/scenarios_take_in/<case>.sh`, one file for each case, with its line, its Given, its checks, the verdicts of its recorded run that are not PASS and the changed copies of that run, so a new case is a new file and its recorded run; `tests/scenarios_checks_test.sh`, which runs those copies and also reads the headings of `scenarios/github/take-in.md`, `tests/scenarios_given_test.sh`, which sets up the Given of each case with the fake `gh`, and `tests/scenarios_runner_test.sh`, which runs the eval with no model; `tests/scenarios_text_eval.sh`, which reads the text of a skill against the scenario file of its flow on Haiku, with a row for each file in `scenarios/*/*.md`, and `tests/scenarios_text_checks_test.sh`; `tests/fixtures/scenarios/`, with the recorded runs and the tree of the CSV parser that four Givens copy, `tests/fixtures/scenarios_text/`; the `scenarios` target of the `Makefile`, which checks the shape and the host words of each scenario file, and which `tests/makefile_test.sh` tests |
| sessions | `.claude/skills/sessions/` | `tests/sessions_scripts_test.sh`, `tests/fixtures/sessions/` |
| release | `.claude/skills/release/` | `tests/release_growth_test.sh`, the test of `scripts/growth.sh` |
| infographic | `.claude/skills/infographic/` | none |
| plugin | `.claude-plugin/`, `.codex-plugin/`, `Makefile`, `.github/` | `tests/makefile_test.sh`; `tests/eval_sessions_test.sh`, which checks that each `claude -p` session of an eval gets no MCP server and no Codex login of the account; `tests/glm_test.sh`, which runs `tests/glm.sh` with a stub claude and `tests/zcode.sh` with a stub ZCode CLI |

**Public API.** A skill's API is its `SKILL.md`, whose `description` is the
trigger, the header of each script in `scripts/`, and each file or section
that another module names. One skill uses another by its name,
`craft:<name>`, by a path to one of its files, as
`<skills>/github/tracker.md`, or by a script's header. So before a rename of
a file or a section, grep the whole repository for the words of its name,
and for a section also for its anchor, as `#the-ponytail-step`.

**Direction in text.** `rules.md` names architecture, bug-fix, github, product,
roadmap, review-loop, typescript-conventions and react-conventions. architecture
names debt, github, product, roadmap and react-conventions. debt names
architecture, github, roadmap and review-loop. review-loop names
architecture, bug-fix, debt, github, product, typescript-conventions,
react-conventions, go-conventions and readme. github names bug-fix. product names architecture,
github, review-loop and roadmap. roadmap names github. readme names github,
product and writing. react-conventions names
typescript-conventions. go-conventions names architecture, docker, github,
readme and review-loop. architecture and debt name each other, and so do architecture
and product, github and review-loop, debt and review-loop, product and
review-loop, and review-loop and each of the three conventions skills.
github, review-loop, typescript-conventions and react-conventions name the
global prompt back, and writing and go-conventions name it. No cycle closes
in code.

**Where a module's files are.** A module's test and fixtures are outside its
folder, in `tests/`: the Makefile finds a test by `tests/<name>_test.sh`. So
a change to a script changes two folders.

## Layers

In a skill with scripts:

- the edge is `SKILL.md` and the `.md` files beside it, which the model
  reads to decide which script to run, and the argument check at the top of
  each script;
- the logic is the awk programs, the jq program of `/sessions`, and the
  shell after the argument check;
- the data is the `gh`, `git`, `codex` and `npx` calls.

Where the split does not fit:

- Most rules of the product are prose in `SKILL.md` and the `.md` files
  beside it, and the model runs them. No `Check:` line sees the prose;
  `tests/rules_test.sh` checks a few of its sentences, and the size of each
  `SKILL.md`. A form that a set of
  files may not hold, as a skill name with the old prefix or a heredoc in
  the text of a skill or of `rules.md`, is a `grep` in the `lint` target
  of the `Makefile`, as the check of the `CHANGELOG.md` lines is. The
  checks of a scenario file, its shape and its host words, are in the
  `scenarios` target, which `lint` runs first: a test runs that target
  alone on a copy.
- Inside a script, the roles are parts of the file, not folders. A script
  can take part of a role from a sibling in its folder, as `roadmap.sh`,
  `next.sh` and `plan.sh` take some reads from `read.sh` and the graph
  logic from the `.awk` files.

## Patterns

Patterns 1, 2, 3 and 5 hold for each `.sh` script in `skills/*/scripts/`
and `.claude/skills/*/scripts/`. Pattern 8 holds for these scripts and for
those in `hooks/`.
Pattern 4 holds for the `.md` files of each skill and for `hooks/hooks.json`.

1. The header is the contract: what the script does, its
   `#   name.sh <args>` lines, `DRY_RUN` when it writes to GitHub, and a
   `Needs` line. The `Needs` line names bash and each other program that
   the script calls, except the base tools of macOS and Linux, as `sed`,
   `sort`, `tr` and `mktemp`. awk is a base tool too, but the line names
   it: the awk programs are code, and I-4 checks them. `usage` prints the
   `#   name.sh` lines of the header with one line, the same in each script
   (ADR 0001):
   `sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2`. It reads the
   script through `$0`, so it runs before the script changes its directory.
2. `set -euo pipefail`. A script that sets an EXIT trap empties `finished`
   before it and sets `finished=1` at each good end; the trap turns an exit
   of 0 without it into 1, because bash 3.2 runs the trap with `$?` at 0
   when `set -u` stops the script. `clean` in
   `skills/github/scripts/collect.sh` is the shape.
3. A script is one file: `run`, `clean` and `usage` are copied, not sourced.
   It finds its siblings by `$(dirname "$0")`.
4. The `.md` files of a skill run a script with `bash`, as
   `bash <dir>/scripts/<name>.sh`, and each command of `hooks/hooks.json`
   runs its script the same way: a script can lack the executable bit, as
   each file of a plugin that ZCode 3.19.0 installs does.
   `tests/hooks_scripts_test.sh` runs each hook command on such a copy.
   `<dir>` is the skill's base directory, and `<skills>` is the directory
   above it.
5. A regex goes to awk through `ENVIRON`, not `-v`: `-v` reads a backslash
   as an escape.
6. A test prints `<name>_test: ok` as its last line. `make test` passes a
   test only when it exits 0 and that line is last: under bash 3.2, a
   script that `set -u` stops exits 0 when it has an EXIT trap.
   `tests/makefile_test.sh` checks the harness.
7. ShellCheck reads the paths that the `lint` target of the Makefile lists:
   a new `scripts/` folder joins that line.
8. A script stays fast on a large repository and a large tracker. A loop
   over files, checks, names or issues does not call `git` or `gh` once for
   each item when one call gives the data of all the items, or of a batch
   of them: one `git grep` over the tree, or one GraphQL query with an
   alias for each item, as `collect.sh` reads bodies 20 at a time. The
   calls to GitHub go one after another, not in parallel: GitHub asks for
   this, to keep under its secondary rate limits. A write to GitHub, and a
   read that no single call of GitHub gives, take one call for each item.
   A change that adds a call to `git` or `gh` inside such a loop says in
   its pull request why no single call gives the data, and gives the time
   of the script before and after, on a repository or a tracker large
   enough to show the cost (ADR 0015).

## Invariants

A `grep` check finds the usual forms of a breach, not every form: the review
reads for the rest.

- **I-1.** A script in `hooks/` MUST call no text tool, as `jq`, `awk` or
  `sed`: `hooks/rules.sh` escapes `rules.md` in bash, and `gh`'s own `--jq`
  writes the JSON of `hooks/session-title.sh` (ADR 0012).
  Check: grep `(^|[[:space:]|(;/])(jq|[gmn]?awk|g?sed|[ef]?grep|tr|cut|head|tail|iconv|perl|python3?|node|ruby)([[:space:]<>|);]|$)` in `hooks`.
- **I-2.** A script in `skills/` or `hooks/` MUST NOT call `jq`: a filter is
  `gh`'s own `--jq`, and the hook escapes by hand.
  Check: grep `(^|[[:space:]|(;/])jq([[:space:]<>|);]|$)` in `skills` `hooks`.
- **I-3.** Bash code MUST run on bash 3.2: no associative array, nameref or
  case attribute; no `mapfile`, `readarray`, `coproc`, `;&`, `;;&`, `|&`,
  `&>>` or `-v` test; no negative index; no case change as `${x,,}` or
  `${x@U}`.
  Check: grep `(^|[[:space:];(])(declare|local|typeset)([[:space:]]+-[a-zA-Z]+)*[[:space:]]+-[a-zA-Z]*[Anlu]|mapfile|readarray|coproc|;;?&([[:space:]]|$)|\|&|(\[\[?|test|&&|\|\|)[[:space:]]+(![[:space:]]+)?-v[[:space:]]|\$\{[A-Za-z_0-9]+(\[[^]]*\])?([,^]|@[A-Za-z])|\$\{[A-Za-z_0-9]+\[-[0-9]|&>>` in `skills` `hooks` `tests` `.claude/skills`.
- **I-4.** awk code MUST run on BWK awk, mawk and gawk: no gawk extension.
  Check: grep `gensub|asorti?[[:space:]]*\(|strftime|systime|mktime|strtonum|PROCINFO|IGNORECASE|FPAT|FIELDWIDTHS|ARGIND|BEGINFILE|ENDFILE|patsplit|isarray|typeof|@(include|load|namespace)|\\[y<>]|match[[:space:]]*\([^,]*,[^,]*,[[:space:]]*[A-Za-z_][A-Za-z_0-9]*[[:space:]]*\)` in `skills` `hooks` `tests` `.claude/skills`.
- **I-5.** A script MUST NOT read a file of another skill. The one
  exception is `invariants.sh`, which reads the debt skill's `data.ere`: one
  data rule for `measure.sh`, `clones.sh` and the checks.
  Check: grep `\.\./(\.\.|[a-z-]+/)|skills/[a-z-]+/` in `skills` `hooks` except `skills/architecture/scripts/invariants.sh`.
- **I-6.** A script that writes to GitHub MUST take `DRY_RUN=1`: then it
  prints each write and runs none. Review only.
- **I-7.** `make test` MUST reach no network and call no model: a fake
  first on `PATH` takes the place of each tool that would. A test that calls
  the model is a `tests/<name>_eval.sh`. `make test` runs an eval only in a
  mode, or with a stub, that calls no model, as
  `tests/skill_load_checks_test.sh` does. Review only.

## Limits of decomposition

From the sizes on 2026-10-26: 34 code files, and the 31st smallest (90%)
has 330 lines; 8 folders hold code files of their own, and the largest two
hold 10. A new number needs an ADR.

- **I-8.** A code file past 330 lines is a signal: a new job in it goes into
  a file of its own (ADR 0016).
  Check: lines 330 in `.`.
- **I-9.** A folder past 10 code files of its own is a signal, as for I-8.
  `tests/` and its folders are out of the check: its test scripts stay at
  its top, because the Makefile finds a test only as `tests/<name>_test.sh`,
  and `tests/scenarios_take_in/` holds one file for each case of the eval.
  Check: files 10 in `.` except `tests`.

## Cross-cutting concerns

- **Three hosts.** A step that one host cannot do names the other way: Codex
  has no subagent with a model, so it does each such step itself. In Codex,
  the reader of a design goes to `claude -p` first, and to the session
  itself last (ADR 0017). Codex
  0.164.0 and later binds the trust of the hooks to every file of the
  plugin. So Codex users trust the hooks again after each release, and the
  release level does not depend on `hooks/`. Claude Code and Codex run every
  hook, but
  Codex fails a hook run whose output has a field that Codex does not know,
  as `sessionTitle`. Such a hook prints only for a Claude Code input: one
  with `prompt_id`, which Claude Code sends, and with no `turn_id`, which
  only Codex sends. A hook whose output depends on the type of a subagent
  reads it from its input: `agent_type` on SubagentStart, as
  `hooks/rules.sh` does, or `subagent_type` of the tool input on
  PreToolUse, as `hooks/subagent-rules.sh` does. In
  `hooks/hooks.json`, an entry with no matcher fires for each type, beside
  an entry with a matcher. A matcher for each type but one is a look-ahead
  in Claude Code, and the regex of Codex has none. ZCode runs the same
  `hooks/hooks.json`, but it has no `SubagentStart`. A hook that acts only
  in ZCode tests `ZCODE_PLUGIN_ROOT`, which only ZCode sets, as
  `hooks/subagent-rules.sh` does (ADR 0012). A script tests
  `ZCODE_SESSION_ID`, which the Bash tool of ZCode sets on each call:
  there `codex-review.sh` and `time-limit.sh` run no Codex, so the code
  of a project goes to no other model provider (#547).
- **Portability.** bash 3.2 on macOS, three kinds of awk, Git Bash on
  Windows, NixOS with no `/bin/bash`: every script starts with
  `#!/usr/bin/env bash`, and every file is LF (`.gitattributes`).
  `tests/rules_test.sh` checks both.
- **Size.** Each of the two parts of `rules.md` stays under 10,000
  characters, Claude Code's cap on one hook context; `tests/rules_test.sh`
  checks it. A host runs the two hooks of an event in parallel and gives
  no order, so no text points across the marker line with "above" or
  "below" (ADR 0004): review only. Each `skills/*/SKILL.md` stays at most
  20,000 characters, what Claude Code keeps of a skill after a compaction;
  `tests/rules_test.sh` checks it, with a debt list of the files over the
  cap, each at its size there (ADR 0006). ADR 0009 holds the rule that
  admits a sentence for a case into the text of a skill, and the size
  targets of a `SKILL.md`, a side file and `rules.md`: review
  only. `rules.md`, each `SKILL.md` and each side file
  have a recorded size in `tests/text_size.txt`, which also names the files
  of each flow of the github skill, with its target (#415),
  and `tests/text_size_test.sh` fails on one whose size is not that number,
  until the same pull request changes its line: a text that shrinks changes
  it too, so that a later growth shows in a diff (ADR 0010). Pictures are WebP, since the
  plugin installs as a copy of the repository.
- **Safety.** No step of the debt and architecture skills runs the code of
  the project it reads. Nothing from a private source goes into a public
  repository (`craft:github`).
- **Release.** `/release` alone moves `version` and writes `CHANGELOG.md`.
  The `version` is one, in `.claude-plugin/plugin.json`, in the plugin's
  entry of `.claude-plugin/marketplace.json` and in
  `.codex-plugin/plugin.json`, and each host updates the plugin only when it
  changes (PDR 0015). `make lint` fails when the three differ.
- **CI.** `make check` on Ubuntu 26.04 with mawk and ShellCheck 0.11.0, and
  a gitleaks scan. On a pull request from this repository, a third job runs
  `tests/scenarios_text_eval.sh --changed` with the secret
  `CLAUDE_CODE_OAUTH_TOKEN`, and fails on a LOST item (ADR 0007).

## ADRs

An ADR goes in `docs/adr/NNNN-name.md` and on this list. A line names the
status of an ADR that is not accepted.

- [0001 Each script prints its usage from its header](adr/0001-usage-from-the-header.md)
- [0002 The plugin is named craft](adr/0002-plugin-name-craft.md)
- [0003 The flows are specified as host-neutral scenarios in scenarios/](adr/0003-host-neutral-scenarios.md) — superseded by 0008
- [0004 rules.md reaches the session in two hook outputs](adr/0004-rules-in-two-hook-outputs.md)
- [0005 A pinned tool prints the import graph for the architecture checks](adr/0005-import-graph-from-a-pinned-tool.md) — rejected
- [0006 Each SKILL.md stays within the 20,000 characters that a compaction keeps](adr/0006-skill-text-within-the-compaction-budget.md)
- [0007 CI runs the text eval on each scenario row whose skill files a pull request changes](adr/0007-text-eval-in-ci.md)
- [0008 The flows are specified as host-neutral scenarios, and a run is checked by the words that the person reads](adr/0008-scenarios-read-narration-as-messages.md)
- [0009 A case gets a sentence in skill text only after a failing run, and each text has a size budget](adr/0009-skill-text-admission-and-budgets.md)
- [0010 The recorded size of a text is its exact size, and a flow is a list of files](adr/0010-recorded-size-is-exact.md)
- [0011 rules.md holds the triggers of the skills and the habits of each turn](adr/0011-rules-hold-triggers-and-habits.md)
- [0012 In ZCode, a hook puts a line that sends a subagent to rules.md into the prompt of each subagent but Explore](adr/0012-zcode-subagent-reads-rules.md)
- [0013 A review is one reader with a lens file of the plugin, and the lens holds the levels](adr/0013-review-is-a-reader-with-a-lens.md)
- [0014 A house choice of the person enters the text of a skill with no
  threshold, when the skill's README names its source](adr/0014-house-choice-enters-with-no-threshold.md)
- [0015 A script stays fast on a large repository by fewer calls, in bash
  and awk](adr/0015-script-speed-on-a-large-repository.md)
- [0016 The size limits I-8 and I-9 are signals, not gates](adr/0016-size-limits-gate-or-signal.md)
- [0017 In Codex, the reader of a design is Claude Code through `claude -p`, or a model of the setup that costs more](adr/0017-a-reader-that-codex-lacks.md)
