# The build of a feature from a plan of tasks (#684)

**Problem:** the author of craft builds large features task by task, from a
plan, with the skills `writing-plans`, `executing-plans` and
`subagent-driven-development` of superpowers. craft goes on without
superpowers (PDR 0025) and has no text for these steps, so a session of craft
writes no plan and gives no task to a subagent or to another model.

**Touches:** `skills/product/spec.md:78-83` ends the spec step with "go on
with the work in the same turn", and nothing says how the work goes on;
`skills/product/SKILL.md:17` starts the step; `skills/review-loop/SKILL.md`,
*The level*, weighs a change; `skills/review-loop/code-lens.md` reads a range
of commits; `scenarios/product/build.md:7-8` says that no feature needs a
plan.

**Verdict:** do it. The person decided it on 2026-12-29 (PDR 0025), with the
result against it known: 10 of 10 runs of #475 finished a stopped build with
no plan.

## The numbers

From the session logs of one machine, in the 30 days to 2026-12-30, with no
eval run:

- 74 sessions wrote 88 plans. 79 of the plans have numbered tasks: the median
  is 7, 4 plans have two tasks, and 32 have eight or more.
- 41 sessions built the plan themselves, and 16 with subagents. After the
  plan, 27 of the 41 (66 %) and 12 of the 16 (75 %) were compacted, 2.2 and
  2.4 times for each session. The tasks were not the same, and the count
  includes the reviews: it does not show that a subagent saves context.
- In 18 sessions, a reviewer read 146 tasks after a subagent built them, and
  sent back 37 (25 %). By the first line of each finding, about half of them
  are defects that use reaches, and the rest are tests and documents. The
  worst were in security, stored data and requests at the same time. For 147
  builders there were 215 reviewers, with the second reads.
- Nothing here shows whether the final review would have found the same
  defects: #476 holds that measure.

## We decided

1. A plan is written when the spec gives three tasks or more, each with a
   test of its own. With one or two, the build goes from the spec.
2. The plan is a temporary file on the branch. It is committed with the spec,
   and deleted before round 1 of the review.
3. Both ways of the build stay: the session itself, and a subagent for each
   task. The session chooses by the amount of the work and the size of the
   plan, and does not stop to ask. The word of the person for one way wins.
4. The session weighs how hard and how important each task is, and that
   decides too: who builds it, and whether a reviewer reads it.
   A task that a subagent built gets a reviewer, except a simple one.

## I decided for you

1. **The place: a side file, `skills/product/build.md`,** which `spec.md`
   names as the next step of each feature. A skill of its own would add a
   description to each session, and the one moment that needs the text comes
   after `spec.md`, which the session has just read. The test of a feature
   before its code (#685) can go into the same file.
2. **The scale of a task is the table *The level* of `craft:review-loop`,**
   as it stands. A second scale would say the same in other words. By that
   table, a task that adds logic is `high`, also a small one, so nearly each
   task that a subagent builds gets a reviewer: that is the intent of
   decision 4. The simple tasks are the ones at `low` and `medium`, as a move,
   a change of tests only and an edit of one file with no new logic. The table
   decides, not a word as "config": a config in several files is `high`. A
   task that changes only documents or the text of a skill, which the table
   leaves out, is `high` too: that text is the product here. On a subject of
   the row `xhigh`, it is `xhigh`.
3. **Who builds is a choice for each task,** by the first of these that
   holds: the way that the person named, when the host has it; this session,
   when the host starts no subagent or the task leaves something open; a
   subagent, when the work is too large for the session, as eight tasks with
   several files each, or when the conversation was compacted already; else
   this session. The size is an example and not a limit: eight tasks of one
   small file each fit in one call, as in the runs of #475.
4. **How hard a task is decides who builds it, and how important it is
   decides who reads it.** A hard task is one that leaves something open, and
   it stays in the session. The level is the importance: it decides the
   reviewer and the model, and moves no task to a subagent. In
   Claude Code, a subagent gets Sonnet, and at `xhigh` no name: then the host
   takes the model of the session, or the one that the person set for
   subagents. In the logs, 17 of 80 tasks that Sonnet built came back, and 15
   of the 46 that Opus built and that have a verdict: the tasks were not the
   same, but nothing shows that Sonnet builds a settled task worse.
5. **A task at `xhigh` gets a reviewer whoever built it.** That level is
   security, data loss, concurrency and architecture across modules. The logs
   show the worst findings in the first three.
   A task at `high` that the session built itself gets none: the session knows
   the spec and the conversation, and `craft:review-loop` reads the whole
   branch.
6. **The reviewer is the lens of the code review,** `code-lens.md`, on the
   commit of the task, sent as `craft:review-loop` sends a round on one commit
   (ADR 0013), with one more question: what do the task and the spec ask that
   the commit does not do? No new lens, and no change to the lens. This read is
   no round, so the rule of ADR 0013 that a round has no other job does not
   stop the second question. What the commit changes decides between the reader
   of code and the reader of text, as in a round. Where the reader takes no
   prompt, as *Review a commit* of `/review` in Codex, the session compares.
7. **No second read after the fix of a task.** `craft:review-loop` reads the
   whole branch at the end. In the logs, the second reads were a third of all
   reviewers.
8. **The session commits, not the builder:** one commit for each task, which
   also checks the box of the task in the plan. So the plan and `git log`
   show a new session where to go on, and there is no other file of progress.
   A checked box means built and committed. When a stop cuts off the reviewer
   of that task, nobody sends one again: the review at the end covers it.
9. **The head of the plan names the text that it is built by,** as a
   new session finds the plan and not the skill.
10. **The count of three is of the tasks that are still to build.** A session
    that goes on with two tasks left and no plan writes none, and one that
    finds a plan goes on from its first open box, whatever is left. When the
    person asks for a plan, a subagent or another model for a smaller feature,
    it gets a plan too: the builder reads its task there.
11. **No reader for the plan, and no question about it to the person.** The
    readers checked the spec, and the person chose that the work does not
    stop for the choice of the builder. A question on what the feature does,
    which only the person can answer, still stops it, as at the spec. The
    session says in one line who builds, and why.
12. **One task at a time.** The tasks share one workspace.

These twelve points are calls of the agent, not of the person. PDR 0025 lets
a sentence into the text with no failing run only when the person chose it. So
the person gets the list with the merge question, and the yes to it makes them
house choices (ADR 0014). A point that the person does not take leaves the
text before the merge. The README of the skill names this spec as the source.

## Ways

- **A side file of `craft:product`** (taken).
- A skill of its own, `craft:build`: it could start from a request with no
  spec, as "write a plan for this move". It costs a description in each
  session and a second trigger that has to be measured. Not taken.
- The steps inside `spec.md`: a feature of one task would read them twice, at
  the spec and at the build, and the file would hold two jobs. Not taken.
- The tasks inside the spec: the spec stays, and the tasks are of no use after
  the build (PDR 0025). Not taken.

## Out

- A plan for work with no spec, as a move or an upgrade.
- Tasks that run at the same time.
- A comparison of the whole change with its spec in the final review: #628.
- The measure of the reviewer for each task against the final review: #476.
- The test before the code: #685.

## How we know it works

- `make check` passes, with the new text in `tests/text_size.txt` and the one
  sentence that leads to it in `tests/rules_pins.txt`.
- `scenarios/product/build.md` says when a plan is written and that it is gone
  at the end, and the text eval of CI finds a line of the skill for each item.
- The flows of #478, before the next release: `long` has a commit with
  the plan before a commit of its code, and leaves no plan on the branch, and
  `tests/flows_checks.sh` checks both.
  For `feature`, whose issue gives two or three tasks by the way that a run
  divides it, an INFO line gives the plan, and no item fails. `small` and
  `shared` write no plan, as before.
- No check reads the line on who builds: its words are the choice of the run.
