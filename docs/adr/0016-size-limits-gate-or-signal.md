# 0016 The size limits I-8 and I-9 are signals, not gates

- Status: accepted
- Date: 2026-12-09

## Context

PDR 0022 makes a `lines` or `files` check of `craft:architecture` a signal:
`invariants.sh` prints each path past the limit under `I-<n> signal`, and
fails nothing. A new job in such a file goes into a file of its own; more of
the same job goes in as it is. I-8 and I-9 said "MUST", so the architecture
lens would still report a file of 331 lines as a breach of the statement that
the check does not find. On 2026-12-09, five code files of this repository
have exactly 330 lines, the limit of I-8, and `invariants.sh` had 329 before
#520.

## Options considered

- Restate I-8 and I-9 as signals, with the same numbers and the same
  `Check:` lines: the statement and the check say the same thing again.
- Keep "MUST" in the statements: the check prints a signal, and the review
  reports each file past 330 lines as a breach of the statement, which is the
  gate of #520 by another way.
- Remove I-8 and I-9: this repository loses the sign to count the jobs of a
  file, and the numbers that its review reads.

## Decision

We will state I-8 and I-9 as signals: a code file past 330 lines, or a
folder past 10 code files of its own, is a sign to count its jobs. A new job
in it goes into a file or a folder of its own. The numbers and the `Check:`
lines stay as they are, and a new number still needs an ADR.

## Consequences

Good: a change that continues the job of a file at 330 lines goes in as it
is, with no cut to the number.

Bad: no check stops a file that grows past 330 lines with one job: only the
review and the debt map of `craft:debt` see it.

## Invariants

I-8 and I-9, amended.

## Confirmation

`make check` prints I-8 and I-9 as `signal` when a path is past its limit,
and fails nothing for them. A new job in such a path: review only.
