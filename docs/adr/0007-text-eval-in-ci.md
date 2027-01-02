# 0007 CI runs the text eval on each scenario row whose files a pull request changes

- Status: accepted
- Date: 2026-11-11

## Updates

- 2026-11-11 #324: Consequences, Bad. Was: "nothing makes the merge wait for the job: `main` has no required check, and the merge of `craft:github` reads no check (#309)".
- 2026-11-11 #335: Consequences, Bad. Was: "A LOST item can be noise of the model, though in the measure of the eval's header no item outside the cut lines was LOST at five runs: rerun the job".
- 2026-11-19 #393: Consequences, Bad. Added the two sentences on an item whose line on the base is near the change, and on a change in another paragraph.
- 2026-12-29 #652: Context. Was: "as it asks for the live eval `tests/scenarios_eval.sh`. #281 and #257 changed the files after which it asks for a live run".
- 2026-12-29 #652: Options considered. Was: "as the live eval shows for the line in `CONTRIBUTING.md`".
- 2026-12-29 #652: Decision. Was: "The live eval of the take-in, `tests/scenarios_eval.sh`, stays a run by hand".
- 2026-12-29 #652: Options considered. Added the live eval of the take-in as a run by hand, the choice until this date, with the reason that it left.
- 2026-12-29 #652: Consequences, Bad. Added the three sentences on the take-in with no eval of its own.
- 2026-12-30 #666: Title. Was: "CI runs the text eval on each scenario row whose skill files a pull request changes".
- 2026-12-30 #666: Options considered. Added the choice until this date, no run for a change of a scenario file alone, and the run by hand that the person declined.
- 2026-12-30 #666: Decision. Was: "`--changed` runs each row with a skill file that differs between the merge base with `origin/main` and the tree of the pull request. A change of a scenario file alone runs no row: both sides read the scenario file of the working tree, so its run gives no LOST but noise."
- 2026-12-30 #666: Consequences, Good. Was: "A pull request that changes no skill file of a row costs a runner and no token."
- 2026-12-30 #666: Consequences, Bad. Added the two sentences on `NO LINE` and on the cost of a change of a scenario file alone.
- 2026-12-30 #682: Consequences, Bad. Was: "A renamed file of a row gives the base no line, so no item that it produces can be LOST in that pull request; no file of a row was renamed up to 2026-11-10."
- 2027-01-01 #478: Consequences, Bad. Was: "four of the seven cases of the flows eval start with the take-in of #91, and none has an item on it."
- 2027-01-02 #752: Decision. Was: "The eval of the flows, `tests/flows_eval.sh`, stays a run by hand." Options considered, and Consequences, Bad: added the choice until this date, the declined one, and the price before a release.
- 2027-01-02 #756: Consequences, Bad. Was: "six of the twelve cases of the flows eval start with the take-in of #91".
- 2027-01-02 #755: Consequences, Bad. Was: "six of the thirteen cases of the flows eval start with the take-in of #91, and only `worktree` has an item on it, for the place of the work."
- 2027-01-02 #753: Consequences, Bad. Was: "of the cases of the flows eval that start with the take-in of #91, only `worktree` has an item on it, for the place of the work. A run that skips a step which the text still states is then found only in a real session".

## Context

ADR 0003 left one gap: a change of a flow edits two texts, the skill and its
scenario, and only the review ties them. `tests/scenarios_text_eval.sh` (#243,
#294) closes the gap in one direction: it reads the skill's files against the
scenario file of each row, and gives LOST for an item that a change of the
skill drops. But it calls the model, so `make check` runs only its checks on
recorded runs (I-7), and `CONTRIBUTING.md` asks a person to run it, as it
asked for the live eval of the take-in, `tests/scenarios_eval.sh`. #281 and
#257 changed the files after which it asked for a live run, and neither
records one (#307). Since #288
added the text eval, five merged pull requests changed a file of a row, all
of them scenario files only: #299 to #302 record a run by hand, and #308 does
not.

The counts, for the 63 pull requests merged from 2026-10-27 to 2026-11-10:
27 changed a skill file of a row, 3 to 4 rows each. The `pull_request` runs of
`check.yml` show one push for 57 of the 63, two for 5 and three for 1, as the
review runs before the pull request opens. Ten Haiku sessions, one row, cost a
median of $0.24 at API prices in 13 recorded runs; two of them cost $1.29 and
$1.74. At each push, the rows whose skill files the pull request changes come
to 109 row runs in those 15 days, about $12 to $21 a week.

## Options considered

- A job of `check.yml` that runs the eval with `--changed` at each push to a
  pull request, with a secret, and fails on a LOST item: every pull request
  gets the check, from either host or a person; tokens at each push.
- A Claude Code hook before `gh pr create`: no secret, but a Codex session, a
  person and each push after the pull request opens get no run.
- A line in `.claude/CLAUDE.md` and `AGENTS.md`: no code, but a step that an
  agent can skip, as the live eval of the take-in showed for the line in
  `CONTRIBUTING.md`.
- `anthropics/claude-code-action` with a prompt that runs the eval: the same
  secret, but an agent session on top of the ten runs of a row, with tokens of
  its own and a step that a model can do wrong. The eval needs only the CLI,
  which the `check` job installs too.
- An API key with a cost cap, as #307 names: the same job, but each run is
  paid apart from the subscription that the work already uses.
- The live eval of the take-in, `tests/scenarios_eval.sh`, kept as a run by
  hand next to the job: the choice of this ADR until 2026-12-29. Its last
  whole run was on 2026-11-12, at $67.84 and 25 minutes for three rounds of
  its 36 cases (#321). 11 later commits changed `skills/github/take-in.md`,
  `skills/github/continue.md` or the scripts of the github skill, and no
  pull request records a whole run after it. 22 of its 37 recorded runs
  passed its own checks. It checked 37 of the 231 scenarios. The person
  removed it, and #652 asks for a real run of each scenario file.
- No run for a change of a scenario file alone, as it gives no LOST: the
  choice of this ADR until 2026-12-30. Dropped by the person (#666): a new
  item that no text of a skill gives passed with no sign.
- A run by hand after such a change, and none in CI: no token in CI, but a
  step that an agent can skip. Declined by the person on 2026-12-30 (#666).
- The eval of the flows only by hand: the choice of this ADR until 2027-01-02.
  Dropped by the person (#652): no step asked for a run, and no file said when
  a case had its last one.
- Five cheap cases of it before each release, and the whole set once in 7 days
  or once a month: a broken step could stay in a release for that time.
  Declined by the person on 2027-01-01 (#652).

## Decision

We will run `tests/scenarios_text_eval.sh --changed` in a job of
`.github/workflows/check.yml` at each push to a pull request from this
repository. The job reads the secret `CLAUDE_CODE_OAUTH_TOKEN`, which
`claude setup-token` prints, so the runs count against the subscription of
its owner. It fails when the eval gives a LOST item. `--changed` runs each row
with a file, its scenario file or a skill file, that differs between the
merge base with `origin/main` and the tree of the pull request. Both sides
read the scenario file of the working tree, so a change of it alone gives no
LOST, and such a row runs on the working tree only. The eval prints `NO LINE`
for each other item that most runs on the working tree find in no file of the
row, and the job does not fail on it: some of these items stay so by a
decision (#359, #367). The eval of the flows,
`tests/flows_eval.sh`, stays out of CI: `/release` runs its due cases after
the person's yes, and a person runs it by hand.

## Consequences

Good: a change of a skill that drops what a scenario needs makes its pull
request red, with no step that a person or an agent must remember. A new
scenario file with no row makes it red too, as the eval stops on it. A pull
request that changes no file of a row costs a runner and no token.

Bad: the ruleset of `main` requires the job, and the merge of `craft:github`
waits for the checks of the pull request: a job that fails blocks the merge.
The repository keeps a secret. A token that expires or is missing, or a spent
limit of the subscription, makes the job fail; it prints the reason that the
CLI gives. Each person with write access to the repository can read the
token, with a branch that changes the eval. A pull request from a fork gets no
secret and no check. A row with a LOST item gets a second set of runs, and an
item stays LOST only when both sets lose it. An item is LOST only when the
line that the base gives it is in a paragraph that the change touches, or in
a file that a changed line names (#393). A change in another paragraph that
names no such file can drop an item, and the job stays green. A push runs
every changed row again, also when it changes only a test. A `NO LINE` item
fails nothing, so only a reader of the job's log sees it. From the start of
the job on 2026-11-11 to 2026-12-30, 10 of the 35 commits that changed a
scenario file changed one with no skill file of its row, 23 rows in all: about $0.12 for each, half of
a row with two sides. Since 2026-12-29
no eval runs the scenarios of the take-in one by one: the cases `takein` and
`taken` of the flows eval run five of the 48, and `worktree` has an item on
the place of the work. A run that
skips a step of another one, which the text still states, is then found only
in a real session; the take-in eval found #317 so, in 14 of its 36 cases. #652 asks
for a real run of each scenario file. A release asks the person for the price
of the cases that are due, about $16 in Claude Code for the twelve of
2027-01-01, and it stops when a case fails in two runs.

## Invariants

None. I-7 holds: the job is outside `make test`.

## Confirmation

`tests/scenarios_text_checks_test.sh` checks with a stub `claude` which rows
`--changed` runs. The job itself is review only.
