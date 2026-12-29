# craft:bug-fix

A bug fix starts from the real data, not from the words of the report, goes
to the cause, and ships with the test that would have caught the bug.

## When it starts

- A bug report comes in, or a bug is fixed: before the agent believes the
  report, and before the first edit. `rules.md` asks for it, so a subagent
  starts it too.

## What you get

- **A count before the fix.** The agent counts how many of a sample of real
  payloads have the shape that the report gives. None: the fix does not need
  to exist, and the agent says so. A report of data loss or of a security
  hole is fixed also with a count of zero.
- **The cause before the fix.** The agent makes the bug happen, follows the
  real values back to the first step that goes wrong, and writes the cause in
  one sentence before the edit. The fix goes where the cause is: into the
  shared code, when several callers go through it. When the agent cannot make
  the bug happen, it says so, adds what will show the bug the next time, and
  gives no guess as the fix. After two fixes that do not remove the bug, it
  stops and gives you what it knows.
- **A test that failed first.** The test is written before the fix, fails on
  the code before it, and passes after it. Its input is a recorded payload.
- **Each surface.** The test guards each place where the bug shows, not only
  the one that the report names.

## What it does not do

- **No test of a change to the project's own check.** A fix that only widens
  or narrows what a CI step, a type check or a lint covers gets none (#549).

## Where the text on the cause comes from

It is a house choice of the author (#683, #686), and no failing run stands
behind it (ADR 0014). Before this text, 10 of 10 runs on Opus 5.6 fixed the
shared function, and not the caller that the report named (#474). They ran
craft alone, from the draft of #477, with no superpowers and no ponytail. The
bug of those runs is one line in a small app: a cause that is harder to find
is not measured.
