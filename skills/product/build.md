# The build of a feature

`spec.md` sends you here when its readers are done, and so does the line under
the title of a spec or of a plan on the branch. The build goes from the spec
to the review with no stop, except for a question that only the person can
answer, by *After the readers* of `spec.md`. A decision that the spec lacks
goes into it, also one that you make on the way. After the last task,
`craft:review-loop` starts.

## The test comes first

Write the test of a new behaviour before its code, and run it. It fails
because the behaviour is not there yet, as when it imports a module that does
not exist. Then write the code that makes it pass. When the test fails for
another reason, correct it first. When it passes at once, the behaviour is
there already, or the test does not show it: find out which, and correct such
a test.

This holds for each behaviour that a test can show, also one that comes up on
the way. A document, the text of a skill, a config, a move that changes no
behaviour and the look of a screen need no such test. When a test needs a tool
that the project does not have and its language does not bring, add no tool:
run the new behaviour. What the run showed goes into the spec, under *How we
know it works*. In the tasks below, that run stands for the test.

## Simplify each part

When the tests of a part of the feature and the check of the project pass,
and before the commit of the part, stage each file of the part by its name.
Then send its code once to a subagent, in Claude Code with `model: "sonnet"`.
In a host that starts no subagent, do it yourself. A part that changed no code
needs none. The prompt:

```
You get code that was just written, with its tests, and the tests pass:
<each code file that the part added, and for each older file the names or the
lines in it that the part added or changed>. Read <dir>/simplify.md and do
what it says for this code, and for nothing else in those files.
It belongs to: <path of the spec>, and, with a plan, task <n> of <path of the plan>
The check: <the command of its tests, of the types, of the lint and of the format>
Stage and commit nothing, start no subagent, and file nothing. At the end, say
in at most five lines what you changed.
```

`<dir>` is the folder of this file. `git diff` of the staged files now shows
what the subagent changed in them, and `git status --short -uall` each other
file that it changed or added. Read all of it, and take back a change that
gives another result or deletes what a later part needs. Then run the tests
and the check again, and stage what is left of its work, by name too.

## The tasks

With a plan of this spec on the branch, go on from its first open box, by *Who
builds*. With none, divide what is still to build into tasks. A task is a part
of the feature that a test of its own shows. With three tasks or more, or when
the person asks for a plan, a subagent or another model, write a plan first.
Else build from the spec yourself, and read no further.

## The plan

Write it to `docs/craft/plans/`, under the file name of the spec, and commit
the two before the first task. A new session finds the plan and not this text,
so the plan starts with these lines:

```markdown
# The tasks of `<path of the spec>`

Built by `build.md` of `craft:product`. Go on from the first open box. A
commit after the last task deletes this file.
```

Then each task, in the order of the build:

```markdown
- [ ] **1. <what the task gives>**
  - Level: `<level>`, <the reason in a few words>
  - Files: <each file that it adds or changes>
  - Uses, gives: <the names and the types that it shares with another task>
  - Test: <the input, the result, and the command that runs it>
```

The level comes from the table *The level* of `craft:review-loop`; a task that
changes only documents or the text of a skill, which the table leaves out, is
at `high`, or at `xhigh` when the subject of that row is in it. A builder
that has the spec and the task, and nothing of the conversation, can build the
task. The plan does not repeat the spec, and holds no code.

## Who builds

You choose, for each task. The first of these that holds decides:

1. The person named a way or a model, and the host has it: that one.
2. The host starts no subagent, or the task leaves something open that you
   have to decide on the way: this session.
3. The work is too large for this session, as eight tasks with several files
   each, or the conversation was compacted already: a subagent.
4. Else: this session.

Do not ask the person about the choice or about the plan. Say in one line who
builds the tasks, and why, and go on.

A subagent gets one task, and the next one starts after its commit: the tasks
share one workspace. When rule 1 gives no model, it gets `model: "sonnet"`
in Claude Code, and at `xhigh` no `model`: it then runs on the model of the
session, or on the one that the person set for subagents. The prompt:

```
Build task <n> of <path of the plan>, and nothing else: change no spec and no
plan. First read the spec that the plan names, and the section *The test
comes first* of <path of this file>, which holds for your task. Run the test
of the task and the check of the project. Commit nothing, start no subagent,
and file nothing. When the task and the spec leave open what the feature
does, stop, and ask in your reply. Else reply with the files that you
changed, each command with its result, the first run of the test too, each
decision that you made and the spec lacks, and what you are not sure of.
```

## After each task

1. The reply of a subagent is a claim. Answer its question, or ask the person
   when only the person can answer, and finish what it left. Then run the test
   and the check yourself, and compare `git status --short -uall` with the
   files of the task. After that, put into the spec each decision that it made,
   and what a run showed where no test could. Then do *Simplify each part*
   for this task.
2. Commit the task with its box checked in the plan, one commit for a task.
3. When the task is at `xhigh`, or at `high` and a subagent built it, a reader
   reads that commit before the work goes on: the reader, or the readers,
   that a round of `craft:review-loop` sends to a commit, at the level of the
   task. The first one gets this in its prompt too. When it takes no prompt, do
   this part yourself:

   ```
   Then read task <n> of <path of the plan>, and the spec that the plan
   names. Add a finding for each thing that they ask and the commit does not
   do, or does in another way.
   ```

   Check each finding against the code, and fix the defects in one commit.
   Nobody reads that fix now: the review after the last task reads the whole
   branch, and this read does not take its place.

After the last task, delete the plan in a commit of its own, before the
review.
