# The readers of a review

*The rounds* and *A review of the architecture* are sections of `SKILL.md`,
next to this file, and a step with a number is a step of *The rounds*.

The code review and the review of the text make the rounds. The other five are
no rounds: each is a review of its own beside them, and runs when this file
says so. Each row is an `Agent` call of its own with the prompt below, not a
job in the prompt of a round. Only Codex is a script, and it takes the first
row in Claude Code too.

| Reader | Lens | When it reads | `model` | `effort` |
| --- | --- | --- | --- | --- |
| The review for code that is not necessary | `simplify-lens.md` | before the walk and round 1, when *Over-engineering first* says so | `opus` | `high` |
| The code review | `code-lens.md` | each round and the last pass, except the ranges that `documents.md` gives to the review of the text alone | `opus` | the level |
| The review of the text | `docs-lens.md` | the ranges that `documents.md` gives it | | |
| The review of the architecture | `architecture-lens.md` | beside round 1, when *A review of the architecture* says so | `opus` | the level, or `high` when the level is lower or there is none |
| The review of the tests | `tests-lens.md` | at the end of the rounds, for a change of level `high` or `xhigh`, or to tests only | `sonnet` | |
| Codex, in Claude Code | in `codex.md` | at the end of the rounds, at each level | | |
| The security review | `security-lens.md` | at the end of the rounds, at each level | `opus` | `high` |

```
Read <dir>/<the lens of the row> and do what it says.
Range: <base>..<head>
Tree: <the working tree of the branch>
```

The code review gets one more line, `Level: <level>`. `<base>` is the base of
step 1, and `<head>` is the SHA of `HEAD` now. The range of a round on a fix
commit is in step 2. Give `model` and `effort` where the
`Agent` tool of the host takes them, and leave out one whose cell is empty.
Readers that start at one moment run side by side, in the background. Change
no file until each of them has reported.

**Before the walk and round 1**, one reader reads the whole branch with
`simplify-lens.md`. In Claude Code, this reader is Codex. Run it from the
working tree of the branch, in the background, and wait for it:

```bash
bash <dir>/scripts/codex-review.sh --simplify <base>
```

In ZCode, and when the script prints `skipped:` or fails, the reader is the
`Agent` call of the row. At exit 2, correct the call first, also the directory
that it runs in, and skip this review only for a branch that changes nothing.

**At the end of the rounds**, the readers of the last three rows start
together, each when its row says so, and read the whole branch, each once in a
review:

- with the last pass, when the loop had more than one round;
- when the loop had one round, after that round confirms no defect and its
  nits are committed;
- when step 4 stops the rounds, after the nits of round 3 are committed, and
  without the review of the tests.

A later count of rounds starts none of them again. A change to documents only
gets no review of the tests and no security review, unless the person asks for
one, and `documents.md` says when Codex reads it.

**The check of a report.** Write the report of the code review, of the
security review and of an `Agent` call with `simplify-lens.md`, word for word,
to a file in the session's scratchpad directory, or, with none, in a new
folder from `mktemp -d`, with the Write tool, and run
`bash <dir>/scripts/report-check.sh <file>`. When it prints `failed read:`, or
the report of a round, of the last pass or of the security review says that it
read no file of its range, the read failed: correct a wrong range or tree, and
send its reader once more. When the second read fails too, stop the review
there: the summary names that range, and the pull request and the merge
question say that the review is not complete. After a second failed read with
`simplify-lens.md`, the review goes on, and the summary names that read.

**In Codex**, `/review` is each reader. It has no levels, and `report-check.sh`
does not run on its report. The code review is *Review against a base branch*
for the whole branch, and *Review a commit* for a fix commit. The text, the
architecture, the tests and the code that is not necessary take the three
lines of the prompt as custom instructions. The security review takes these:
"Find security defects on this branch against <base>: injection,
authentication, authorization, secrets and data exposure."
