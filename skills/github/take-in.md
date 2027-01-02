# Taking an issue into work

Read `tracker.md`, next to this file, before the first step: it runs the
scripts and reads the tracker. `<dir>` is this skill's base directory.

An issue named on its own — `#91`, "take #91", its URL — as the session's
first message, or after a talk about which task is next, is the request to
take it into work; a mention inside other work is not. Check it first:
`bash <dir>/scripts/take-in-check.sh 91`, or with its URL. It prints each sign
of work on the issue, as a line that starts with `#91`, and a verdict as its
last line.

**Then say what the task is.** When the check stops with an error, report it
and stop (`tracker.md`): no summary is due. An error has none of the verdicts
below as its last line. Otherwise read the issue:
`gh issue view 91 --json title,body`, or with its URL. After a `continue` line, first read `continue.md` too, next to this file:
another open session can hold the work, so do not say yet that you go on with
it. Before the next step, write its number, its title and two or three
sentences of your own: what is wrong or what is wanted, and what must be true
for the work to be done. For an issue with `## Also:` sections, name each added
problem too. This is the first thing you say about the issue. Give the title as
the issue has it, and write your sentences in the language that the person set,
or else writes in. When the person set none and wrote only `#91` or its URL,
write in the issue's language, and say in this message that the person can name
another. When this read fails, say so with its error, and stop. The same read
gives the files, symbols and words for `collect.sh` below.

Then act on the verdict:

- `take #91`: go on with the steps below.
- `continue #91 on <branch>`: the work continues on this computer. Ask
  nothing, and go on with `continue.md`.
- `wait #91`: the issue is closed, or someone else has it. Say so and wait.
- `stop #91`: the work has your open pull request already, or the issue is of
  another repository than this checkout's. Say so and stop.
- `ask whose #91`: GitHub does not say whose a branch or a label is. Show the
  person what the script printed, and ask whose the work is. Someone else's:
  say so and wait. Theirs: ask the next question too.
- `ask where #91`: another session of yours can work on the issue, on this
  computer or on another one. Show the person what the script printed, and ask
  whether the work runs somewhere else, or continues here. Somewhere else:
  stop. Here: go on with the steps below.

**The tracker is read next.** Run `collect.sh take-in` (`tracker.md`) with the
issue's number and the names it gives. While a subagent reads the file, you can
run `worktree.sh` below: the worktree is not the work, so the duplicates can
still close before the work starts. The scout's groups hold the duplicates, the
bugs and debt in the same area, the neighbours, and the linked issues, open
work and history; the rest of this file works from them. An issue with `##
Also:` sections is one task: its own problem and every added one.

**Its duplicates close first.** A duplicate is the same report, in different
words or not, about the same place. When the scout's groups hold one, close it
before the first edit of a file, a test too, as `duplicates.md`, next to this
file, says.

**The work then starts in a worktree**, by default — this line is the explicit
instruction a harness's worktree tool waits for. The user's message or the
project's instructions can say otherwise — "a branch only", "stay on this
branch" — and then they win. Each path assigns the issue to you and puts the
label `in progress` on it (`tracker.md`): "a branch only" runs `worktree.sh`
with `--here`, which makes no worktree and works in the current checkout, and
"stay on this branch" runs
`gh issue edit 91 --add-assignee @me --add-label "in progress"` and touches no
branch. "Stay on this branch" first reads `gh issue develop --list 91` and the
issue's assignees: when someone else is assigned and you are not, or nobody is
and a branch is linked, in any repository, the work can be someone else's, so
ask before you assign it.

The branch, and the worktree when one is made, carry one name that says what
the work is: `<type>/<number>-<two to four words>`, the type from *Commits* in
`SKILL.md`, in English — `fix/91-electron-binary-in-lanes`, never `issue-91` or
the whole title.

```bash
bash <dir>/scripts/worktree.sh 91 fix/91-electron-binary-in-lanes
```

It assigns the issue to you, puts the label `in progress` on it, branches from
the remote's default branch, links the branch to the issue, and prints the
path to work in as its last line. A branch linked to the issue in this
repository wins over the name you gave. Add `--local`, which takes a local
branch as it is, only after a `continue` line or the person's answer.

When the work can be someone else's, or the branch can hold other work, the
script warns or stops, and prints the ways to go on. Show the person what it
printed, ask which way to take, and wait. When the person said it already, as
whose the work is after `take-in-check.sh`, ask nothing, and use that answer.
Never remove a worktree with `git worktree remove --force`: git refuses a
worktree with changes, and the person decides on them.

Then move into the worktree, when the script made one or found the branch in
one, and the path that it printed is not the checkout that the session started
in. Claude Code: wait until each subagent that you sent returns. When `pwd`
prints the worktree path, as after a `cd` into it in Bash, first `cd` back to
the checkout that the session started in: `EnterWorktree` refuses the folder
that the session is in. Then call `EnterWorktree` with the path that
`worktree.sh` printed. A subagent keeps the directory where it started. Until
`ExitWorktree`, Claude Code refuses each Bash call that runs in the main
checkout, so a subagent that started before the move cannot run Bash any more. Codex cannot move a running session: every
command takes the worktree as `workdir`, and each file of the task that it
reads or patches has its path under it. A file of the text of an issue, as a
comment, goes outside every checkout (`tracker.md`).

Then read what points at it: the scout's **Linked, open work and history**
group. It holds the timeline's cross-references, including the ones the
issue's own body never mentions — the newest 100, and the file says when there
are more — the open PRs that change the same code, and the closed issues and
merged PRs that changed it. An open PR there is work under way: say so before
you start on the same code. Read in full the open issues, the PRs that touched
the same code, and any closed issue whose outcome the task leans on; the
scout's line is enough for the rest.

Then check the issue's own `path:line` citations against the current tree before
believing them — a line number is the first thing to rot — and correct them in
the issue before the first edit of a file, a test too. A corrected citation
names the same thing as the old one: for "`parseRows` at `read.ts:42`", the line
where `parseRows` starts now, not the line of the defect in it. In Claude Code a
scout checks them, with the citations prompt of `tracker.md`. A citation that
holds needs no look of yours; check each one that moved or is gone before you
edit the body. Then save the body with
`gh issue view 91 --json body --jq .body > <file>`, in a new file outside
every checkout, correct the citations there with the file tool, and post it
with `gh issue edit 91 --body-file <file>`.

## The open issues on the same code

Before the first edit, sort the open issues on the code the task will change:
the task takes an issue along, or leaves it. When the scout's groups hold a
bug or debt in the same area, a neighbour, or the same wrong behaviour in
another place, read `neighbours.md`, next to this file, and do its steps. When the work reaches a file or symbol that
`collect.sh` did not get, run `collect.sh filing 'verify_target'` and read its
file: an open issue on that code goes by `neighbours.md` too.

## After the work

Taking an issue in is the request for the whole flow: the work, the review
and, off the default branch, the pull request and the merge question that
`craft:review-loop` sets. When the work is done, run the repository's
own check, such as `make check`, then invoke the `craft:review-loop`
skill. That
skill runs the check on the final branch and writes a summary. Then, when the
check passes and the branch is not the default branch, it opens the pull
request and asks the merge question, in the same turn. After the summary,
only the merge and the open questions on business logic wait for the person.
