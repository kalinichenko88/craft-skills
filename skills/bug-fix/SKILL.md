---
name: bug-fix
description: Use when a bug report comes in or a bug is fixed, before you believe the report and before the first edit.
---

# A bug fix

## It ships with its test

A bug fix in the code, not one that only widens or narrows what the
project's own check covers, in a CI step that runs a check or in the config
of its type check or lint, carries the test that would have caught it:
written first, seen failing on the unfixed code, passing after, and
asserting the reported behaviour. Guard each surface the bug shows on.

## The input comes from the source, not from your head

Before you believe the report, count how many of a sample of real payloads
carry its shape: zero means that the fix does not need to exist. Else write
the case against a recorded payload, whitespace and all. For a report of data
loss or a security hole, a zero count does not stop the fix. An attacker can
make the input, so the test of that fix uses the input of the report. With no
real source to sample, the count stops nothing, and the test uses the input
of the report. In Claude Code, an `Explore` subagent with `model: "haiku"`
counts; check one or two of its payloads yourself.

## The cause comes before the fix

1. Make the bug happen with the input that shows it. When you cannot, say so,
   and add what will show it the next time, as a log line. Do not give a guess
   as the fix.
2. Go back from the wrong result to the first step that goes wrong. Look at
   the real values in a run or a log: the code alone gives a guess.
3. Before the edit, write the cause in one sentence. It explains each fact of
   the report, and why the other inputs work. When a fact is left over, go on
   with step 2.
4. Fix it where the cause is. When several callers go through that place, the
   fix goes there, not into the one caller that the report names.
5. When the bug is still there, take that fix out. After two such fixes, stop,
   and give the person what you know.
