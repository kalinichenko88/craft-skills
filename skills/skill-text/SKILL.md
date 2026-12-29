---
name: skill-text
description: Use when the text of a skill is written or changed — a SKILL.md, a file that it sends the agent to read, or its description — before the first edit.
---

# The text of a skill

## What enters with no run

1. A false fact, as a wrong path: correct it at once.
2. A choice of the person, as a stack or the steps of a call: write it as the
   person gave it.

## The run comes before the text

1. Give a real task to a new session, with no text or with the text as it is
   now. Write down what goes wrong. When nothing goes wrong, write nothing.
2. Find why. Stop at the first that holds:
   - The skill did not load: correct its description or what points to it, not
     its rules.
   - The test itself gives the failure: correct the test.
   - A script or a hook can check it: write that, and no prose.
   - A rule covers it but is unclear: rewrite that rule in place.
3. Else write the shortest text that removes the failure: what to do, and
   when.
4. Give the same task to a new session with the text. The failure is gone, and
   what worked before still works.

## What makes a run count

- More than one run with the text, and the same number without it.
- The session saw neither this talk nor the expected answer. A subagent reads
  the project's instructions, so a rule that is also there cannot fail.
- Before "no failures" counts, show that the check finds a known failure.
- Runs cost money: the person agrees to the price first.
