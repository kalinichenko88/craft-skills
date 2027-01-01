# Merging a pull request

The *Merging* row of `SKILL.md` sends you here.

A merge is one squash commit, with a subject and a body in English, as every
commit message is, also when the PR is in another language. The subject is the
PR title in English, then ` (#<PR>)`, so the title takes the same `type:
sentence` shape. The body is one list in the shape of *Commits* in `SKILL.md`
— at most five bullets — that sums up every commit on the branch, not just the
first. One commit per PR keeps `main` readable, and the branch has nothing
left to say once it is in. A closing word before a number in the subject or
the body closes that issue when the commit lands: write both without one.

Write each of the two into a new file outside every checkout, with the file
tool, and run the script. Never run `gh pr merge` yourself: the script holds
its checks.

```bash
bash <dir>/scripts/merge.sh <PR> <commit> <subject file> <body file>
```

`<commit>` is the last commit that the review and the check read, and the
person says yes to. With no review, it is the one that
`gh pr view <PR> --json headRefOid --jq .headRefOid` prints before the script
runs. The script merges no other commit.

It makes the person a reviewer of someone else's pull request, and its author
the assignee, unless a bot, when nobody is. It waits for the checks, merges,
gives each pull request that merges into the branch a new base, and deletes
the branch on GitHub. So name those pull requests to the person when you show
the subject and the body:
`gh pr list --base '<branch>' --state open --limit 1000 --json number --jq '.[].number'`.

When the shell gives the script back before its end, or moves it to the
background, it still runs: wait for its end, in Codex with `write_stdin` and
no characters, and do not stop it. Its last lines say what comes next:

- `PR #<PR> is merged`: give the person each `warning:` line, and go on with
  *Finishing*.
- `PR #<PR> is not merged`, with the reason, or that it could not be read: give
  the person that line, with the error of `gh` above it and each line under it,
  keep the worktree and the branch, and wait. After a check that did not pass,
  the person decides: a fix, a new run of the check, or the merge all the
  same. When the last commit is another one, show the person what came after
  the one that they said yes to: no review read it.
- To run `merge.sh` again: do what the line says, and run it, with no
  question.

The merge all the same is the same command with `--anyway` after it. Add
`--admin` or `--auto` in its place only when the person names that flag:
`--admin` merges past a red check or a rule of the branch, and `--auto` can
leave the pull request open when the command ends.

**Finishing.** An issue goes stale the moment the code moves under it, and
GitHub does not notice: nothing corrects its text. So the PR closes the task,
every ride-along and every issue the change removes; first, before the pass
below reads the tracker, the label `in progress` comes off each issue that this
task labelled, in this session or an earlier one, and that has it still, closed
or open, with `gh issue edit <n> --remove-label "in progress"`; under each
problem it fixed in an issue that stays open, it adds the line
`Done in #<PR>.`; an issue the description says `Part of` and the merge closed
anyway — `gh issue view 15 --json state` shows it — is reopened, with a
comment that names the PR; a duplicate still held for the reproduction is
closed or commented on, by `duplicates.md`; and
the same pass updates every open issue on the changed code whose text the
change just falsified.

*Finishing* reads the merged code in a new checkout, outside every checkout.
The branch's worktree is not the merged code when the default branch moved
after the branch's last push. Make an empty directory with `mktemp -d`, and
give the path it prints to every command after it, as it is:

```bash
git fetch origin
gh repo view --json defaultBranchRef --jq .defaultBranchRef.name
git worktree add --detach <the mktemp path> origin/<the default branch>
```

Remove it when *Finishing* ends or stops, with
`git worktree remove --force <the mktemp path>`.

To find the open issues on the changed code, run `collect.sh filing`
(`tracker.md`) with every file that
`gh api --paginate 'repos/{owner}/{repo}/pulls/<PR>/files?per_page=100' --jq '.[] | .filename, .previous_filename // empty'`
prints, the old path of a renamed file too. `gh pr diff` fails past 300
files. Then run
`(cd <the mktemp path> && bash <dir>/scripts/map-citations.sh <the path collect.sh printed> <PR>)`:
from the diff of the merge, it adds to that file one line for each citation
that the merge can have moved, in the body of any open issue: `holds`, the new
lines, or a word that says why a reader has to check it. After those, it
prints, for you and not into that file, the lines of the open issues that name
a file that the merge deleted or renamed. A scout then checks the citations,
and reads the issues against what the PR decided. In Codex, the agent
does this job itself (`tracker.md`). The job is the citations prompt of
`tracker.md` with `Job: citations.`, that checkout as `Tree:`, and under it one
`Decision <n>: <one line>` for each thing the PR decided. That is a rule, a
behaviour or a contract that it changed, a choice that it made, a way that it
rejected, a defect that it removed, and a number that it changed, as a count or
a size that an issue can quote. Take them from the PR description with its
`## Review`, and from each ADR or PDR that it adds or changes. Count again each
number that the merged code holds: a description can be older than the last
fix. When a check sets its limit, count it as that check counts it. For each
changed file with a size limit of its own, as a cap on its characters that a
test sets, add a decision with its new size and the check's limit, also when
the description does not give them.

Check each citation that moved or is gone, and each sentence that the scout
gives as false. Of the lines that the script gives for a deleted or renamed
file, take those that are now false. Correct each one in the body of the issue
that holds it, with no new issue, and leave one one-line comment on that issue
that says what moved and why: a body edit notifies nobody. The body says what
was decided and in which PR, and a false title is rewritten too. A host's
title still names every problem in it. A problem marked `Done in #<PR>.` needs no
other correction, and an issue with a problem left in it stays open. A question
that the PR answered is marked answered. A
proposal that it ruled out is rewritten. An issue whose premise is gone closes
with a comment that names the PR. A busy issue (`tracker.md`) gets only the
one-line comment, and none when one of its comments already gives that
correction. It stays open, and the final report names it. The limit of
two added findings does not stop a correction: it is for added findings.

The last step reads the session for defects in this plugin. It finds the steps
that the person pointed out during the work, and the scripts of the plugin
that failed. In Claude Code, send one `Agent` call with
`subagent_type: "Explore"`, `model: "haiku"` and this prompt:

```
Read <dir>/session-scout.md and do what it says.
Session: <the value of $CLAUDE_CODE_SESSION_ID>
Plugin root: <two directories above <dir>>
```

Each item is a candidate, not a defect. A correction is a defect only when the
step is a step of the plugin. A failed call is a defect only by *Make sure the
plugin is wrong* in `plugin-defect.md`: a wrong call by the agent, a guard of
Claude Code or a bug of the project is not. For each defect, go on there from
*Read the files on `main`*, and show all the drafts in one question by *Ask
the person*. In a checkout of `craft-skills`, file each one as a finding of
`filing.md` instead. The Boy Scout check does not apply to them: the merged
pull request takes no more fixes.

Codex keeps its sessions as compressed files, and has no subagent with a
model: there, take the corrections and the failed calls from your own context.

**Cleanup.** Do it when the person chose merge and clean up, after
*Finishing*. The merge leaves a linked worktree and its branch as they are.
When the branch has no linked worktree, the script deletes the local branch
itself, or a `warning:` line says that it stays. Each branch and path goes into a command
only as *The text of an issue in a command* in `tracker.md` says.

First leave the worktree, the way the session came in. In Claude Code, a
session that `EnterWorktree` moved there leaves with `ExitWorktree` and
`keep`: `remove` does not remove a worktree entered by its path.
`ExitWorktree` does nothing for a session that moved there in any other way,
as with `cd` after `worktree.sh`: that session runs both commands itself,
each with `git -C '<the main checkout>'`. Only a session that started in the
worktree, as with `claude --worktree` or `codex --worktree`, cannot leave it:
give the person the two commands below, to run after the session ends. In
Codex, the main checkout is the `workdir` of both commands. Run them from the
main checkout, the first line of `git worktree list`:

```bash
git worktree remove '<path>'
git branch -D '<branch>'
```

`git worktree remove` refuses a tree with changes or untracked files: then
keep both, and name the files. It deletes the ignored files with no word, so
list them first with `git -C '<path>' status --short --ignored`. When one of
them is not made again by the build or the package manager, as `.env` or a
local database, keep both, and name it. A squash merge leaves no commit of
the branch on the default branch, so git cannot see that the branch is
merged. Run `-D` only when `git rev-parse 'refs/heads/<branch>'` prints the `headRefOid`
of `gh pr view <PR> --json headRefOid`. Otherwise keep the branch, and name
its commits that the pull request does not have. When both are gone, say
that nothing waits, and that the session can close. Otherwise say what
stays, and why.
