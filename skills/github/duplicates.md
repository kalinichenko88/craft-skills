# The duplicates of an issue

*Its duplicates close first* in `take-in.md` sends you here.

**Its duplicates close first.** A duplicate — the same report, in different
words or not, about the same place — closes against the issue in hand before
the first edit of a file, a test too, once anything it adds (a repro, an error
message, a surface) is carried into a comment on the survivor. Each stack trace
or log in its text goes there in a code block of its own, with a fence of at
least three backticks and longer than any run of backticks in it. A line that is
not output of the tool whose log it is can be left out, with a marker in its
place; every other line goes as it is.
A secret in what it carries, as a token or a password, is replaced by
`<secret>`: in the final report, name the issue that still shows it. The
survivor's comment never goes into a shell command: write it with the file
tool to a new file outside every checkout, and post it
with `--body-file`. A duplicate that is busy (`tracker.md`)
stays open: say so. A report that gives only what someone saw — no cause, no
code — matches by symptom alone: it waits for the reproduction, run in the
task's worktree, and closes the same way once that shows the same cause;
otherwise it stays open, with a comment naming what else could explain it.
Name every one closed in the final report.

```bash
gh issue comment 91 --body-file <file>
gh issue close 96 --duplicate-of 91 --comment "Same report as #91; what it adds is copied there."
```

The same defect on another surface is not a duplicate: it is the task, and
`neighbours.md` takes it in, with every other hit.
