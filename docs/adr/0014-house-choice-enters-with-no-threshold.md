# 0014 A house choice of the person enters the text of a skill with no threshold, when the skill's README names its source

- Status: accepted
- Date: 2026-12-03

## Updates

- 2026-12-05 #563: Title. Was: "A house choice of the person enters the text of a conventions skill with no threshold".
- 2026-12-05 #563: Context. Was: the section had no paragraph on #563.
- 2026-12-05 #563: Options considered. Was: "No threshold for a house choice, and the steps of ADR 0009 for a practice".
- 2026-12-05 #563: Decision. Was: "We will let a house choice of the person enter the text of a conventions skill with no threshold, as each house choice of the spec of #522 entered `craft:go-conventions`: Q1 to Q7, and the rule for tests of Q9."
- 2026-12-05 #563: Consequences, Good. Was: "Good: the stack and the gate of the person are in the text from the first version."
- 2026-12-05 #563: Consequences, Bad. Was: "The eval still counts each choice, and the README of the skill gives the count."
- 2026-12-05 #563: Confirmation. Was: "Review only, and the kind of each line of the inventory,".
- 2026-12-06 #578: Decision. Was: "as `tests/go_conventions_rules.txt` names Q1 to Q7, Q12 and the rule for tests of Q9 of #522".
- 2026-12-07 #522: Decision. Was: "as `tests/go_conventions_rules.txt` names Q1 to Q7, Q12, Q13 and the rule for tests of Q9 of #522".
- 2026-12-30 #664: Context, Options considered. Cut, with no sentence corrected and no change of the decision; the text until then is at `94e3e25`.
- 2026-12-30 #687: Decision. Was: no sentence on the trigger of a step in `rules.md`. PDR 0025 has each step of craft go into `main` with its trigger.
- 2027-01-02 #755: Consequences, Bad. Was: "`craft:readme` has no eval."

## Context

[ADR 0009](0009-skill-text-admission-and-budgets.md) admits a sentence for a
case into the text of a skill only when the failure shows on the base text
in at least 3 of 10 runs. A case there is a defect that a run shows.

A house choice of the person is a decision, not a defect: the libraries and
the layout of `craft:go-conventions` (#522), or the job of each file in
`craft:readme` (#563). With no skill, a model does not know the choice: on
2026-12-02, Opus broke `go-flags` and `testify` in 10 of 10 runs of each of
the two Go tasks of the eval. So the threshold measures whether the model
knows the choice, and it would admit each preference of a long conventions
document too.

On 2026-12-01 the two readers of `craft:product` found that the threshold
does not tell a house choice from a defect, and the person chose their
option 1 for #522: a house choice is no case of the threshold. On 2026-12-05
the readers gave "do it another way" and "defer until a run fails" for #563,
and the person chose the skill. The reports of the readers are in *The worth
of the task* of
[the spec of #522](../superpowers/specs/2026-12-01-go-conventions-design.md)
and of [the spec of #563](../superpowers/specs/2026-12-05-readme-skill-design.md).
One reader of this decision named its risk: "house choice" becomes a label
by which any sentence skips step 1 of ADR 0009.

## Options considered

- No threshold for a house choice with a source, in the text of any skill,
  and the steps of ADR 0009 for a practice.
- No threshold for a house choice in a conventions skill only: the decision
  of 2026-12-03. Dropped on 2026-12-05: the choices of #563 are about a
  repository's front, not code, and they are decisions for the same reason.
- The threshold of ADR 0009 for each line: it does not tell a choice from a
  defect.
- No threshold for any line: practices enter with no run that shows a defect
  behind them.

## Decision

We will let a house choice of the person enter the text of a skill with no
threshold, when the choice has its source: the spec, the PDR or the issue in
which the person made it. When the choice is a step, its trigger in `rules.md`
enters with it. The skill's README lists its choices with their
sources, or names a list that does, as `tests/go_conventions_rules.txt`
names the decisions of #522 and of its spec. The sources stay
in the README, not in `SKILL.md`. A house choice is a decision that the
person makes, as a library, a layout, a gate, the job of a file or the steps
of a call. A fact, as a limit of a platform with its source, is no choice
and no case. Another sentence with no such source is a practice. The steps of ADR 0009 still hold for a
practice, a rule whose breach is a defect: a practice enters the text when
it fails in at least 3 of 10 runs on the base text.

## Consequences

Good: the stack and the gate of the person are in the text from the first
version, and so are the choices of `craft:readme` (#563).

Bad: a choice can stay in the text when no run shows that the text changes
what an agent does. In `craft:go-conventions`, the eval still counts each
choice, and the README of the skill gives the count. For `craft:readme`, the
case `front` of `tests/flows_eval.sh` runs one call, and counts no choice.
"House choice" can become a label by which any sentence skips step 1
of ADR 0009: the source in the README is the fence, and a sentence with no
source is a practice.

## Invariants

None: no `Check:` line sees the text of a skill.

## Confirmation

Review only: a review reads the list of choices in a skill's README against
its text, and a sentence that is neither on the list, nor a fact with its
source, nor a practice with its run, is a finding. And the kind of each line of the inventory,
`tests/go_conventions_rules.txt`, which keeps `choice` apart from
`practice`: `tests/go_conventions_checks_test.sh` fails on a line whose kind
is not `choice`, `practice` or `open`.
