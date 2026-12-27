# craft:bug-fix

A bug fix starts from the real data, not from the words of the report, and
ships with the test that would have caught the bug.

## When it starts

- A bug report comes in, or a bug is fixed: before the agent believes the
  report, and before the first edit. `rules.md` asks for it, so a subagent
  starts it too.

## What you get

- **A count before the fix.** The agent counts how many of a sample of real
  payloads have the shape that the report gives. None: the fix does not need
  to exist, and the agent says so. A report of data loss or of a security
  hole is fixed also with a count of zero.
- **A test that failed first.** The test is written before the fix, fails on
  the code before it, and passes after it. Its input is a recorded payload.
- **Each surface.** The test guards each place where the bug shows, not only
  the one that the report names.

## What it does not do

- **No rule on the root cause.** On 2026-12-27, 10 of 10 runs on Opus 5.6
  with craft alone fixed the shared function, and not the caller that the
  report named, with no text that asks for it (ADR 0009, #474). The bug of
  those runs is one line in a small app.
- **No test of a change to the project's own check.** A fix that only widens
  or narrows what a CI step, a type check or a lint covers gets none (#549).
