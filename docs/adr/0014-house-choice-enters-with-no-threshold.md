# 0014 A house choice of the person enters the text of a conventions skill with no threshold

- Status: accepted
- Date: 2026-12-03

## Context

[ADR 0009](0009-skill-text-admission-and-budgets.md) admits a sentence for a
case into the text of a skill only when the failure shows on the base text
in at least 3 of 10 runs. A case there is a defect that a run shows.

#522 asks for `craft:go-conventions`. Its questions Q1 to Q7, and the rule
for tests of Q9, hold the house choices of the person for Go: the libraries,
the layout, no `vendor/` and the lint gate. A house choice is a decision, not
a defect. With no skill, a model does not know the choice: on 2026-12-02,
Opus broke `go-flags` and `testify` in 10 of 10 runs of each of the two Go
tasks of the eval. So for a house choice, the threshold measures whether the
model knows the choice. The threshold would also admit each preference of
the conventions document behind the skill, about 130,000 characters.

On 2026-12-01, the two readers of `craft:product` found that the threshold
does not tell a house choice from a defect, and the person chose their
option 1: a house choice is a decision, not a case of the threshold. The
report is in *The worth of the task* of
[the spec of #522](../superpowers/specs/2026-12-01-go-conventions-design.md).

## Options considered

- No threshold for a house choice, and the steps of ADR 0009 for a practice:
  the text holds the decisions of the person, and only the practices that a
  run shows to fail.
- The threshold of ADR 0009 for each line: a model with no skill breaks a
  choice that it does not know in about 10 of 10 runs, so the threshold does
  not tell a choice from a defect.
- No threshold for each line: the whole document goes into the text, with no
  run that shows a defect behind a practice.

## Decision

We will let a house choice of the person enter the text of a conventions
skill with no threshold, as each house choice of the spec of #522 entered
`craft:go-conventions`: Q1 to Q7, and the rule for tests of Q9. A house
choice is a decision that the person makes in an issue or a spec, as a
library, a layout or a gate. The steps of ADR 0009 still hold for a
practice, a rule whose breach is a defect: a practice enters the text when
it fails in at least 3 of 10 runs on the base text.

## Consequences

Good: the stack and the gate of the person are in the text from the first
version.

Bad: a choice can stay in the text when no run shows that the text changes
what an agent does. The eval still counts each choice, and the README of the
skill gives the count.

## Invariants

None: no `Check:` line sees the text of a skill.

## Confirmation

Review only, and the kind of each line of the inventory,
`tests/go_conventions_rules.txt`, which keeps `choice` apart from
`practice`: `tests/go_conventions_checks_test.sh` fails on a line whose kind
is not `choice`, `practice` or `open`.
