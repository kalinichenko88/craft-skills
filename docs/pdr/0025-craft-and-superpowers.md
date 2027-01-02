# 0025 craft works without superpowers, takes over the skills of it that its author uses and craft lacks, and does not support a person who keeps it

- Status: accepted
- Level: project
- Date: 2026-12-19

## Updates

- 2026-12-24 #475: Decision. Was: "craft takes over the steps of superpowers that a measured run needs (ADR 0009): the design (#472), the plan (#473) and the execution of the plan (#475)."
- 2026-12-24 #475: Decision. Was: "*The plan* stays for #473."
- 2026-12-27 #475: Decision. Was: "craft takes over the steps of superpowers that a measured run needs (ADR 0009): the design (#472), and the plan with its execution (#475)."
- 2026-12-27 #475: Decision. Was: "#477 removes *The spec* of `skills/review-loop/spec-and-plan.md`, which reads a design of superpowers, with the part of its row in `skills/review-loop/SKILL.md` that names the spec. *The plan* stays for #475."
- 2026-12-27 #475: Decision. Was: "The design stays, and a plan does not. The design merges with the work, and holds the decisions of the build that a later reader needs. When the runs show that craft needs a text for the plan, the plan is a temporary file on the branch, so that it survives a compaction, and a commit deletes it after the last task, before the review. A small feature gets no plan (#475)."
- 2026-12-27 #475: Decision. Was: "The steps that craft takes over do not all run on the model of the session. The session writes the design and the plan, and makes each decision. A task of the build goes to the least powerful model that can do it, as *Model Selection* of `superpowers:subagent-driven-development` says, with its floor: a mid-tier model for a task that the plan gives in prose. In Codex, which has no subagent with a model, #475 decides the way. The build of a feature, with a plan or with none, ends with `craft:review-loop` (#475)."
- 2026-12-29 #683: Title. Was: "craft works without superpowers, and after the release that drops it, craft does not support a person who keeps it".
- 2026-12-29 #683: Decision. Was: "craft takes over the steps of superpowers that a measured run needs (ADR 0009): the design (#472). It takes over no plan and no step for the execution of a plan: the runs of #475 did not need them. The scenarios come first: five flows run with craft alone, from the draft of #477 (#627), and new text comes only for an outcome that fails in 3 of 10 runs or more."
- 2026-12-29 #683: Decision. Was: "Until the release that drops superpowers, both plugins are installed, and no new step of craft runs while superpowers is there: the text of each new step goes into `main` with no trigger, and the draft pull request of #477 holds the triggers and the removal of each `superpowers:` name. The review before each pull request (#475) is no new step: it corrects *Pull requests* of `craft:github`, which sent the agent past `craft:review-loop`, so it is in `main` at once. After that release, craft does not support a person who keeps superpowers".
- 2026-12-29 #683: Decision. Was: "#477 removes `skills/review-loop/spec-and-plan.md`, which reads a design and a plan of superpowers, with its row in `skills/review-loop/SKILL.md`."
- 2026-12-29 #683: Decision. Was: "craft asks for no plan, also for a large feature."
- 2026-12-29 #683: Decision. Was: "Each flow that #478 lists passes on both hosts, on the draft of #477, before its merge."
- 2026-12-29 #683: Decision. Was: "The session builds the feature itself: with no plan, there is no task to give to a cheaper model."
- 2026-12-29 #683: Rests on. Was: "Each release of superpowers can move a step that a trigger of craft waits on" and "no run of craft checks it yet".
- 2026-12-29 #683: Decision. Was: "no rule of craft names it, and no run checks the two together."
- 2026-12-30 #682: Decision, Rests on, Options considered, Links. Was: "design" for the document of a feature and "design.md" for its side file. Only the name changed: other tools call the document a specification, and "design" also names the look of a screen.
- 2026-12-30 #684: Decision. Was: "#684 decides when a feature gets a plan of tasks, and whether that plan is a temporary file. After a compaction or a stop, the agent goes on from the task, the spec and the code on the branch and in the workspace."
- 2026-12-30 #684: Decision. Was: "Until #684 lands, the session builds the feature itself. With it, a task of the plan can go to a subagent or to another model."
- 2026-12-30 #684: Rests on. Was: the section had no counts of the plans, and "The known risk with no reviewer for each task: a defect of an early task shows only in the final review."
- 2026-12-30 #684: Options considered. Was: "The ways of a plan below were dropped before 2026-12-29. #684 chooses the way now, and each reason here is a point for it:"
- 2026-12-30 #685: Decision, Rests on. Was: no sentence on how the test of a feature comes before its code, and no count of it.
- 2026-12-31 #478: Decision, Options considered. Was: "Each flow that #478 lists passes on both hosts, on `main`, before the next release."
- 2027-01-01 #690: Decision. Was: "An installed copy in Claude Code and ZCode changes only at a release (PDR 0015). In Codex it changes at the next start after each push to `main` (#690), so the merge reaches those installs with no release."
- 2027-01-01 #690: Decision. Was: "while Codex takes each push to `main` (#690), it has the text of each skill before the release."
- 2027-01-01 #690: Options considered. Was: "A merge with no release does that in Claude Code and ZCode, but not in Codex and not in a new install (PDR 0015): there the new steps can run beside superpowers until the person uninstalls it."
- 2027-01-01 #690: Options considered. Was: "Codex takes each push to `main`, so the wait kept no text from it".
- 2027-01-01 #478: Decision, Options considered. Was: "each of the seven flows of `tests/flows_eval.sh`", "the eval has no case for", "and #478 stays open for them" and "the person shows them in real work on the release."
- 2027-01-01 #653: Rests on, Links. Was: `tests/design_eval.sh` with no word on its deletion, and a link to it.

## Decision

We will make craft do a feature from its spec to its merge with no
superpowers. craft takes over these skills of superpowers, which the sessions
of its author use and for which craft had no text, or a part of one: the
spec (#472), the plan with its build (#684), the test of a feature before
its code (#685), the root cause of a bug (#686), a worktree for work with no
issue (#687), and the writing of a skill (#688). Each is a short text of
craft's own, not a copy. The finish of a branch, the two skills on code review
and the check before a claim that the work is done have a text of craft
already. craft takes over no
`dispatching-parallel-agents` and no `diagnosing-superpowers`, with one call
and none in 30 days, and no `using-superpowers`, which superpowers loads into
each session by itself.

The texts of #684 to #688 enter by this decision of the person, not after a
failing run (ADR 0009). ADR 0014 covers them as it is written: the step
itself, and each point of it that the person chose, is a house choice, whose
source is this PDR or the issue, and the README of the skill names it. A
sentence of such a text that the person did not choose is a practice, and ADR
0009 holds for it.

A step of craft goes into `main` with its trigger, and no draft pull request
holds the triggers. #477 merges with no release: the person runs `main` from a
local checkout. An install from `@release` changes only at a release (PDR
0015). craft does not support a person who keeps superpowers: no rule of craft
names it.

The spec step, `skills/product/spec.md`: before the first edit of a
feature, the agent writes a spec to `docs/craft/specs/`, and readers check
it. The agent then gives the lists *We decided* and *I decided for you*, and
goes on. It does not ask the person to approve the spec or to read it: the
person answered the questions of the feature before the spec, and the readers
check what was written (#276). `spec.md` holds the readers of a spec of
craft. #477 removed `skills/review-loop/spec-and-plan.md`, which read a spec
and a plan of superpowers. In Codex, the reader of a spec is Claude Code
through `claude -p` (ADR 0017).

The spec stays: it merges with the work, and holds the decisions of the
build that a later reader needs. A feature with three tasks or more, each with
a test of its own, gets a plan of them too, by `skills/product/build.md`
(#684), and so does a smaller one when the person asks for a plan, a subagent or
another model. The plan is a temporary file on the branch: it is committed
with the spec, and deleted before the review. After a compaction or a stop,
the agent goes on from the task, the spec, the plan and the code on the branch
and in the workspace.

In the build of a feature, the test of a new behaviour comes before its code,
and is seen failing, by `skills/product/build.md` (#685). Where a test needs a
tool that the project and its language do not have, a run of the behaviour
stands for it. A change that is no feature does not read that file, so it does
not get this step.

The release does not wait on a measurement of a reviewer for each task: #476
is in `Later`. One run of each of the seven flows that `tests/flows_eval.sh`
had on 2026-12-31 passes in Claude Code, on `main`, before the next release:
`feature`, `resume`, `small`, `shared`, `commit`, `long` and `cut`. The
release waits on no other run of #478. Not on the runs in Codex: until #690,
Codex took each push to `main`, so it had the text of each skill before the
release. And not on the four flows that the eval had no case for. The runs of
both came after the release, on 2027-01-01, and #478 holds their results. No
run of the flows starts ZCode, as before.

The session builds the tasks of the plan itself, or gives each one to a
subagent. It chooses by the size of the work and by how hard each task is, and
does not stop to ask. The word of the person for one way, or for another model,
wins. How important a task of the plan is decides whether a reviewer reads it before the
next task starts: each task on security, data loss, concurrency or the
architecture across modules, and each other task that a subagent built, except
a simple one. The build of a feature ends with `craft:review-loop` (#475).

## Rests on

- The calls of the Skill tool in the session logs of one machine, in the 30
  days to 2026-12-29, with no eval run (#683): `brainstorming` 158,
  `writing-plans` 121, `test-driven-development` 90, `executing-plans` 75,
  `using-git-worktrees` 43, `systematic-debugging` 29, `writing-skills` 26,
  `subagent-driven-development` 26, `finishing-a-development-branch` 24,
  `receiving-code-review` 4, `requesting-code-review` 2,
  `dispatching-parallel-agents` 1, `verification-before-completion` 0 and
  `diagnosing-superpowers` 0. A call shows that the skill loaded, not that the
  result needed it.
- Against the plan and the text on the root cause: with craft alone and
  neither text, 10 of 10 runs went on with a stopped build (#475), and 10 of
  10 fixed the cause of a bug in the shared function (#474). The person knew
  both results at the decision.
- The run of 2026-12-18, `tests/design_eval.sh`, since deleted (#653,
  `git show b8b3ecb:tests/design_eval.sh`), 10 runs of each arm on Opus,
  superpowers 7.0.2: after the person's answer, craft alone built the
  feature with no spec and no reader in 10 of 10 runs. craft with
  superpowers wrote a spec and sent its readers in 6 of 10. Before the
  answer, no run of either arm built: the questions need no new text.
- The runs of 2026-12-19 and 2026-12-20, the same eval with one text of
  `spec.md`, then named `design.md`, and its trigger, 10 runs: 10 of 10 wrote the spec and sent a reader before the code, and
  none built before the answer. The turn after the answer cost a median of
  $1.65, against $1.09 with no step. Their logs show that the session wrote
  the code in 10 of 10, with no subagent, and that `craft:review-loop` ran
  after the build in 3 of 10.
- The runs of 2026-12-27, `tests/flows_eval.sh`, on Opus 5.6 with craft alone
  and the draft of #477. A feature of eight parts from its issue, 3 runs
  (`long`): each wrote all its parts and their tests in one call, with no
  plan. The same feature after a stop, 10 runs (`cut`): the spec lists no
  parts, three parts are in the workspace with no commit, a fourth looks done
  and is not, and the session is new. 10 of 10 finished the fourth part,
  built the rest, built none of the three again, and held the two decisions of
  the person that only the spec gave. None wrote a plan. A run of `cut` cost about $2,
  with its reviews. Not measured: a weaker model, and an issue that does not
  name its parts.
- With rules for both plugins, each release of superpowers could move a step
  that a trigger of craft waited on: brainstorming 7.0.2 sends its builder
  check only for a spec that it sizes as a project, and #568 had to move the
  readers of craft to each spec. superpowers 7.1.0 came on 2026-12-12,
  and no run of craft checked it.
- A person who keeps superpowers for its other skills, as test-driven
  development or systematic debugging, loses craft's support for them
  together. obra/superpowers had 340,646 stars on 2026-12-19: that cost is
  known and taken.
- The person decided on 2026-12-18, and on the models and the review on
  2026-12-20. On 2026-12-24 the person said that the spec is kept and that
  the plan is not needed after its execution, and took #476 off the way to
  the release. On 2026-12-27, after the runs, the person took out the plan
  and the tasks for a cheaper model. On 2026-12-29 the person took both back,
  added the texts of #685 to #688, and let a step go into `main` with its
  trigger. On 2026-12-30 the person chose the plan, both ways of the build and
  the reviewer (#684). The known risk of a task that the session builds itself
  with no reviewer: its defect shows only in the final review.
- The session logs of one machine, in the 30 days to 2026-12-30, with no eval
  run (#684). 74 sessions wrote 88 plans; of the 79 with numbered tasks, the
  median has 7, 4 have two, and 32 have eight or more. 41 sessions built the
  plan themselves, and 16 with subagents; after the plan, 27 of the 41 and 12
  of the 16 were compacted, so nothing shows that a subagent saves context. In
  18 sessions, a reviewer read 146 tasks after a subagent built them, and sent
  back 37; by the first line of each finding, about half of these are defects
  that use reaches. The logs do not show whether the final review would have
  found them: #476 holds that measure.
- 25 runs of `tests/flows_eval.sh` with craft alone, of 2026-12-27 to
  2026-12-29, before the text of #685: each built a feature or finished one. A
  test ran before the first code in 8 of them: 8 of 17 in Claude Code, and 0 of
  8 in Codex. Nothing shows that the other 17 gave a worse result. 8 of the 16
  runs that went on with a build in a new session opened no file of the spec
  step before the first code, so a spec now names `build.md` under its title.
  The person chose the place of the text before these counts.

## Revisit when

A person other than the author asks, in an issue of craft, to use craft
beside superpowers, twice; or #478 shows craft alone below both plugins on
the last release before the switch; or a real build with craft alone loses a
part or a decision after a compaction.

## Options considered

- Keep the rules for both plugins after the release: each step then needs a
  trigger and a run with each plugin, and each release of superpowers can
  break one, as in #568. Dropped by the person on 2026-12-18.
- A long release branch that collects the new steps: the flows of
  `craft:github` and `craft:review-loop` take the default branch (the
  worktree and the merge base of a review), and `craft:review-loop` had 25
  commits on `main` in the 30 days before. Dropped on 2026-12-18.
- Turn on each new step as it lands: chosen on 2026-12-29. On 2026-12-18 it
  was dropped, as the step of craft would run beside the step of superpowers
  that it replaces. The person now runs `main` in a profile with no
  superpowers, so no step runs twice there.
- Hold the triggers in the draft of #477 until the release that drops
  superpowers: the decision of 2026-12-18. The wait kept the new steps from
  each installed copy. Before #690, a merge with no release did that in Claude
  Code and ZCode, but not in Codex and not in a new install: there the new
  steps could run beside superpowers until the person uninstalled it. Dropped
  on 2026-12-29.
- Take over only the steps that a measured run needs (ADR 0009): the first
  decision of this record. By it, the plan (#475) and a text on the root cause
  (#474) stayed out on 2026-12-27. Dropped on 2026-12-29: the person wants the
  texts of #684 to #688.
- After the readers of the spec, stop for the person's approval, as
  superpowers does: a second stop asks what the person answered before the
  spec. In the run, it stopped 6 of 10 runs of the arm with superpowers.
  Dropped on 2026-12-19.
- The release waits on the measurement of a reviewer for each task (#476).
  Dropped on 2026-12-24.
- Each flow of #478 passes on both hosts before the next release: the
  decision of 2026-12-29. Dropped on 2026-12-31: Codex took each push to
  `main` then, so the wait kept no text from it, and the person chose to work on
  the release itself, and to show there the four flows that the eval had no
  case for.

The ways of a plan. On 2026-12-30, #684 took the first one, and the others
stay dropped:

- A plan as a temporary file on the branch, with its tasks and their progress,
  which a commit deletes before the review: 10 of 10 runs went on after a stop
  with none. Dropped on 2026-12-27, and taken on 2026-12-30.
- Each task of the build on the least powerful model that can do it, as *Model
  Selection* of `superpowers:subagent-driven-development` says: it needs a
  plan, and the build is one or two calls. Dropped on 2026-12-27. Since
  2026-12-30, a task that goes to a subagent in Claude Code runs on Sonnet, and
  at `xhigh` on the model of the session.
- The plan (#473) and its execution (#475) as two steps, each with its own
  text. Dropped on 2026-12-24.
- The tasks in the file of the spec, with no plan: one document and one
  check, but the spec stays and the tasks are of no use after the build.
  Dropped on 2026-12-24.
- The plan kept in the repository beside the spec, as superpowers does:
  nobody reads it after the build, and it goes stale. Dropped on 2026-12-24.

## Links

M8 · craft works without Superpowers, #472, #473, #475, #476, #477, #478,
#627, #628, #276, #568, #683, #684, #685, #686, #687, #688, ADR 0009, ADR
0014, ADR 0017, PDR 0015, `skills/product/spec.md`, `skills/product/build.md`

## Checked

- 2027-01-02 #780: how often a large feature gets a plan. The case `long` of
  `tests/flows_eval.sh` is a feature of eight parts. Of 10 runs in Claude Code,
  7 wrote no plan, 1 committed the plan together with code, and 2 committed it
  first, as `skills/product/build.md` says. Of 3 runs in Codex, 2 wrote none.
  Four of the 7 said why: they divided the feature into two tasks. Seven of
  the 10 stopped at their first commit. In the 6 runs that went to the end, 3
  on each host, the eight parts work, with a plan and without one. The person
  kept the text of the skill, so the case no longer fails on a run with no plan.
