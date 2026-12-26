# 0025 craft works without superpowers, and after the release that drops it, craft does not support a person who keeps it

- Status: accepted
- Level: project
- Date: 2026-12-19

## Updates

- 2026-12-24 #475: Decision. Was: "craft takes over the steps of superpowers that a measured run needs (ADR 0009): the design (#472), the plan (#473) and the execution of the plan (#475)."
- 2026-12-24 #475: Decision. Was: "*The plan* stays for #473."
- 2026-12-27 #475: Decision. Was: "request of #477 holds the triggers and the removal of each `superpowers:` name."

## Decision

We will make craft do a feature from its design to its merge with no
superpowers. craft takes over the steps of superpowers that a measured run
needs (ADR 0009): the design (#472), and the plan with its execution (#475).
The scenarios come first: five flows run with craft alone, from the draft of
#477 (#627), and new text comes only for an outcome that fails in 3 of 10
runs or more, the plan too. Until the release that drops superpowers, both
plugins are installed, and no new step of craft runs while superpowers is
there: the text of each new step goes into `main` with no trigger, and the draft pull
request of #477 holds the triggers and the removal of each `superpowers:`
name. The review before each pull request (#475) is no new step: it corrects
*Pull requests* of `craft:github`, which sent the agent past
`craft:review-loop`, so it is in `main` at once. After that release, craft does not support a person who keeps
superpowers: no rule of craft names it, and no run checks the two together.

The design step, `skills/product/design.md`: before the first edit of a
feature, the agent writes a design to `docs/craft/specs/`, and readers
check it. The agent then gives the lists *We decided* and *I decided for
you*, and goes on. It does not ask the person to approve the design or to
read it: the person answered the questions of the feature before the
design, and the readers check what was written (#276). `design.md` holds the
readers of a design of craft. #477 removes *The spec* of
`skills/review-loop/spec-and-plan.md`, which reads a design of superpowers,
with the part of its row in `skills/review-loop/SKILL.md` that names the
spec. *The plan* stays for #475. In Codex, the reader of a design is Claude
Code through `claude -p` (ADR 0017).

The design stays, and a plan does not. The design merges with the work, and
holds the decisions of the build that a later reader needs. When the runs
show that craft needs a text for the plan, the plan is a
temporary file on the branch, so that it survives a compaction, and a commit
deletes it after the last task, before the review. A small feature gets no
plan (#475).

The release does not wait on a measurement of a reviewer for each task: #476
is in `Later`. Each flow that #478 lists passes on both hosts, on the
draft of #477, before its merge.

The steps that craft takes over do not all run on the model of the session.
The session writes the design and the plan, and makes each decision. A task
of the build goes to the least powerful model that can do it, as *Model
Selection* of `superpowers:subagent-driven-development` says, with its
floor: a mid-tier model for a task that the plan gives in prose. In Codex,
which has no subagent with a model, #475 decides the way. The build of a
feature, with a plan or with none, ends with `craft:review-loop` (#475).

## Rests on

- The run of 2026-12-18, `tests/design_eval.sh`, 10 runs of each arm on Opus,
  superpowers 7.0.2: after the person's answer, craft alone built the
  feature with no design and no reader in 10 of 10 runs. craft with
  superpowers wrote a design and sent its readers in 6 of 10. Before the
  answer, no run of either arm built: the questions need no new text.
- The runs of 2026-12-19 and 2026-12-20, the same eval with one text of
  `design.md` and its trigger, 10 runs: 10 of 10 wrote the design and sent a reader before the code, and
  none built before the answer. The turn after the answer cost a median of
  $1.65, against $1.09 with no step. Their logs show that the session wrote
  the code in 10 of 10, with no subagent, and that `craft:review-loop` ran
  after the build in 3 of 10.
- Each release of superpowers can move a step that a trigger of craft waits
  on: brainstorming 7.0.2 sends its builder check only for a design that it
  sizes as a project, and #568 had to move the readers of craft to each
  design doc. superpowers 7.1.0 came on 2026-12-12, and no run of craft
  checks it yet.
- A person who keeps superpowers for its other skills, as test-driven
  development or systematic debugging, loses craft's support for them
  together. obra/superpowers had 340,646 stars on 2026-12-19: that cost is
  known and taken.
- The person decided on 2026-12-18, and on the models and the review on
  2026-12-20. On 2026-12-24 the person said that the design is kept and that
  the plan is not needed after its execution, and took #476 off the way to
  the release. The known risk with no reviewer for each task: a
  defect of an early task shows only in the final review.

## Revisit when

A person other than the author asks, in an issue of craft, to use craft
beside superpowers, twice; or #478 shows craft alone below both plugins on
the last release before the switch.

## Options considered

- Keep the rules for both plugins after the release: each step then needs a
  trigger and a run with each plugin, and each release of superpowers can
  break one, as in #568. Dropped by the person on 2026-12-18.
- A long release branch that collects the new steps: the flows of
  `craft:github` and `craft:review-loop` take the default branch (the
  worktree and the merge base of a review), and `craft:review-loop` had 25
  commits on `main` in the 30 days before. Dropped on 2026-12-18.
- Turn on each new step as it lands: the step of craft then runs beside the
  step of superpowers that it replaces, and the step runs twice. Dropped on
  2026-12-18.
- After the readers of the design, stop for the person's approval, as
  superpowers does: a second stop asks what the person answered before the
  design. In the run, it stopped 6 of 10 runs of the arm with superpowers.
  Dropped on 2026-12-19.

- The plan (#473) and its execution (#475) as two steps, each with its own
  text: one temporary file holds the tasks and the progress, so one text
  covers both. Dropped on 2026-12-24.
- The tasks in the file of the design, with no plan: one document and one
  check, but the design stays and the tasks are of no use after the build.
  Dropped on 2026-12-24.
- The plan kept in the repository beside the design, as superpowers does:
  nobody reads it after the build, and it goes stale. Dropped on 2026-12-24.
- The release waits on the measurement of a reviewer for each task (#476).
  Dropped on 2026-12-24.

## Links

M8 · craft works without Superpowers, #472, #473, #475, #476, #477, #478,
#627, #628, #276, #568, ADR 0009, ADR 0017, `skills/product/design.md`,
`tests/design_eval.sh`
