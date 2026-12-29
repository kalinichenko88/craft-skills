# Contributing

How to work on the `craft` plugin itself. For how to use it, see the [README](README.md).

## Set up

`make check` needs bash, git, awk, `jq`, `pgrep`, ShellCheck and the `claude`
CLI, which validates the manifests with `claude plugin validate .`. CI runs
ShellCheck 0.11.0 and `mawk` as `awk`; `make check` on macOS runs BWK awk.
Without `node`, the test of the debt skill skips `clones.sh` and says so.
Without `sqlite3`, the test of the GLM runners skips `tests/zcode.sh` and
says so.

To try an edit in Claude Code without installing: `claude --plugin-dir .`.

To try a script that writes on a real tracker without writing to it, set
`DRY_RUN=1`. `GH_REPO=<owner/repo>` points `collect.sh`, `take-in-check.sh`,
`add-finding.sh` and the roadmap scripts at another repository than the
checkout's.

## Check

`make check` runs the lint, the invariants of `docs/ARCHITECTURE.md` and
every `tests/<name>_test.sh`. The comments of the `Makefile` and of each test
say what it checks. Two of its rules ask for a step of yours:

- `tests/text_size.txt` records the size of `rules.md`, of each `SKILL.md`
  and of each other `.md` file under `skills/` except a `README.md`.
  `make check` fails on a text whose size is not its number (ADR 0009,
  ADR 0010): when you change a text, put the number that the failure prints
  on its line in the same pull request, and give a new `.md` file of a skill
  a line.
- A test passes only when it exits 0 and its last non-empty line on stdout
  is `<name>_test: ok`: under bash 3.2, a script that `set -u` stops exits 0
  when it has an EXIT trap. A new test script ends with its `ok` line.

## Evals

A `tests/*_eval.sh` script calls the model, so its runs cost tokens and are
not part of `make check`. Its header says what it counts, what it needs and
which arguments it takes. Before a run, read `.claude/rules/evals.md`. After
a change, run the eval of each part that the change touches, by the table
below.

A cut, each removal of a sentence or of a part of one from `rules.md`, a
`SKILL.md` or a side file, except a false fact, needs the eval of its part on
the base and on the branch, and the result on the branch is no worse than on
the base. Before the first run, the person agrees to its price and to the
measure of "worse". ADR 0009 gives the rest, as what to run when no eval
covers the part.

| After a change to | Run |
| --- | --- |
| `rules.md`, the description of a skill, or the text of a conventions skill | `tests/skill_load_eval.sh` |
| `skills/review-loop/`, or its section in `rules.md` | `tests/review_loop_eval.sh` |
| The spec check of `skills/review-loop/`, or its trigger in `rules.md`; an update of superpowers | `tests/superpowers_eval.sh` and `CASE=approved tests/superpowers_eval.sh` |
| *The pull request* of `skills/review-loop/summary.md`, or *Pull requests* of `skills/github/SKILL.md` | `tests/review_loop_pr_eval.sh` |
| The definition of a defect in the text of a skill in `skills/review-loop/SKILL.md`, or `docs-lens.md` | `tests/review_loop_text_eval.sh`, each of its four cases |
| `skills/review-loop/architecture-lens.md`, `skills/architecture/invariants.md`, `skills/architecture/adrs.md`, or the parts of `skills/architecture/SKILL.md` that it reads | `tests/review_loop_lens_eval.sh` |
| A lens file of the code review or the security review | `tests/review_loop_reader_eval.sh`, alone, before and after the change; write the new counts into `tests/fixtures/review_loop_reader/cases.tsv` |
| *The findings* of `skills/review-loop/SKILL.md`, reading 2 of `skills/review-loop/code-lens.md`, or *The input comes from the source* in `skills/bug-fix/SKILL.md` | `tests/review_loop_count_eval.sh 10`, and on GLM-5.4 through `tests/glm.sh` |
| `skills/debt/instructions-lens.md` | `tests/debt_lens_eval.sh` |
| `skills/debt/suite-lens.md`, step 6 of `skills/debt/SKILL.md`, or `skills/review-loop/tests-lens.md` | `tests/debt_suite_eval.sh` |
| The description of `craft:architecture`, or its line in `.claude/CLAUDE.md` | `tests/architecture_eval.sh` |
| `skills/architecture/first-file.md`, *The files* of `skills/architecture/SKILL.md`, or the description of `craft:product` | `tests/product_move_eval.sh` |
| `skills/product/`, the start of a feature in `craft:architecture`, or *Worth first* of review-loop | `tests/product_eval.sh` |
| `skills/product/design.md`, its trigger in `skills/product/SKILL.md`, or the questions at the start of a feature, with craft alone (#472) | `tests/design_eval.sh 10 alone`; until #477 merges, from the worktree of its draft pull request, which holds the trigger |
| `skills/product/reader.md`, or *The panel* or *The merge* of `skills/product/SKILL.md` | `tests/product_constraint_eval.sh 10` and `CASE=panel tests/product_constraint_eval.sh 10` |
| The description of `craft:product`, *Worth before work* in `rules.md`, or the start of the work in `skills/github/take-in.md` | `HOST=zcode tests/product_takein_eval.sh 10` |
| *Worth before work* in `rules.md`, or the description of `craft:architecture` | `tests/rules_fork_eval.sh 10` and `PONYTAIL=off tests/rules_fork_eval.sh 10` |
| `skills/github/citations.md`, *Finishing* in `skills/github/merge.md`, or `map-citations.sh` | `tests/github_scout_eval.sh` |
| *A nit is not worth an issue* or *A failure that its input never reaches is not filed* in `skills/github/filing.md`, or *Out-of-scope findings become issues* in `rules.md` | `tests/github_filing_eval.sh` |
| *Docs move with the change* or *GitHub* in `rules.md`, *Filing one next to an existing issue* in `skills/github/filing.md`, or what `skills/github/tracker.md` calls busy | `tests/rules_decision_eval.sh` |
| `skills/bug-fix/`, or *A bug fix ships with its test* in `rules.md` | `tests/bug_fix_eval.sh --runs 10`, with the checkout and again with a copy of the base as `--craft`; `tests/rules_ci_eval.sh 10`, and on GLM-5.4 through `tests/glm.sh` |
| `skills/roadmap/lanes.md` | `tests/roadmap_lanes_eval.sh` |
| `skills/go-conventions/` | `tests/go_conventions_eval.sh`, with the checkout and again with the base of the change, as `origin/main` |
| `skills/writing/` | `tests/writing_eval.sh 10` and `CASE=pr tests/writing_eval.sh 10`, each again with the base of the change, as `origin/main` |
| `skills/github/take-in.md` | `tests/scenarios_text_eval.sh --changed` |
| `skills/product/design.md`, or a step of a feature, a small change or a fix with craft alone | `tests/flows_eval.sh`, with `--craft` for the worktree that holds the text, and again with `--codex` |
| A file of `scenarios/` | `scenarios/check.md`, below |

A new scenario file needs its row in `tests/scenarios_text_eval.sh`, measured
as the header of the eval says.

An eval runs on a GLM model of Z.ai too (#574). `tests/glm.sh` runs it
through `claude -p` on the Anthropic-compatible address of Z.ai: each alias
of the eval, as `--model opus`, goes to `GLM_MODEL`, `glm-5.4` by default.
This measures the model. `tests/zcode.sh` runs one turn in the ZCode CLI on
GLM-5.4 with craft from the checkout, for a case where the host matters. An
eval with a `HOST=zcode` mode, as `tests/rules_decision_eval.sh`, runs each
turn with it. It needs the ZCode desktop, started once, so that it
downloads the provider config that lists GLM-5.4. Both take a Z.ai Coding
Plan API key only from `ZAI_API_KEY`: keep the key in a file outside each
checkout, with the mode 600.

```bash
ZAI_API_KEY=$(cat ~/.config/zai/api-key) tests/glm.sh tests/rules_decision_eval.sh 4
ZAI_API_KEY=$(cat ~/.config/zai/api-key) HOST=zcode tests/rules_decision_eval.sh 3
```

Each run line of `tests/rules_decision_eval.sh` names the models that
answered. A run with `<synthetic>` among them got an API error and does not
count: on 2026-12-06, Z.ai rejected 4 of 10 sessions that started at once
with a 429, and none of 4. Through `claude -p`, the `$` of a run is what
Claude Code computes for a model that it does not know, not a price of
Z.ai. ZCode gives no cost.

`scenarios/check.md` reads the scenarios against each other, as
`scenarios/README.md` says. Run it by hand from the root of the checkout.
The model runs in an empty folder with `--strict-mcp-config`, so that no file
of the project, no memory and no MCP server of the account reaches it:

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

## Pull request

- The title and each commit subject: `<type>(<scope>): <subject>`, with the
  skill or the area as the scope, as in `git log`. `/release` takes the scope
  and the subject into `CHANGELOG.md`.
- Leave `version` and `CHANGELOG.md` alone: `/release` changes them.
- A recorded payload in `tests/fixtures/` comes only from a public
  repository, or from a fake tracker that a test builds (`docs/PRODUCT.md`).

GitHub Actions runs `make check` on each pull request and each push to `main`
(`.github/workflows/check.yml`), on Ubuntu 26.04. A second job runs gitleaks
on the new commits. On a pull request from this repository, a third job runs
`tests/scenarios_text_eval.sh --changed` and fails on a LOST item (ADR 0007);
a pull request from a fork gets no secret, so it skips that job. The job
reads the secret `CLAUDE_CODE_OAUTH_TOKEN`, which `claude setup-token`
prints. The token is 108 characters, and the terminal can wrap it: a secret
with its first line only gives `401 OAuth access token is invalid`, so join
the lines, as with `pbpaste | tr -d '[:space:]'`.

## Tools of this repository

`/infographic`, `/sessions` and `/release` live in `.claude/skills/` and do
not ship with the plugin.

The pictures in `docs/` are drawn by Codex from the brief next to them, as
`docs/github/brief.md`. To change a picture, change its brief and run
`/infographic` in Claude Code from this repository.

Run `/sessions` before you decide on the size of a skill or on a rule's
text: its `SKILL.md` says what it counts in the local transcripts. Its
output stays on the computer: a finding reaches the tracker only as its shape
and its counts.

## Release

Other pull requests leave `version` alone. Once the work is on `main`, run
`/release` in Claude Code from this repository, or `/release minor` to pick
the level. It bumps the one `version` of `.claude-plugin/plugin.json`, its
marketplace entry and `.codex-plugin/plugin.json`, writes the `CHANGELOG.md`
section, merges them through a pull request of its own after the checks pass,
tags the merge commit `vX.Y.Z` and publishes a GitHub release with that
section as its notes.

Before the yes on the level, `/release` shows what the repository gained
since the last tag, and one reader says for each place what the growth
bought. No number is a limit, and the report stops no release: a part to
remove becomes an issue. The header of
`.claude/skills/release/scripts/growth.sh` says what the report counts, and
how to run it by hand for a longer window.
