# craft:skill-text

The text of a skill comes after a run that fails without it, and the same run
must pass with it.

## When it starts

- The agent writes a new skill, or changes the text or the description of an
  existing one, in any project: before the first edit. `rules.md` asks for
  it, so a subagent starts it too.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md).

- **A failure before the words.** A new session gets a real task with no text,
  or with the text as it is now. When nothing goes wrong, the agent writes
  nothing.
- **The right place for the fix.** The agent first asks whether the test is
  wrong, whether the skill loaded, whether a script can check it, and
  whether an unclear rule covers it. A new sentence comes last.
- **The same run again.** The task goes to a new session with the text, as
  many times as without it.
- **Your choices go in as you give them.** A stack or the steps of a call
  needs no run. Neither does the correction of an error, nor a rule against
  data loss or a security hole.
- **A question on the price** before the first run.

## What it does not do

- **No guide to the format of a skill.** The documentation of the host has it.
- **No budget for the size.** This repository has none for its own skills
  either, only two limits that the host sets: ADR 0010 gives the reason.
- **No fixed number of runs and no rule for a cut.** This repository has them
  for its own skills, in ADR 0009.

## Where the text comes from

The text is a house choice of the author (#683, #688), and no failing run
stands behind it (ADR 0014). Its line in `rules.md` is the author's decision
too (PDR 0025, ADR 0011). `THIRD-PARTY-NOTICES.md` names the source of the
order: the run, the text, the run again.
