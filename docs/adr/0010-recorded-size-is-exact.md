# 0010 No text has a recorded size or a size budget

- Status: accepted
- Date: 2026-11-15

## Updates

- 2026-11-16 #415: Options considered, a flow as a list of files. Was: "the check asks only that each file of the list has a line".
- 2026-11-16 #415: Decision. Was: "We will record a flow as a line that names its files, with no number." and "The target of a flow still goes into the record when its map gives one, as ADR 0009 says; #415 gives its line a form."
- 2026-11-24 #485: Decision. Was: "This narrows one point of ADR 0009: there, a text below its recorded size passed.", "This narrows a second point of ADR 0009, which recorded a size for a flow." and "The rest of ADR 0009 holds: the admission rule, the budgets, and a recorded size for `rules.md`, each `SKILL.md` and each side file."
- 2026-12-30 #645: Title. Was: "The recorded size of a text is its exact size, and a flow is a list of files".
- 2026-12-30 #645: Decision. Was: "We will fail `make check` on a text whose size is not its recorded size, above it or below it. The person chose it on 2026-11-15." and "We will record a flow as a line that names its files, with no size of its own: its one number is its target."
- 2026-12-30 #645: Context, Options considered, Consequences and Confirmation. Rewritten for the new decision, with the size budgets that ADR 0009 held; the old text is at `b77d01b`.

## Context

From 2026-11-15 to 2026-12-30, `tests/text_size.txt` recorded the exact size
of `rules.md`, of each `SKILL.md` and of each side file, a `.md` file beside
a `SKILL.md` that the skill sends the agent to read. It also named the files
of some flows, those that one moment reads into one context, each with a
target since 2026-11-16 (#415). A test failed `make check` on a text whose
size was not its number (#412). ADR 0009 gave a budget to each kind of text:
15,000 characters for a `SKILL.md`, 10,000 for a side file, 6,000 for
`rules.md`. No measurement stood behind these three numbers, and a text past
its budget failed nothing.

The record was there to show each growth on a line of a diff, so that a
review sees it. Each of the 56 commits that changed one of these texts
between `ac67b0d` and `e43c4cf` changed the record too, as the check asks.
An audit on 2026-12-28 found no pull request that the record stopped or
changed. From `v2.14.0` to `e43c4cf`, the texts grew from 336,791 to 351,379
bytes.

A number does not say whether a text grew for a reason. On 2026-12-28, a
size budget gave a false alarm on 112 KB of text of five new skills, and
missed 480 KB of copied files
(`docs/craft/specs/2026-12-28-release-growth-report.md`).

## Options considered

- No recorded size and no budget: the diff of a text shows its growth.
- The exact size of each text, and a flow as a list of files with a target:
  the decision from 2026-11-15 to 2026-12-30. Dropped by the person (#645):
  each change of a text moved its number, and no growth stopped.
- A ceiling for each text: a cut leaves it stale, and a later pull request
  can grow the text back with no changed line.
- A budget for each kind of text, as ADR 0009 held: dropped by the person
  with the record (#645), since a number cannot tell waste from new function.

## Decision

We will record no size of a text, and set no size budget for a kind of text
and no target for a flow. The person decided it on 2026-12-28.

Two limits stay, because the host sets them: 20,000 characters for a
`SKILL.md` (ADR 0006), and 10,000 for the hook output that holds `rules.md`
(ADR 0004). ADR 0009 says when a sentence comes into a text and when it goes
out.

## Consequences

Good: a pull request that changes a text changes no number beside it, and
two branches that change two texts of one skill have no conflict on the
lines of a record.

Bad: no check shows that a text grew by small steps. The growth report of a
release adds them up for each skill, but its reader judges the growth of a
text only when it is one of the ten places of the repository that gained the
most lines. A side file can grow so long that an agent reads it in part, and
nothing fails. The size of a flow is written nowhere: who needs it adds up
its files.

## Invariants

None: no `Check:` line sees a `.md` file.

## Confirmation

Review only. At a release, `.claude/skills/release/scripts/growth.sh` prints
the size of the text of each skill whose size changed.
