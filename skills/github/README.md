# craft:github

Commits, pull requests, issues and GitHub Actions, done the same way every
time.

![The GitHub skill: start a task, find something outside it, finish it](../../docs/github/00-overview.webp)

## When it starts

- You write a commit message, open a pull request or merge one.
- You name an issue on its own — `#91` or its URL — to start work on it.
- You find something worth fixing that is outside the task.
- You check whether a finding is already filed.
- A rule, a skill or a script of this plugin is wrong.
- You create or edit a GitHub Actions workflow.

## What you get

- **A task starts clean.** When you name an issue, the agent first tells you
  its number, its title and, in two or three sentences, what it asks. In
  Claude Code, when your message is the issue alone, the session takes the
  issue's number and a short form of its title as its name: the number and
  the title's first part, whole up to 50 characters, else cut to 40. A
  notice also shows you the number and the whole title before the agent's
  first message: Claude Code can show that message in other words, with no
  number and no title. Its
  duplicates close before the work starts. The work gets a worktree
  named for what it does, as `fix/91-what-it-does`. A session that starts in
  a worktree takes the branch there, unless that worktree holds other work:
  changes, or commits that the default branch of origin does not have. The
  issue is assigned to you and gets the label `in progress`, which the agent
  creates when the repository has none: an assignee says who may take an
  issue, and the label says that its work runs. An issue assigned to you,
  with no label `in progress`, branch or pull request, is taken with no
  question. Every open bug and debt issue in the same area is checked, so one
  PR can close them with the task.
  Name an issue of yours again, as after you closed the terminal: when the
  branch it has on GitHub is here with its last commit, the work goes on
  there, with no question. In Claude Code, the agent first looks for a session
  still open under the issue's name, and stops when it finds one.
- **A finding goes to the tracker, a nit or a ruled-out failure to the
  report.** A fix in the task's module that needs no decision and is smaller
  than the task goes into the current PR. When it needs only a choice that
  the code already shows, as between two ways to fix it, the agent asks you at
  once, and the fix goes into the PR after your answer. Anything else joins an open issue
  on the same code, up to two added findings per issue. Only when no issue
  can take it is a new one filed. A nit, as a name or a wording that no rule
  of the project asks for, gets no issue: the final report names it, so that
  you can file it. A false comment, a failing command in the docs or a
  missing test of what real use reaches is no nit. A failure gets no issue
  either when a check in code or in a script, as a schema, refuses its input,
  or a default replaces it, on every path: the report names that check or
  default. Data loss or a security hole gets an issue all the same.
- **A defect in the plugin reaches its tracker.** When the agent finds that
  a rule, a skill or a script of this plugin is wrong, it writes an issue for
  `kalinichenko88/craft-skills`: the plugin version and, when it is known, its
  commit, the file and line, and the steps that show it again, with neutral
  names. In a checkout of
  `craft-skills`, the defect is an ordinary finding. Anywhere else, the agent
  shows you the issue and files it only after you say yes. Nothing from your
  project goes in. When you have to point out a step of the plugin that the
  agent skipped, it does the step and asks nothing. After the merge, the
  agent looks back over the session for such corrections and for failed
  scripts of the plugin, in Claude Code through a Haiku subagent, and shows
  you all the drafts in one question. They go to this tracker, not to Claude
  Code's `/feedback`.
- **A task runs to its pull request.** The review comes first, also for a
  small change or a commit that you ask a pull request for, with no issue.
  Say "with no review" to skip it. After the review, the agent runs the
  repository's check on the final branch, with `invariants.sh` of
  `craft:architecture` when the project has an architecture file. When it
  passes and the branch is
  not the default branch, the agent pushes, opens the PR and shows the exact
  merge command, in the same turn. In a worktree, it asks one question: merge
  and clean up, merge only, or do not merge. Before the merge, it waits for
  the PR's checks: a failed or cancelled check stops it, a check that still
  runs after about 20 minutes comes back to you, and a refusal of GitHub
  stops it too. Merge all the same, after a check that failed, was
  cancelled or still runs, is a plain merge: it adds `--admin` or `--auto`
  only when you name that flag. After a stop at round 3, more rounds is one
  more answer. With `gh` older than 2.99, whose `--delete-branch` tries to
  check out the base branch in the worktree, and fails or deletes the local
  branch, the agent merges there without that flag. It does the same when
  git gives the worktree two different paths, as in another case of a letter:
  with the flag, `gh` would remove that worktree. For a PR of a
  fork, the flag could delete a local branch of the same name, so the agent
  leaves it out too, and keeps the branch of the fork. When the PR is merged
  and its branch is still in this repository, at the last commit of the PR, the
  agent deletes that branch itself. An
  open PR that merges into that branch gets the base of the merge first, so
  GitHub does not close it.
  Clean up removes the worktree and the local branch after the merge, when
  nothing in them would be lost.
  Only the merge and the open questions on business logic wait for you, and
  after the merge, the drafts for the plugin's tracker.
- **A task finishes with a true tracker.** The PR and every issue it closes are
  assigned to you. The label `in progress` comes off each issue that the task
  labelled. A PR that fixes only part of an issue keeps that issue open. After
  the merge, the open issues on the changed code are checked against the new
  code and against what the PR decided: a moved citation, a question that the
  PR answered, a proposal that it ruled out, a rule or a count that it changed,
  a defect that it removed.
- **Someone else's pull request shows who reviewed it and whose it is.** When
  the agent reviews or merges a pull request that someone else opened, it
  adds you as a reviewer, unless a review request or a review of yours is
  there already. Before the merge, a pull request with no assignee is
  assigned to its author, unless the author is a bot: GitHub refuses most of
  them, as dependabot. Your own pull requests do not change. A refusal of GitHub, as for
  no write access, stops neither the review nor the merge. This is the
  person's choice, from the spec
  `docs/superpowers/specs/2026-12-13-pr-people-design.md` (ADR 0014).
- **Commits in one shape.** `type(scope): sentence`, at most five bullets
  under it, and no `Co-Authored-By:` trailer. A merge is a squash with one
  list for the whole branch. Its subject and its list are in English, also
  when the pull request is in another language.
- **Nothing private in a public repository.** Before an issue, a comment, a
  PR, a branch or a commit goes out, the agent reads the visibility of the
  repository that gets it. In a public one, a case from a private source — a
  private repository, a work tracker, a chat — goes in with counts and
  neutral names: "a private tracker with 100 open issues", not its name,
  numbers, titles, paths, code or people.
- **Actions on the latest major.** Each `uses:` is checked against the GitHub
  API. The language runtime in CI is not older than the one on your machine.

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
the merge moved. In Claude Code a Haiku subagent reads a tracker file of
20 KB or more, so the main model gets only the candidates. A Haiku subagent
also checks the other `path:line` citations in issues against the code, and
after a merge, the issues' sentences against the decisions of the PR.

## Needs

`bash`, `git`, `awk` and `gh`, authenticated against a GitHub remote, and
`pgrep`, which stops the watch of the checks before a merge at its time
limit, with each process under it. Without them, the skill skips its GitHub steps and says so. A defect in this
plugin needs only `gh` logged in to github.com. Without it, you get the draft
of the issue and a link to file it by hand.
