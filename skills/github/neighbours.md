# Taking neighbours along

*The open issues on the same code* in `take-in.md` sends you here.

Before the first edit, sort the open issues on the code the task will change.
The issue in hand stays the task throughout. A busy hit (`tracker.md`) gets no
verdict below and stays as it is. Say so.

1. **Search.** The scout's groups hold the hits, found by identifier and by
   title, so a report that names no file still shows up.
2. **Pull in the task's own defect.** A hit reporting the same wrong behaviour,
   fixed the same way, in another function or file is not a ride-along: it is
   the task, because a bug fix guards every surface the bug shows on
   (`craft:bug-fix`). Its fix joins the diff, it closes next to the task's issue,
   and the PR title names the defect rather than the one place reported.
3. **Check every open bug and every debt issue in the same area first**,
   whatever the task is — a feature too. Bug and debt are the labels `bug` and
   `debt`, or the repository's own names for them in `gh label list`. An
   unlabelled issue that the scout marked `bug` or `debt` on its `why:` line
   counts too. They cost least to close while their code is being rewritten.
   So one PR can deliver the task, fix a bug in the same code and remove the
   debt there. Check each one against the code, and run a bug's reproduction
   when it gives one. Each ends in one of four ways:
   - **Already gone** — a commit on the default branch removed its cause: the
     debt's code is gone, or the bug's cause is fixed and its reproduction now
     passes. Close it with a comment that names that commit, and for a bug
     that run. A bug that gives no reproduction, or that shows only sometimes,
     is not already gone because one run passes: it stays open, with a comment
     that says what the code now does.
   - **The change removes it** — the task's own diff takes out its cause, with
     no code added for it but a bug's test. It closes with the PR.
   - **Rides along** — it passes the four tests in step 4, with *Same module*
     widened to the same area: its fix changes a file in the same module, or a
     file of the screen, window or command the task changes, or a test of that
     screen, window or command.
   - **Stays open** — none of these. If it names a file that the change
     touches, *Finishing* in `merge.md` checks its text against the merged
     code and the decisions of the PR.
4. **Check every other hit.** It rides along only if it passes all four,
   measured against the fix for the issue in hand alone:
   - **Same module** — it changes a file the task already changes, in any
     function, or a file next to them in the same module, as `filing.md`
     draws the module. The same topic in another module is another PR.
   - **Settled** — its body already says what to do; nothing in it waits on a
     decision.
   - **Smaller** — its share of the diff is smaller than that fix.
   - **Separable** — dropping it leaves the task whole, so a reviewer can ask
     for it to be split out and lose nothing but a line in the description.
5. **Total the ones that passed.** While the total is not smaller than that
   fix, drop the largest, one at a time. Past that line the ride-alongs
   outweigh the issue the PR is named for. An issue the change removes does
   not count toward the total: the task's own code fixes it, so it cannot be
   dropped, and a bug's test is required by the global prompt.

Nothing passes: ship the task alone — that is the usual case, not a failure to
look. Each issue that the PR closes beside the task is a whole issue, not a
Boy Scout fix: a bug brings its own test, and the PR closes it under
**Also closes** (*Pull requests* in `SKILL.md`). Assign it to you and put the
label `in progress` on it as soon as it gets that verdict, as the task is at
take-in, so nobody else takes it while the work runs:

```bash
gh issue edit 15 --add-assignee @me --add-label "in progress"
```

In an issue with `## Also:` sections, give a verdict to each problem, not one
to the issue. When the change fixes some of them, their tests join the diff,
and the issue stays open: the description says `Part of #15` (*Pull
requests* in `SKILL.md`).
