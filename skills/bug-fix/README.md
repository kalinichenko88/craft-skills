# craft:bug-fix

A bug fix starts from the real data, not from the words of the report, goes
to the cause, and ships with the test that would have caught the bug.

## When it starts

- A bug report comes in, or a bug is fixed: before the agent believes the
  report, and before the first edit. `rules.md` asks for it, so a subagent
  starts it too.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md).

- **A count before the fix.** The agent counts how many of a sample of real
  payloads have the shape of the report. When the sample holds none, nothing
  is fixed, and the agent says so, except for data loss or a security hole.
- **The cause before the fix.** The agent makes the bug happen, and writes its
  cause in one sentence before the fix. When it cannot make the bug happen, or
  two fixes do not remove it, it says so and gives no guess as the fix.
- **A test that failed first**, on a recorded payload where one exists, for
  each place where the bug shows.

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
