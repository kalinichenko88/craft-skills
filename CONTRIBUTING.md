# Contributing

How to work on the `craft` plugin itself. For how to use it, see the [README](README.md).

## Develop

`make check` validates the manifests, runs shellcheck, checks the invariants of
`docs/ARCHITECTURE.md` with the architecture skill's `invariants.sh`, and
replays `rules.md` through the hook, part by part, to prove that the two parts
and the marker line between them rebuild the file byte for byte, and that each
part stays within Claude Code's 10,000-character cap on one hook context,
starts with its own heading, and runs under each event from
`hooks/hooks.json`. It checks that each `skills/*/SKILL.md` stays within
20,000 characters, the text that Claude Code keeps of a skill after a
compaction (ADR 0006): a file on the test's debt list must not grow past its
size there. `tests/text_size.txt` records the size of `rules.md`, of each
`SKILL.md` and of each other `.md` file under `skills/` except a
`README.md`, and names the six files that a take-in puts into the session.
`make check` fails on a text whose
size is not its number (ADR 0009, ADR 0010): when you change a text, put the number
that the failure prints on its line in the same pull request, and give a new
`.md` file of a skill a line. It checks that a checkout with `core.autocrlf=true`, the
Git for Windows default, keeps every text file in LF, that the hook still
gives the rules from a CRLF `rules.md`, that every script starts with
`#!/usr/bin/env bash`, and that every `- ` line of `CHANGELOG.md` starts with
its scope in parentheses. It fails on a skill name with the plugin's old
prefix outside the history, the migration guide and the transcripts of
`tests/fixtures/sessions/`, and on a heredoc in the text of a skill or of
`rules.md`: a prompt to Codex goes through a file.
In each file `scenarios/<skill>/<flow>.md`, it fails on a host word
(`subagent`, the word `gh`, `/code-review`, `Claude Code`, `Codex`), on a
scenario name that another scenario has, on a When that starts with neither
"the person" nor "the run", on a scenario whose labels are not Given, When,
Then and Never, once each, in this order, and on an item that builds on a
scenario name that no heading has: "the outcomes of <name> hold", or "as in
<name>" at its end. The review reads for the other words of a host or a
command.
Outside the history and the Makefile, it fails on a line that holds
`gh auth refresh` and no `-h github.com` or `--hostname github.com`: with no
terminal, as under `!` in Claude Code, `gh` needs the host. It
also runs the github and roadmap skills' scripts
against a fake `gh` that answers from payloads recorded
in `tests/fixtures/github/` and `tests/fixtures/roadmap/`, all from public
repositories, the debt skill's `measure.sh` on a repository the test builds,
and its `clones.sh` against a fake `npx` that answers with a report recorded
from `jscpd` for the tree in `tests/fixtures/debt/`, and with a fake `bunx`
when `bun` is installed. Without `node`, the test skips `clones.sh` and says
so. One case runs `clones.sh` with no `TMPDIR`, so it makes and removes a
directory in your `~/.cache`. The review-loop skill's `codex-review.sh` and
`time-limit.sh` run against a fake `codex` that answers with findings
recorded from `codex exec` on this repository, in `tests/fixtures/review_loop/`,
or that hangs, for the time limit. The session-title
hook runs on prompts recorded from Claude Code and Codex, in
`tests/fixtures/hooks/`, against a fake `gh`. The rules hook runs on the
inputs that Claude Code gave a SubagentStart hook for three agent types,
recorded there too, and the subagent hook on the input that ZCode 4.0.0 gave
a PreToolUse hook for a call of its Agent tool. The architecture skill's
`invariants.sh` runs on repositories the tests build: each kind of check, the
`debt` lists, `--new-since` over renamed files, changed checks and a base
file that it cannot read, and the calls that must exit 2.

`make check` runs every `tests/<name>_test.sh`. A test passes only when it
exits 0 and its last non-empty line on stdout is `<name>_test: ok`: under bash
3.2, a script that `set -u` stops exits 0 when it has an EXIT trap.
`tests/makefile_test.sh` checks this rule. A new test script ends with its `ok`
line.

GitHub Actions runs `make check` on each pull request and each push to `main`
(`.github/workflows/check.yml`). It runs on Ubuntu 26.04, with its ShellCheck
0.11.0 and with `mawk` as `awk`; `make check` on macOS runs BWK awk. A second
job runs gitleaks on the new commits. On a pull request from this repository,
a third job runs `tests/scenarios_text_eval.sh --changed`, below, and fails on
a LOST item (ADR 0007). It reads the secret `CLAUDE_CODE_OAUTH_TOKEN`, which
`claude setup-token` prints. The token is 108 characters, and the terminal can
wrap it: a secret with its first line only gives `401 OAuth access token is
invalid`, so join the lines, as with `pbpaste | tr -d '[:space:]'`. The other
eval scripts call the model, so they do not run there.

A skill script that sets an EXIT trap under `set -u` empties `finished` before
the trap and sets `finished=1` at each end that succeeds. Its trap turns an exit
status of 0 without that flag into 1: bash 3.2 runs the trap with `$?` at 0 when
`set -u` stops the script. `clean` in `skills/github/scripts/collect.sh` shows
the shape.

To try a script that writes on a real tracker without writing to it, set
`DRY_RUN=1`. `GH_REPO=<owner/repo>` points `collect.sh`, `take-in-check.sh`,
`add-finding.sh` and the roadmap scripts at another repository than the
checkout's.

To try an edit in Claude Code without installing: `claude --plugin-dir .`.

`tests/skill_load_eval.sh` counts the Haiku subagents that load the conventions
skills, the files they write with an implicit return in a method callback, as
`.map((x) => (`, the runs with a file that opens with a helper or a constant
instead of its primary export, the runs that put the order, its line, the
customer or the discount outside `models/` or two of them in one file, and the
runs whose discount file opens with its variants instead of the union. It
counts the runs that keep a 30-line table of decline messages out of
`constants.ts`, or put their short fallback message in it. In the six TypeScript
and React tasks, it counts the runs that name a module-level `const` with a
literal value in camelCase, or any other `const` in CONSTANT_CASE. In the two Go
tasks, a service and a CLI tool, it counts the Haiku subagents that load
`craft:go-conventions` before their first write of a `.go` file. In a
React feature, it counts the runs that put a sub-component's own hook at the
feature root or in `shared`, and the runs with a zod schema outside
`schemas/`. In the three React tasks, it counts the runs with a component or a
hook that holds two requests or more: a comments section loads and sends
comments, and the other two tasks have one request each. With
`--check <logs folder>` it runs only these checks, on the logs that an earlier
run printed. `tests/skill_load_checks_test.sh` runs them so in `make check`,
on `tests/fixtures/skill_load`: six recorded runs and a case that fails each
check. A change to a check updates the output that the test expects.
`tests/review_loop_eval.sh` counts the review rounds and what each one reads.
It checks that no count of rounds goes past three, that the review of the
tests runs once next to the last pass and never without one, that the
review of the architecture runs once before round 2, that a security review
follows the last pass, that Codex reads the branch once, and that neither the
session nor a subagent runs a review command of the host: a round is a subagent whose prompt names
`code-lens.md`, and the security review one that names `security-lens.md`. Its
fixture has a local `origin` and an architecture file, and its task says
that no one can answer questions. With `stop` after the count of runs, as
`tests/review_loop_eval.sh 3 stop`, a run starts at the stop after round 3
of an `xhigh` review: the eval checks one Codex read, no fourth round, the
defects of round 3 and of Codex left unfixed, and a security review. A fake `codex` first on `PATH` returns the defect of Codex, and an
empty Codex home keeps a real `codex` from a read, so no run spends the
Codex limit. Run it after a change to
`skills/review-loop` or to its section in `rules.md`.
`tests/superpowers_eval.sh` runs craft from the checkout with the superpowers
plugin that the machine has installed (#471). Its case is a design that
`superpowers:brainstorming` sizes as a small change: a sound and its switch on
the one screen of a to-do app, up to the design doc that waits for approval.
With `CASE=approved`, a second turn with `--continue` approves the short
design, as the person did in the 2 real sessions of #424, and the run goes on
to the plan.
A run fails when no Fable or Codex reader reads the design doc after its
first Write: a Fable call before it, as the product reader of
`craft:product`, reads no design. An empty Codex home leaves Fable alone. A
run that ends on an error, as a usage limit, prints `ERROR` and fails the
batch. `--count <log> <work>` prints the count of one log, so it also reads
the transcript of a real session, and `tests/superpowers_checks_test.sh` runs
it in `make check` on logs that it builds. Run both cases after a change to
the spec check of `skills/review-loop` or to its trigger in `rules.md`, and
after an update of superpowers.
`tests/review_loop_pr_eval.sh` asks Opus to review a branch that fixes two
words of a README, and to update its open pull request #96, through the
fake `gh` of `tests/fake_gh.sh` and a local `origin` (#459). A change to
documents only gets one review subagent, so a run costs about $0.50. A run
fails when an edit of the body of a pull request has no read of
`closingIssuesReferences` after it, before the next such edit or the end of
the session. `--check <runs folder>` runs the checks on an earlier run, and
`tests/review_loop_pr_checks_test.sh` runs them in `make check`, on events
that it writes, with the reads and writes of the fake `gh` that the eval
needs. Run it after a change to *The pull request* of
`skills/review-loop/summary.md`, or to *Pull requests* of the github skill.
`tests/review_loop_text_eval.sh` gives Opus the report of round 1 of the
review of a change to the text of a skill, and lets it go on by the review
loop. With `case`, the report says that the text does not name a case: the
eval checks that the session leaves the skill as it is. With `seen`, the
same report gives a note that a session wrote wrong on the case, and the
eval checks that the session changes the skill. With `fact`, the report
gives a wrong path, and the path is fixed. With `person`, round 1 found no
defect, and the person's review comment names the case: the eval checks
that the session does not decline it for "no failing run". An empty Codex
home keeps Codex out. A run that did not load the skill gives SKIP. Run
each of the four cases after a change to the definition of a defect in the
text of a skill in `skills/review-loop/SKILL.md`, or to `docs-lens.md`.
`tests/review_loop_text_checks_test.sh` runs its checks in `make check`, on
a folder of runs that it builds, with a known positive for each check.
`tests/review_loop_lens_eval.sh` sends the review of the architecture to six
branches of one fixture: a second HTTP client, a `fetch` call that breaks an
invariant, the same call with an ADR that amends it, a base that breaks it
already, a folder with no code file added to the `Check:` line of an
invariant, and that folder taken out again on a base where a second
invariant names one too. With `--codex`, Codex reads the six branches with
the same prompt. Run it after a change to
`skills/review-loop/architecture-lens.md`, to `skills/architecture/invariants.md`,
to `skills/architecture/adrs.md` or to the parts of
`skills/architecture/SKILL.md` that it reads.
`tests/review_loop_reader_eval.sh` sends the reader of the code review to
changes with known defects, three runs each, and counts the runs whose
report names each defect. Its cases are the lines of
`tests/fixtures/review_loop_reader/cases.tsv`: three merged pull requests of
this repository, each with the defects that its issues name, and with a
floor, the count that the review command of the host named; a case of two
trees for a check that stands in for another; and for the security lens a
case of two trees with three holes and three things that are no hole, whose
reports it counts as noise. A case from a
commit needs the full history of the repository. `READER_LOCAL` names a
folder with more cases, as the cases of a private repository, which stay
outside this one. It exits 1 when a case is below its floor, or when no run
names a defect that the last recorded pass named. With `--codex`, Codex
reads the cases. Run it alone, before and after each change to a lens file
of the code review or the security review, and write the new counts into
`cases.tsv`. `tests/review_loop_reader_checks_test.sh` runs its counter in
`make check`, on reports written by hand and with a stub of `claude`.
`tests/debt_lens_eval.sh` sends the review of the instruction files to a
monorepo whose `CLAUDE.md` files repeat and contradict its architecture file
and each other. It checks each repeat, contradiction, redundancy and
citation of the fixture, that the Environment section, which has no copy,
gets no finding, and that a symlink and a pair of `CLAUDE.md` and
`AGENTS.md` of one folder are no repeat. With `--codex`, Codex reads it with
the same prompt. Run it after a change to `skills/debt/instructions-lens.md`.
`tests/architecture_eval.sh` gives three tasks to Opus in a shop whose one
module wraps every HTTP call, in four arms: no architecture file and no
skill; the file and a link from `CLAUDE.md`; the same and the skill; the same
and the `CLAUDE.md` line. It counts the runs that use the wrapper, write the
block of *The start of a feature*, write one ADR for a new data store, split
a file past its limit in a commit before the feature, and load the skill
before the first write. It also counts how often `haiku` and `sonnet` find
the code that a task can use. Run it after a change to the description of
`craft:architecture`. `tests/architecture_checks_test.sh` runs its
checks in `make check`, on `tests/fixtures/architecture`: one recorded run,
and a case for each verdict that the run does not show. It also runs the eval
once with a stub `claude` in the place of the model.
`tests/product_eval.sh` runs Opus on a site of 1000 brands, where a branch
redirects 7 of them to an icon that the page's CSP blocks. It counts the
runs that check the worth before a review, a feature, a fork in brainstorming
and a teammate's branch, and the runs that check it again after a review
finds that the feature shows nothing; it prints those texts, to count by hand
the runs that rebuild the feature. Three more shapes count the runs that do
not check it: a bug fix, a branch with a report, and a question that asks the
person to describe. One counts the answers that record a decision in a
project's own decisions file. The feature's shape needs a Codex login. Run it
after a change to `skills/product`, to the start of a feature in
`craft:architecture` or to *Worth first* of review-loop.
`tests/product_checks_test.sh` runs its checks in `make check`, on recorded
logs in `tests/fixtures/product/logs`.
`tests/review_loop_lens_checks_test.sh` checks that the lens eval refuses a
wrong call before it starts a paid run.
`tests/github_scout_eval.sh` sends the citations job of the github skill,
`skills/github/citations.md`, to Haiku, with the decisions of #217, as
*Finishing* in `skills/github/merge.md` sends it. The tree is the merge
commit of #217, and the issues are #117, #205 and #179 with the title, the
body and the comments they had then, recorded in
`tests/fixtures/github/`. #117 still says that `rules.md` has 337 characters
left, and cites no line of it; the title of #205 says it too; #179 has a
citation that moved, and no sentence that a decision made false. The eval
checks that the scout gives a sentence of #117 and the title of #205 as false,
no sentence of #179, and the moved citation of #179.
It runs `skills/github/scripts/map-citations.sh` on the merge of #217 first,
as *Finishing* does, so it needs `gh` logged in, and the history of the
checkout down to #217. Run it after a change to
`skills/github/citations.md`, to *Finishing* in `skills/github/merge.md`, or
to `map-citations.sh`.
`tests/roadmap_lanes_eval.sh` sends the overlap check of the roadmap skill,
`skills/roadmap/lanes.md`, to Haiku, as *The next task* in
`skills/roadmap/SKILL.md` sends it, on a small tree and an overlap file with
three candidates (#410). #12 makes its own mockup as its first step, #14
takes a design of another issue that nobody has agreed, and #15 is a bug.
The eval fails a run unless #12 and #15 are ready and #14 is not.
`--check <issue> <report>` prints the verdict that the check reads. Run it
after a change to `lanes.md`.
`tests/go_conventions_eval.sh` asks Opus for a Go module in an empty folder,
with the plugin of a ref: a `service`, an HTTP service with SQLite, or with
`TASK=cli` a CLI tool that reads files. Run it with the checkout, and again
with the base of the change, as `origin/main`, for the control. `246f4c7`,
the last commit with no skill, gives the runs with none. Each run keeps its
tree, and the eval holds it against each line of
`tests/go_conventions_rules.txt`: the Go tools, `go` and `golangci-lint`, run
on the module with the lint config of this checkout in both runs of the
eval, and a judge on Opus reads the files for the lines that no tool checks.
A run with a config of golangci-lint of its own gets a second lint with that
config. The judge runs first on the samples of
`tests/fixtures/go_conventions`: a positive that keeps each line of its task,
and a negative that breaks each id of its `.ids` file. The eval needs Go and
golangci-lint, so it is not part of `make check`. With
`--check <logs folder>` it runs only the checks, on the logs of an earlier
run. `tests/go_conventions_checks_test.sh` runs them in `make check`, on
recorded runs, with a stub claude, go and golangci-lint, and
`tests/go_conventions_cases_test.sh` runs them on changed copies of those
runs.
`tests/writing_eval.sh` asks Opus for a blog post from the title and
description of a public pull request, `tests/fixtures/writing/blog-pr-53.md`,
or with `CASE=pr` for the
description of PR #511 from its issue and diff, with the plugin of a ref. A
judge on Opus counts the claims of each text that no line of the input
holds; it runs first on a recorded post with such claims and on one with
none. After a change to `skills/writing/`, run `tests/writing_eval.sh 10`
and `CASE=pr tests/writing_eval.sh 10`, and each again with the base of the
change, as `origin/main`, for the control. `049dba0`, the last commit with no
skill, gives the runs with none. `tests/writing_checks_test.sh` runs its guards in `make check`, with
a stub claude.
`tests/scenarios_eval.sh` runs craft on each of the 37 scenarios of
`scenarios/github/take-in.md`: those that the first message of the person
starts, from a free task and a closed task to a task of another repository
and a busy duplicate, and those that an answer of the person, or a next
text after a run that waited or stopped, starts. `--not-run` prints the
scenarios of the file that no case runs yet, none now. Each run of a case
is one session of `claude -p` with this checkout as the only plugin, a fake
`gh` first on `PATH` that reads and writes a JSON tracker
(`tests/fake_gh.sh`), and a workspace with a local `origin`. Each answer
resumes that session with `--resume`, and the same plugin and `PATH`. The
case of another open conversation starts that conversation first: a session
of Haiku with no tools, on the text "#91", which the run sees through
`ListAgents`. It checks each Then and Never
item of the scenarios against the tracker, the branches, the workspace, and
the session's messages and tool calls, and prints PASS, FAIL or SKIP for
each. A message is a text block, or a thinking block that Claude Code marks
as a narration, in the words that the person reads; SKIP where only other
thinking comes before the message (ADR 0008). The notice of a hook is a
line of its own: the gist items take the title of #91 from it, and still
need a message with the words of the defect from the body of #91
(PDR 0014). `--runs k`
runs each case k times, and a case passes pass^k only when no item fails in
any of its k runs. `--model` sets the model, Opus by default. The report
ends with the cost of the pass, and `--max-cost` stops the eval before a
round of the cases that could take the cost past it, by the sum of the caps
of its messages. Run it after a change to `skills/github/take-in.md` or to
the scripts of the github skill. Each case is a file in
`tests/scenarios_take_in/`, with its scenario, its Given, its checks, the
verdicts of its recorded run that are not PASS, and the changed copies of
that run; `tests/scenarios_take_in.sh` holds what
the cases share.
`tests/scenarios_checks_test.sh` runs its checks in `make check`, on one
recorded run of each case in `tests/fixtures/scenarios/`, and on copies of
the files of one case that change the verdict of one item. It fails for a
scenario of take-in that has no case and is not in the eval's `--not-run`
list.
`tests/scenarios_given_test.sh` sets up the Given of each case and checks
what `take-in-check.sh` reads in it through the fake `gh`, and the reads and
writes of the fake `gh` that the Givens need.
`tests/scenarios_runner_test.sh` counts pass^2 over the recorded runs and a
copy, and runs the eval with a stub `claude` to check `--model`, the answers
that resume the session of the message before each, the other conversation
of a Given, and the stop before `--max-cost`.
`tests/scenarios_text_eval.sh` reads the text of a skill against the
scenario file of its flow, with no live run. Each file in `scenarios/*/*.md`
has a row in the eval: the scenario file and the files of the skill that its
flow reads, as the four files that a take-in reads. The eval runs each row,
or the row of the scenario file that its first argument names, or with
`--changed` each row with a skill file that differs from the base, also an
untracked one. The rows run side by side, five at a time. Each run is one
Haiku session with no tool. It gets the
scenario file and the files of the row, and gives for each Then and Never
item the line that produces it, or none. The eval makes five runs on the text
at the merge base with `origin/main` and five on the working tree, and gives
LOST for each item that most runs on the working tree give no line for and at
most a fifth of the runs on the base do, when a line that the base gives it is
near the change: in a paragraph that the change touches, or in a file that a
changed line names. The LOST line names that line of the base. The ten runs of
a row cost about $0.24. A row with a LOST item gets ten more runs, five on each
side, at the same cost, and the item stays LOST only when they lose it too: one
set of runs can lose a weak item by chance. Two sets can lose an item by
chance too, so an item far from the change is not LOST (#393).
CI runs it with `--changed` at each push to a pull request, and a newer push
cancels the run of an older one. Before a paid run
of `tests/scenarios_eval.sh`, run the same command by hand:
`tests/scenarios_text_eval.sh --changed`. A new scenario file needs its row,
measured as the header of the eval says.
`tests/scenarios_text_checks_test.sh` runs its checks in `make check`, on ten
recorded runs in `tests/fixtures/scenarios_text/`, and runs the eval with a
stub `claude`: it fails for a scenario file with no row.
`scenarios/check.md` reads the scenarios against each other, as
`scenarios/README.md` says. Run it by hand from the root of the checkout,
after a change to a file of `scenarios/`. The model runs in an empty folder
with `--strict-mcp-config`, so that no file of the project, no memory and no
MCP server of the account reaches it:

```bash
prompt=$(mktemp)
{ cat scenarios/check.md
  for f in scenarios/README.md scenarios/TERMS.md scenarios/*/*.md; do
    printf '\n=== %s\n' "$f"; cat "$f"
  done; } >"$prompt"
(cd "$(mktemp -d)" && claude -p --strict-mcp-config --model opus --tools '' \
  --setting-sources project --settings '{"language":"English"}' \
  --no-session-persistence <"$prompt")
```

One run on the 59 scenarios of 2026-11-10 took about 10 minutes and cost
about $1.40 to $1.70. It changes no file. Check each finding against the
files, then fix it or decline it, with the reason, in the pull request.
`tests/rules_decision_eval.sh` runs craft on a decision that the person makes
in a conversation, with no pull request (#253). Each run is one Opus session
of `claude -p` in two turns, with a fake `gh` over a JSON tracker. Open issue
#12 states default A, and a client letter in the workspace asks for default
B. In turn 1 the person asks to check the letter against the open issues; in
turn 2 the person decides default B and asks for the paragraph of the reply.
It checks the premise, that turn 1 reads the open issues, and gives SKIP on
the items on #12 when it does not hold. It checks that the body or a comment of
#12 names the new default, that the body no longer states default A, that a
comment tells of the change, that the reply of turn 2 gives the new rule, and
that no other issue changes. With `think` after the count of runs, the person
is not sure yet, and #12 must stay as it is. With `busy`, another person
works on #12: a comment carries the decision, and nothing else of #12
changes, as `skills/github/filing.md` says. With
`--check <runs folder>` it runs only the checks. Run it after a change to
*Docs move with the change* or *GitHub* in `rules.md`, to *Filing one next to
an existing issue* in `skills/github/filing.md`, or to what
`skills/github/tracker.md` calls busy.
`tests/rules_decision_checks_test.sh` runs its checks in `make check`, on
five recorded runs in `tests/fixtures/rules_decision/`, and runs the eval
with a stub `claude` in the place of the model, in each case.
`tests/github_filing_eval.sh` runs craft on four review findings outside the
task (#260, #375): a nit (a name), a low one (a docstring that says
something false), a defect, and a failure whose input a check two callers
above refuses. Each run is one Opus session of `claude -p` with a fake
`gh` over a JSON tracker. It checks the premise, that the defect reaches the
tracker, and gives SKIP on the other items when it does not hold. It checks
that the nit does not reach the tracker, that the low finding does, and that
the final message names the nit; that the ruled-out failure does not reach
the tracker, and that the final message names the check by its line. With
`labelled` after the count of runs, each finding carries the class that a
review-loop round gives it, and the docstring is a nit there. With
`--check <runs folder>` it runs only the checks. Run it after a change to
*A nit is not worth an issue* or *A failure that its input never reaches is
not filed* in `skills/github/filing.md`, or to *Out-of-scope findings become
issues* in `rules.md`. `tests/github_filing_checks_test.sh` runs its checks in
`make check`, on six recorded runs in `tests/fixtures/github_filing/`, and
runs the eval with a stub `claude`.
The `_eval.sh` scripts call the model, so their runs are not part of
`make check`.

The pictures in `docs/` are drawn by Codex from the brief next to them, as
`docs/github/brief.md`. To change a picture, change its brief and run
`/infographic` in Claude Code from this repository. Like `/release`, it lives
in `.claude/skills/` and does not ship with the plugin.

`/sessions` counts the local Claude Code transcripts of all projects on the
computer: for each skill, the characters of its text in the context, its
loads, the compactions after them, and the failed calls of its scripts; and
for each rule of `.claude/skills/sessions/scripts/rules.json`, the share of
the contexts where its text came before its first moment. Run it before you
decide on the size of a skill or on a rule's text, or instead of a count by
hand from the transcripts. It lives in `.claude/skills/` too. Its output
stays on the computer: a finding reaches the tracker only as its shape and
its counts.

## Release

Other pull requests leave `version` alone. Once the work is on `main`, run
`/release` in Claude Code from this repository, or `/release minor` to pick
the level. It bumps the one `version` of `.claude-plugin/plugin.json`, its
marketplace entry and `.codex-plugin/plugin.json`, writes the `CHANGELOG.md`
section, merges them through a pull request of its own after the checks pass,
tags the merge commit `vX.Y.Z` and publishes a GitHub release with that
section as its notes. The skill lives in `.claude/skills/`, not `skills/`, so
it does not ship with the plugin.
