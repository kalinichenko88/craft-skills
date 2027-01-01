# 0005 The architecture skill stays whole

- Status: accepted
- Level: feature
- Date: 2026-11-08

## Decision

We will keep `craft:architecture` with its decision steps, its rules of
decomposition and its rules of ADRs. It does not shrink to the ADR rules,
and it does not go. This answers Q-1 of `PRODUCT.md`.

## Rests on

- The full run of `tests/architecture_eval.sh` at `e7b8855`, 5 runs for each
  arm and task, 60 Opus sessions
  ([#87](https://github.com/kalinichenko88/craft-skills/issues/87#issuecomment-6446132028)).
  The split of a file past its limit, in a commit of its own before the
  feature: 0 of 5 with no file and no skill, 0 of 5 with the architecture
  file alone, 5 of 5 with the skill, 5 of 5 with the skill and the
  `CLAUDE.md` line.
- By the rules of #99, *What the numbers decide*: the arm with no file and no
  skill was not as good as the others, so the skill does not go; the arm with
  the file alone was not as good as the arm with the skill and the line, so
  the skill does not shrink to the ADR rules.
- In the same run, the description alone loaded the skill before the first
  write in 15 of 15 runs.

## Revisit when

A run of `tests/architecture_eval.sh` gives an arm with no skill the same
count as the arms with the skill on each task.

## Options considered

- Remove the skill: the split came in 0 of 5 runs with no skill.
- Keep only the ADR rules and the template: the split came in 0 of 5 runs
  with the architecture file alone.
- Keep it whole: the split came in 5 of 5 runs with the skill.

## Links

#87, #99, PR #169, #170, #171

## Checked

- 2026-12-01 #521: the product check of a default file size in each
  conventions skill, and of the first architecture file offered at the
  first task, read this ground again. It holds, and it was the evidence
  against a bare number: the split came in 0 of 5 runs with the
  architecture file alone, so a size that the agent only reads is no proof
  that it changes what the agent writes. #521 went to `Later`, blocked by
  #520. Its first step is 10 runs on the base text, after #520 is decided.
- 2026-12-10 #520: the split task ran again on the text of PDR 0022, where a
  size limit is a signal. 7 of 10 runs split the file in a commit before
  the feature, and 9 of 10 put the new job into a file of its own. The
  person read this ground as a new job in a file of its own, and it
  holds.
- 2026-12-13 #592: the split task on the text of #592, where the reader of
  `craft:product` no longer asks for a split. 10 of 10 runs put the new job
  into a file of its own, 6 of 10 in a split commit before the feature: 4
  of 5 in the arm `skill`, 2 of 5 in the arm `line`. It holds.
- 2026-12-31 #643: the split task with no size check in the project and no
  limit in the text, where PDR 0022 takes the limits out of craft. 10 of 10
  runs put the server check of a code outside the cart file, 5 of 5 in each of
  the arms `skill` and `line`; in 4 of them, the percent stayed in it. 1 of 10
  split the file in a commit before the feature; by the looser counter of the
  two lines above and of *Rests on*, it is 8 of 10 (PDR 0022). The arms with no
  skill did not run. It holds on the reading of 2026-12-10, a new job in a file
  of its own.
