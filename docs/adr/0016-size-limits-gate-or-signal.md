# 0016 No invariant limits the size of a file or a folder

- Status: accepted
- Date: 2026-12-09

## Updates

- 2026-12-31 #643: Title. Was: "The size limits I-8 and I-9 are signals, not gates".
- 2026-12-31 #643: Decision. Was: "We will state I-8 and I-9 as signals: a code file past 330 lines, or a folder past 10 code files of its own, is a sign to count its jobs."
- 2026-12-31 #643: Context, Options considered, Consequences, Invariants and Confirmation. Rewritten for the new decision; the old text is at `7b066a4`.

## Context

PDR 0022 takes the size limits out of `craft:architecture`: a file does one
job, and a new job goes into a file of its own, at any length. Until then,
`invariants.sh` had two kinds of check for a size, `lines` and `files`, and
this repository had two invariants with them: I-8, 330 lines for a code
file, and I-9, 10 code files for a folder. They failed the run until
2026-12-09, and were a signal after it. An architecture file of a user can
still hold such a check, with a `debt` list of many paths.

## Options considered

- Take out both kinds of check, and read an old one as no check: the script
  prints `size check, not run` for its invariant and fails nothing.
- Take them out, and give an old check as a line that the script cannot read:
  the run exits 2 in each project that holds one, until a person edits its
  architecture file.
- Keep them as signals, as from 2026-12-09 to 2026-12-31: the number has no
  judgement behind it, and at least 12 passages of the skills only kept it
  from use.
- Keep "MUST" in I-8 and I-9: the gate of #520, under which agents cut files
  to the number.

## Decision

We will have no check on the size of a file or a folder. `checks.awk` reads
a `Check: lines` or a `Check: files` line of an earlier version as the kind
`size`, and no more of it, and `invariants.sh` prints
`I-<n> size check, not run`. I-8 and I-9 go out of `docs/ARCHITECTURE.md`,
and their numbers are not used again.

## Consequences

Good: no number stands between a change and the question of its job, and
the script loses about 40 lines, the listing of the base's files among them.

Bad: no script shows a file that grows with a second job. Only the author's
step 4, the review of the architecture and the debt map see it.

## Invariants

I-8 and I-9, removed.

## Confirmation

`tests/architecture_scripts_test.sh`: a size check of an earlier version does
not run and fails nothing. A new job in a file that does another: review only.
