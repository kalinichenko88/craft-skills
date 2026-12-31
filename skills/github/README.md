# craft:github

Commits, pull requests, issues and GitHub Actions, done the same way every
time.

![The GitHub skill: start a task, find something outside it, finish it](../../docs/github/00-overview.webp)

## When it starts

- You write a commit message, open a pull request or merge one.
- You name an issue on its own — `#91` or its URL — to start work on it.
- You ask for a change that has no issue, before its first edit.
- You find something worth fixing that is outside the task.
- You check whether a finding is already filed.
- A rule, a skill or a script of this plugin is wrong.
- You create or edit a GitHub Actions workflow.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md)
and the files beside it.

- **A task starts clean.** Name a free issue, and the agent says what it asks,
  closes its duplicates, assigns it to you, and works in a worktree of its
  own. The label `in progress` shows that the work runs. The open bugs and
  debt of the same area are checked, so one PR can close them too. Name the
  issue again after you closed the terminal, and the work goes on in its
  branch on this computer. In Claude Code, when your message is the issue
  alone, the session takes its number and a short title as its name.
- **A change with no issue gets a worktree too.** Describe a feature, a fix or
  a document in your own words, and the agent works on a new branch in a
  worktree of its own, and tells you where. Say "here", "on main" or "a branch
  only", and it makes no worktree.
- **Nothing is lost in the chat.** A small, clear finding in the task's module
  goes into the current PR, after your answer when it needs a choice; any
  other one goes into an open issue on the same code, or into a new one. The
  final report names what got no issue: a nit, and a failure that no real
  input can reach, unless it loses data or opens a security hole.
- **A defect in the plugin reaches its tracker, after your yes.** The agent
  shows you the issue for `kalinichenko88/craft-skills`, with nothing from
  your project in it. After a merge, it looks back over the session for more
  of them.
- **A task runs to its pull request.** The review and the repository's own
  check come first; say "with no review" to skip the review. Then the agent
  opens the PR and asks one question: in a worktree, merge and clean up, merge
  only, or do not merge. It does not merge past a failed, cancelled or
  unfinished check, or a refusal of GitHub, unless you ask for that merge; it
  adds `--admin` or `--auto` only when you name the flag.
- **A task finishes with a true tracker.** After the merge, the open issues on
  the changed code are checked against the new code and against what the PR
  decided.
- **Someone else's pull request shows who reviewed it and whose it is.** The
  agent adds you as a reviewer, unless you are one, and before the merge
  assigns a pull request with no assignee to its author, unless the author is
  a bot. This is the person's choice, from the spec
  `docs/superpowers/specs/2026-12-13-pr-people-design.md` (ADR 0014).
- **Commits in one shape.** `type(scope): sentence`, at most five bullets
  under it, in English, and no `Co-Authored-By:` trailer.
- **Nothing private in a public repository.** A case from a private source
  goes in with counts and neutral names only.
- **Actions on the latest major**, each checked against the GitHub API.

## Each scenario step by step

### Start a task

![Start a task: you get a free issue, no duplicates, a clean branch, and a list of what rides along](../../docs/github/01-start.webp)

### Found something outside the task

![Found something outside the task: you get nothing lost in the chat, and every issue number in the final report](../../docs/github/02-during.webp)

### Finish the task

![Finish the task: you get a clean history on main and a tracker that matches the code](../../docs/github/03-finish.webp)

## How it works

Scripts in `scripts/` do the steps with one correct result. They read the
tracker into one file, check an issue before it is taken, set up its
worktree, add a finding to an issue, keep an issue open when a PR fixes
only part of it, add you as a reviewer of someone else's PR and assign its
author, and after a merge, give the new line of each citation that
the merge moved, but for one whose issue says that its lines are at an older
commit, and the lines of the issues that name a file that the merge deleted or
renamed. In Claude Code a Haiku subagent reads a tracker file of
20 KB or more, so the main model gets only the candidates. A Haiku subagent
also checks the `path:line` citations of an issue against the code when you
take it, and after a merge, the citations that the script cannot place and the
issues' sentences against the decisions of the PR.

## What it does not do

- **No step for an issue whose result is a comment.** In the sessions recorded
  on one computer from 2026-10-04 to 2026-12-28, six took an issue in and ended
  with no pull request. In all six, the agent removed the empty branch and its
  worktree with no text that asks for it (ADR 0009, #516).
- **No title shape in *Pull requests*.** In the sessions recorded on one
  computer from 2026-11-17 to 2026-12-30, the agent wrote 141 titles of pull
  requests with this skill loaded and `merge.md` not read. Three of them had
  no type (ADR 0009, #668).
- **No text for two outcomes of its scenarios.** When the repository refuses a
  push, the run tells the person the error: 5 of 5 runs did it with no rule
  (#331). When an open pull request fixes the finding, the run files nothing
  and leaves that pull request as it is: only a read of the text showed that
  gap, and no run (#362).
- **No wider trigger for a task named on its own.** `take-in.md` names the
  first message of the session and a talk about which task is next. After
  another message, and after a stop, `#91` started the take-in too, in 20 of
  20 runs (ADR 0009, #667).
- **No exception for a take-in in the rule to skip a step when `gh` does not
  work.** With a tracker that answered each read with an error, the run stopped
  and gave the error, as `take-in.md` says, in 10 of 10 runs (#667).
- **No other words for when a moved citation is corrected.** `take-in.md` says
  "as the first act of the work". In 2 of 10 runs, the agent wrote a test
  before it, fewer than 3 of 10 (#667).

## Where the text on a change with no issue comes from

It is a house choice of the author (#683, #687, PDR 0025), and no failing run
stands behind it (ADR 0014). In the sessions of one computer from 2026-11-25 to
2026-12-29, 29 edited the main checkout, and two of them did so at the same
time. The moment, before the first edit, is the author's choice too. No agent
ran on the text.

## Needs

`bash`, `git`, `awk` and `gh`, authenticated against a GitHub remote, and
`pgrep`, which stops the watch of the checks before a merge at its time
limit, with each process under it. When `gh` is not logged in, or the remote is
not on GitHub, the skill skips its GitHub steps and says so. The worktree of a
change with no issue needs only `git`, `awk` and an `origin`. A defect in this
plugin needs only `gh` logged in to github.com. Without it, you get the draft
of the issue and a link to file it by hand.
