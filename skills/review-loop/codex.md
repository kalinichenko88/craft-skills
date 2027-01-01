# A second model

In Claude Code, Codex reads the whole branch once for defects, at each level
of a code review, beside its read for code that is not necessary.
`readers.md`, next to this file, says when each one starts.
Run it in the background:

```bash
bash <dir>/scripts/codex-review.sh <base>
```

*The rounds* and *The findings* are sections of `SKILL.md`. `<base>` is the
base of step 1 of *The rounds*. Run it from the working tree of the branch.
The script prints Codex's report in the lines of the code lens, after its own
check of the report. Each finding goes through *The findings*, also one in the
text of a skill or a prompt. At a step 4 stop, step 4 of *The rounds* says
which of its defects are fixed.

- Exit 2: the script did not run Codex. When the call is wrong, as a wrong
  base, working directory or argument, correct it and run the script again.
  Otherwise, go on without Codex.
- `skipped:`: the Codex CLI is not installed or not logged in, or the
  session runs in ZCode. Go on without Codex.
- Any other error: the run failed, as when Codex fails, writes no report or
  cuts it. Go on without Codex.

When you go on without Codex, give the reason in the summary.
