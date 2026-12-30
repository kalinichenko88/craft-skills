# The build of a feature

`spec.md` sends you here when its readers are done. The build goes from the
spec to the review with no stop: the person has decided what the feature does,
and you decide how the work runs. `<dir>` is the directory of this file.

## The tasks

Divide what is still to build into tasks. A task is a part of the feature that
a test of its own shows. With one or two tasks, build from the spec: the rest
of this file is for three or more, and for a plan that the person asks for.

Write the plan to `docs/craft/plans/`, under the file name of the spec, and
commit the two together. A new session finds the plan and not this text, so
the plan starts with these lines:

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

The level comes from the table *The level* of `craft:review-loop`. A builder
that has the spec and the task, and nothing of the conversation, can build the
task. So a decision that neither of them holds goes into the spec, also one
that you make during the build. The plan does not repeat the spec, and holds
no code.

## Who builds

You choose, for each task. The first of these that holds decides:

1. The person named a way or a model: that one.
2. The host starts no subagent, or the task leaves something open that you
   have to decide on the way: this session.
3. The work is too large for this session, as eight tasks with several files
   each, or the conversation was compacted already: a subagent.
4. Else: this session.

Do not ask the person about the choice or about the plan. Say in one line who
builds the tasks, and why, and go on.

A subagent gets one task, and the next one starts after its commit: the tasks
share one workspace. In Claude Code, it gets `model: "sonnet"`, and at `xhigh`
no `model`, so that it runs on the model of the session. The prompt:

```
Build task <n> of <path of the plan>, and nothing else: the code and its
test. Read the spec that the plan names first. Run the test of the task and
the check of the project. Commit nothing, start no subagent, and file
nothing. When the task and the spec leave open what the feature does, stop,
and ask in your reply. Else reply with the files that you changed, each
command with its result, and what you are not sure of.
```

## After each task

1. The reply of a subagent is a claim. Run the test and the check yourself,
   and compare `git status --short` with the files of the task.
2. Commit the task with its box checked in the plan, one commit for a task.
3. One more subagent reads that commit before the next task starts, when the
   task is at `xhigh`, or at `high` and a subagent built it. Its prompt:

   ```
   Read <dir>/../review-loop/code-lens.md and do what it says.
   Range: <sha>^..<sha>
   Tree: <the working tree of the branch>
   Level: <the level of the task>
   Then read task <n> of <path of the plan>, and the spec that the plan
   names. Add a finding for each thing that they ask and the commit does not
   do, or does in another way.
   ```

   Check each finding against the code, and fix the defects in one commit.
   Nobody reads that fix now: `craft:review-loop` reads the whole branch at
   the end, and this read does not take its place.

After the last task, delete the plan in a commit of its own. Then
`craft:review-loop` starts.
