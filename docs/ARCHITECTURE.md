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
start of each session and each subagent, in one hook output (ADR 0004). An
`Explore` subagent of Claude Code gets none (PDR 0012).
ZCode has no hook at the start of a subagent: there `hooks/subagent-rules.sh`
puts a line first in the prompt of each subagent but `Explore` that sends it
to read `rules.md` (ADR 0012). In Claude Code,
`hooks/session-title.sh` names the session after an issue when the prompt
is the issue alone, and shows the person the issue's number and title
(PDR 0014). A skill loads when its
`description` matches the moment. The plugin installs as a copy of the whole
repository: a subfolder as its source would save disk space, but it changes
each path and can break the update of each existing install (#665).

`scenarios/` says what the flows do as seen from outside, with no word of an
agent host (ADR 0003). No skill reads it: it is the text that craft and any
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
reasons.

## Codemap

- `rules.md` — the base prompt. `hooks/` — the scripts that bring it to each
  session and to each subagent but `Explore`, and the one that names a
  session.
- `skills/<name>/` — one skill: `SKILL.md`, `README.md`, its other `.md`
  files, `scripts/`, and the config that the skill copies into a project,
  as `golangci.yml` of go-conventions.
- `scenarios/` — `<skill>/<flow>.md`, what each flow does. `README.md` gives
  the shape, `TERMS.md` the terms, and `check.md` the prompt that reads the
  scenarios against each other. Where a picture of `docs/<skill>/` or a
  skill's `README.md` differs from a scenario, the scenario holds.
- `tests/<name>_test.sh` — the tests that `make check` runs.
- `tests/<name>_eval.sh` — the evals. They call the model, except in the
  runs that I-7 describes.
- Each other script in `tests/` — a part that a test or an eval sources or
  runs, as `<module>_harness.sh`, the setup of a module's tests, or
  `fake_gh.sh`, the fake `gh` of the evals. Its header says what it does. A
  change to it changes each script that reaches it, also through an eval or a
  harness: `git grep` its name, and then the names that this gives.
- `tests/fixtures/<area>/` — the recorded payloads and trees that
  `tests/<area>_<kind>_test.sh`, `tests/<area>_eval.sh` and
  `tests/<area>_<kind>_eval.sh` read, where `<kind>` is one word, as
  `scripts` or `checks`. The folder takes the underscores of the test's name,
  never the hyphen of a skill's name.
- `docs/PRODUCT.md` — the product's direction and constraints, and the index
  of its decisions in `docs/pdr/`. `docs/adr/` — the decisions on the code.
- `docs/<skill>/` — the pictures that a README links, and the brief they are
  drawn from.
- `docs/craft/specs/` — the specs that `skills/product/spec.md` asks for.
  `docs/craft/plans/` is on a branch only, never on `main`
  (`skills/product/build.md`). `docs/superpowers/` — the specs of past work.
- `docs/research/` — the studies that ADRs and issues cite.
- `docs/migrating-from-kalinichenko.md` — the steps for those who installed
  the plugin under its old name.
- `CONTRIBUTING.md` — how to work on the plugin: the checks, the tests and
  the release.
- `.claude/skills/` — `release`, `infographic` and `sessions`: skills of this
  repository, not of the plugin.
- `.claude/CLAUDE.md`, `AGENTS.md` — the instructions for an agent that works
  in this repository. `.claude/rules/` — the rules for an edit of a skill's
  text or of a scenario, and for an edit or a run of an eval: Claude Code
  loads one by its `paths`, and `AGENTS.md` sends Codex and ZCode to them. No
  host loads them from an installed plugin.
- `.claude-plugin/`, `.codex-plugin/` — the manifests. `Makefile` — `check:
  lint invariants test`. `.github/workflows/check.yml` — CI.

## Modules

Each skill is a module, by the area of work it serves. `scenarios/` is a
module too: the text that the flows are checked against.

A module's tests and evals are `tests/<module>_*`, and its fixtures
`tests/fixtures/<module>*/`, with an underscore for each hyphen of its name.
They are outside its folder, because the Makefile finds a test only as
`tests/<name>_test.sh`: a change to a script changes two folders. Its
pictures, when it has some, are in `docs/<module>/`. The last column gives
only what these names do not find.

| Module | Folder | Also |
| --- | --- | --- |
| rules | `rules.md`, `hooks/` | `tests/hooks_scripts_test.sh`, `tests/fixtures/hooks/` |
| github | `skills/github/` | |
| roadmap | `skills/roadmap/` | |
| review-loop | `skills/review-loop/` | `tests/fixtures/bug_fix/ci/`, which `tests/review_loop_count_eval.sh` reads |
| debt | `skills/debt/` | |
| architecture | `skills/architecture/` | |
| product | `skills/product/` | `tests/design_*`: the questions, the spec and its readers |
| bug-fix | `skills/bug-fix/` | `tests/flows_edits.sh` and `tests/flows_checks.sh`, which its eval uses |
| typescript-conventions, react-conventions | `skills/<name>/` | `tests/skill_load_*` and `tests/fixtures/skill_load/`: the loads of these two and of go-conventions |
| go-conventions | `skills/go-conventions/` | `tests/skill_load_*` and its fixtures, as above |
| docker, readme, skill-text | `skills/<name>/` | text only |
| writing | `skills/writing/` | |
| scenarios | `scenarios/` | `tests/flows_*` and `tests/fixtures/flows/`, the flows of `scenarios/product/build.md` with craft alone; `tests/fake_gh*`, which evals of other modules run too; the `scenarios` target of the `Makefile`, which `tests/makefile_test.sh` tests |
| sessions | `.claude/skills/sessions/` | |
| release | `.claude/skills/release/` | |
| infographic | `.claude/skills/infographic/` | text only |
| plugin | `.claude-plugin/`, `.codex-plugin/`, `Makefile`, `.github/` | `tests/makefile_test.sh`, `tests/eval_sessions_test.sh`, `tests/glm*` |

**Public API.** A skill's API is its `SKILL.md`, whose `description` is the
trigger, the header of each script in `scripts/`, and each file or section
that another module names. One skill uses another by its name,
`craft:<name>`, by a path to one of its files, as
`<skills>/github/tracker.md`, or by a script's header. So before a rename of
a file or a section, grep the whole repository for the words of its name,
and for a section also for its anchor, as `#the-ponytail-step`.

**Direction in text.** Two skills can name each other, as architecture and
debt do: a cycle in text is no breach. `git grep -w` of a skill's name gives
who names it. No cycle closes in code (I-5).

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

The numbers come from the sizes on 2026-10-26: 90% of the code files had at
most 330 lines, and no folder held more than 10. They do not follow the sizes
of today: a new number needs an ADR.

- **I-8.** A code file past 330 lines is a signal: a new job in it goes into
  a file of its own (ADR 0016).
  Check: lines 330 in `.`.
- **I-9.** A folder past 10 code files of its own is a signal, as for I-8.
  `tests/` and its folders are out of the check: its test scripts stay at
  its top, because the Makefile finds a test only as `tests/<name>_test.sh`.
  Check: files 10 in `.` except `tests`.

## Cross-cutting concerns

- **Three hosts.** A step that one host cannot do names the other way: Codex
  has no subagent with a model, so it does each such step itself. In Codex,
  the reader of a spec goes to `claude -p` first, and to the session
  itself last (ADR 0017). Codex
  0.164.0 and later binds the trust of the hooks to every file of the
  plugin. So Codex users trust the hooks again after each update, and the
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
- **Size.** `rules.md` stays at most 10,000 characters, Claude Code's cap
  on one hook context (ADR 0004); `tests/rules_test.sh` checks it. Each
  `skills/*/SKILL.md` stays at most 20,000 characters, what Claude Code keeps of a skill after a compaction;
  `tests/rules_test.sh` checks it (ADR 0006). No other text has a limit, a
  recorded size or a size budget (ADR 0010). ADR 0009 holds the rule that
  admits a sentence for a case into the text of a skill, and the rule for a
  cut: review only. Pictures are WebP, since the
  plugin installs as a copy of the repository.
- **Safety.** No step of the debt and architecture skills runs the code of
  the project it reads. Nothing from a private source goes into a public
  repository (`craft:github`).
- **Release.** `/release` alone moves `version` and writes `CHANGELOG.md`.
  The `version` is one, in `.claude-plugin/plugin.json`, in the plugin's
  entry of `.claude-plugin/marketplace.json` and in
  `.codex-plugin/plugin.json`. Claude Code and ZCode update the plugin only
  when it changes, and Codex takes each push to `main` (PDR 0015). `make lint` fails when the three differ.
- **CI.** `make check` on Ubuntu 26.04 with mawk and ShellCheck 0.11.0, and
  a gitleaks scan. On a pull request from this repository, a third job runs
  `tests/scenarios_text_eval.sh --changed` with the secret
  `CLAUDE_CODE_OAUTH_TOKEN`, and fails on a LOST item (ADR 0007).

## ADRs

An ADR goes in `docs/adr/NNNN-name.md` and on this list. A line names the
status of an ADR that is not accepted.

- [0001 Each script prints its usage from its header](adr/0001-usage-from-the-header.md)
- [0002 The plugin is named craft](adr/0002-plugin-name-craft.md)
- [0003 The flows are specified as host-neutral scenarios in scenarios/](adr/0003-host-neutral-scenarios.md)
- [0004 rules.md reaches the session in one hook output](adr/0004-rules-in-two-hook-outputs.md)
- [0005 A pinned tool prints the import graph for the architecture checks](adr/0005-import-graph-from-a-pinned-tool.md) — rejected
- [0006 Each SKILL.md stays within the 20,000 characters that a compaction keeps](adr/0006-skill-text-within-the-compaction-budget.md)
- [0007 CI runs the text eval on each scenario row whose files a pull request changes](adr/0007-text-eval-in-ci.md)
- [0008 A run is checked by the words that the person reads](adr/0008-scenarios-read-narration-as-messages.md)
- [0009 A case gets a sentence in skill text only after a failing run, and a cut needs runs on the base and on the branch](adr/0009-skill-text-admission-and-budgets.md)
- [0010 No text has a recorded size or a size budget](adr/0010-recorded-size-is-exact.md)
- [0011 rules.md holds the triggers of the skills and the habits of each turn](adr/0011-rules-hold-triggers-and-habits.md)
- [0012 In ZCode, a hook puts a line that sends a subagent to rules.md into the prompt of each subagent but Explore](adr/0012-zcode-subagent-reads-rules.md)
- [0013 A review is one reader with a lens file of the plugin, and the lens holds the levels](adr/0013-review-is-a-reader-with-a-lens.md)
- [0014 A house choice of the person enters the text of a skill with no
  threshold, when the skill's README names its source](adr/0014-house-choice-enters-with-no-threshold.md)
- [0015 A script stays fast on a large repository by fewer calls, in bash
  and awk](adr/0015-script-speed-on-a-large-repository.md)
- [0016 The size limits I-8 and I-9 are signals, not gates](adr/0016-size-limits-gate-or-signal.md)
- [0017 In Codex, the reader of a spec is Claude Code through `claude -p`, or a model of the setup that costs more](adr/0017-a-reader-that-codex-lacks.md)
- [0018 A script of the plugin runs on bash 3.2 and calls no jq, so a user has no install step for it](adr/0018-what-a-script-may-need.md)
