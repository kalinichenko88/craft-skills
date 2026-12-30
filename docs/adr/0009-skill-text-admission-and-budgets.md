# 0009 A case gets a sentence in skill text only after a failing run, a cut needs runs on the base and on the branch, and each text has a size budget

- Status: accepted
- Date: 2026-11-15

## Updates

- 2026-11-15 #412: Consequences, Bad. Was: "Until the checks exist, review alone keeps the rule, and compares a text with its size at the base (#412, #417)".
- 2026-11-15 #412: Confirmation. Was: "The record of sizes and its check in `make check`: #412".
- 2026-11-15 #413: Context. Was: "`rules.md`, 11,672 characters, goes into each session and each subagent".
- 2026-11-15 #413: Options considered. Was: "five side files, three `SKILL.md` files and `rules.md` are past their numbers".
- 2026-11-15 #414: Context. Was: "goes into each session and each subagent".
- 2026-11-15 #414: Decision, the table of budgets. Was: "It goes into each session and each subagent".
- 2026-11-16 #417: Consequences, Bad. Was: "Review alone keeps the admission rule until review-loop asks for a failing run (#417)".
- 2026-11-16 #417: Confirmation. Was: "#417 puts the ask for a failing run into review-loop, and #418 gives the rule to an agent that edits the text of a skill".
- 2026-11-16 #415: Decision, the table of budgets. Was: "A flow: the files that one scenario reads | No growth; a target after the map of its files (#415)".
- 2026-11-24 #485: Status. Was: "accepted, narrowed by 0010".
- 2026-11-24 #485: Context. Was: "ADR 0006 caps each `SKILL.md` at 20,000 characters, and lets a file under the cap grow up to it".
- 2026-11-24 #485: Options considered. Was: "ADR 0006 alone: a `SKILL.md` under the cap grows with no decision" and "Supersede ADR 0006: its cap and the reason for it hold. One point of it changes, so it gets the Status `accepted, narrowed by 0009`, the form that the person decided on 2026-11-13 (#267)".
- 2026-11-24 #485: Decision. Was: "We will record the size of each `SKILL.md`, each side file and `rules.md` in the repository, and of each flow that has a named list of its files." and "A text that grows past its recorded size fails `make check` until the same pull request changes the record. This narrows one point of ADR 0006: there, a `SKILL.md` under the cap can grow up to 20,000 characters with no decision. The cap of ADR 0006, its count and its debt list hold."
- 2026-11-24 #485: Confirmation. Was: "as ADR 0010 narrows it".
- 2026-11-25 #466: Decision. Was: the steps, with the 10 runs of step 1, for each text: "We will admit a sentence for a case into the text of a skill, a side file or `rules.md` by these steps."
- 2026-12-29 #680: Title. Was: "A case gets a sentence in skill text only after a failing run, and each text has a size budget".
- 2026-12-29 #680: Decision. Added the rule for a cut, with its reason in *Context*, its declined options in *Options considered*, its cost in *Consequences* and its line in *Confirmation*.
- 2026-12-30 #664: Decision. Was: "The host's cap of 10,000 characters on each of the two parts of `rules.md` holds beside them". `rules.md` goes in one output (ADR 0004).

## Context

The text of the skills is the product (`docs/ARCHITECTURE.md`). Each bug
from a real run added a sentence for its case to a skill, and the review of
each fix found a narrower case in its next round. No record said when a case
earns a sentence.

ADR 0006 caps each `SKILL.md` at 20,000 characters. Before this ADR, a file
under the cap could grow up to it. The cap does not see where the cost is.
In 14 days the github skill put 9.7 million characters of its `SKILL.md` into context,
and 15.2 million of its side files. `rules.md`, 11,672 characters on
2026-11-15, goes into each session and each subagent, but an `Explore`
subagent of Claude Code (PDR 0012). A side file is a file beside a `SKILL.md`
that the skill sends the agent to read; a `README.md` is not one. On
2026-11-15, five side files have more than 10,000 characters, the largest
19,704, and three `SKILL.md` files have more than 15,000.

The study of 2026-11-15
(`docs/research/2026-11-15-skill-text-breadth.md`) compared the advice of
Anthropic and OpenAI with the project's runs. Both vendors advise against a
list of edge cases in a prompt, and for a rule that follows a measured
failure. In the project, one reported gap failed 0 of 10 runs and was
closed (#186), and a gap that a review found failed 9 of 10 and was fixed
(PR #261). About a third
of 19 open issues were false results of the project's own evals or gaps in
the scenario texts. In a measurement by OpenAI, 23 of 108 cases changed
their result between repeats of one configuration, so 1 failure in 10 runs
cannot be told from noise.

The steps below say when a sentence comes in. Until 2026-12-29 only a lens
file of the review and a few rows of `CONTRIBUTING.md` asked for runs on both
sides, and no rule for each text said what proves that a sentence can go out.
The check in CI,
`tests/scenarios_text_eval.sh --changed` (ADR 0007), sees a lost rule only
when an item of a scenario states it, and #671 counts 61 rules with no such
item. After a split of side files, that check found two lost items (PR #438).

## Options considered

- An admission rule in an ADR, a budget for each kind of text, and a record
  of each text's size that a check holds: the rule and the reasons stay out
  of the text that an agent reads in a run. The checks and the one rule for
  a review are separate work (#412, #417, #418).
- The admission rule in `rules.md` or in each skill: each session then pays
  for a rule that only an edit of skill text needs.
- A hard cap for each budget now: five side files, three `SKILL.md` files
  and, on 2026-11-15, `rules.md` are past their numbers, and of the numbers
  below only the 20,000 of ADR 0006 is measured.
- The cap of ADR 0006 alone: a `SKILL.md` under the cap grows with no
  decision, and the side files, the flows and `rules.md` have no number.
- Supersede ADR 0006, or give it the Status `accepted, narrowed by 0009`, the
  form that the person decided on 2026-11-13 (#267): its cap and the reason
  for it hold, and since #405 a changed point is rewritten in the ADR's own
  file, so that one decision needs no two files. ADR 0006 holds that point.
- Ten runs for a lens file of the review too, as for each other text: a
  pass of its eval is three runs of each case, with 15 to 30 chances a case,
  and ten runs make a pass three times the cost, $14 to $37. Dropped on
  2026-11-25 (#466).
- A ceiling for each text, and a size of its own for a flow: dropped by
  ADR 0010. A cut leaves a ceiling stale, and the number of a flow can fail
  only on its arithmetic.
- For a cut, a rule by its kind, with no paid run for a repeat, a retelling
  of a script or a move: a split of side files lost two items (PR #438).
  Declined on 2026-12-29 (#680).
- No paid run for any cut: the check in CI does not see each lost rule.
  Declined on 2026-12-29 (#680).
- An exception for a cut that the person decides by name: such a cut changed
  the steps of a debt issue too, and its runs showed it (PR #681). Declined
  on 2026-12-29 (#680).
- For a cut, one number of runs and one threshold for each eval, as 10 runs
  a side and a fall in 3 of them: the price of a run differs from eval to
  eval. Or no measure, only "no worse": two reviewers can then judge one
  result in two ways. Declined on 2026-12-29 (#680).

## Decision

We will admit a sentence for a case into the text of a skill, a side file or
`rules.md` by these steps. They go in order, and the first step that holds
decides:

1. The failure does not show on the base text in at least 3 of 10 runs, with
   a counter checked on a known positive: write nothing, and close. This
   step does not stop a case of data loss or of a security hole.
2. An eval or the text of a scenario gives the failure, not the skill: fix
   the eval or the scenario.
3. The skill was not loaded, or its side file was not read: fix the load —
   the trigger, the path, the step of reading — not the rule.
4. A machine can check the behaviour, and it has no exception: a script, a
   validator or a hook. Remove the prose about it.
5. The case is an input of a script: a test of the script, with no prose.
6. A rule covers the class but is unclear: rewrite that rule in place, with
   its trigger, action, result, scope or reason. No new sentence.
7. The behaviour depends on a condition: one condition on a sign that can be
   seen, in an ordered list, at the point of the decision, in the file of
   the moment where it occurs. Not a rule and an exception.
8. Else a new sentence, with a run that fails before it and a run that
   passes after it, no worse on the neighbouring cases, and a search for a
   sentence to remove in the same pull request.

A false fact in a text, as a wrong path or a wrong number, is not a case: it
is corrected at once.

A lens file of the review, `code-lens.md` or `security-lens.md`, has another
measure for the runs of steps 1 and 8: `tests/review_loop_reader_eval.sh`,
three runs of each case with known defects. A part of such a lens joins
only with a gain that the sums of all passes of a text show, since three
runs of one case tell apart only a large effect (ADR 0013).

A cut, each removal of a sentence or of a part of one from `rules.md`, a
`SKILL.md` or a side file, except a false fact, needs the eval of its part on
the base and on the branch, and the result on the branch is no worse than on
the base:

- A repeat, a retelling of a script and a move to another file are cuts too.
  The rule has no exception, also for a cut that the person decides by name.
- The table of `CONTRIBUTING.md` names the evals. An eval covers the part
  when it can show the loss of the behaviour that the text gives. When none
  does, the pull request brings runs of the case that the text serves, on
  both sides.
- Before the first run, the person agrees to the price of one run and to the
  measure: the counts that decide, the number of runs on each side, and the
  difference that means "worse". The pull request records them. The check in
  CI runs with no such consent (ADR 0007).

We will keep these budgets, in characters as `jq -Rs length` counts them:

| Text | Budget | Reason |
| --- | --- | --- |
| A `SKILL.md`, cap | 20,000 | ADR 0006: the host keeps them after a compaction. Measured |
| A `SKILL.md`, target | 15,000 | Cost: 5,000 model tokens at 3 characters a token |
| A side file | 10,000 | Set by the study, not measured: Anthropic warns that an agent reads a long file in part |
| A flow: the files that one moment reads into one context, a line of `tests/text_size.txt` (ADR 0010) | No growth; its target is on its line (#415) | The side files of github cost more than its `SKILL.md` |
| `rules.md` | 6,000 | It goes into each session and each subagent, but an `Explore` subagent of Claude Code |

Of these numbers, only the cap of 20,000 fails a check. The others are
targets: a text past its target fails nothing. The host's cap of 10,000
characters on the hook output that holds `rules.md` stays beside them, with
its check (ADR 0004): this ADR changes no decision of ADR 0004.

We will record the size of each `SKILL.md`, each side file and `rules.md`
in the repository, and the files of each flow that has a named list of
them. The target of a flow goes into that record when its map gives one. A
text whose size is not its recorded size fails `make check` until the same
pull request changes the record; ADR 0010 gives the form of the record and
the reasons for it. ADR 0006 holds the cap, its count and its debt list.

## Consequences

Good: a finding that asks for a new case is a hypothesis until a run fails,
so a review round cannot add a sentence by its report alone. Growth of a
text past its record is a line in a diff that a reviewer sees. The reasons and the numbers
are in one place, out of the text that a run reads.

Bad: step 1 costs 10 runs before an edit, and step 8 the runs after it; for
a lens file of the review, a pass of its eval. The
numbers other than 20,000, and the 3 of 10 of step 1, have no measurement
behind them and can be wrong. A
record of sizes changes in most pull requests that edit a skill, and two
branches that edit one text conflict on its line. review-loop keeps only
a part of the admission rule, as PDR 0013 says. The rule
moves cases into evals and tests, and those have defects of their own.
Each cut costs the runs of two sides, and an answer of the person before
them. The two sides differ by noise too, and a measure can leave out a change
that the cut makes, as the longer steps of a debt issue in PR #681.

## Invariants

None: no `Check:` line sees a `.md` file.

## Confirmation

`tests/rules_test.sh` for the cap of 20,000. The record of sizes is
`tests/text_size.txt`, and `tests/text_size_test.sh` checks it in
`make check`, in the form of ADR 0010. The admission rule: review only;
review-loop keeps its part of it, as PDR 0013 says (#417), and
`.claude/rules/skill-text.md` gives the rule to
an agent that edits the text of a skill in this repository (#418). The rule
for a cut: review only; the same file and `CONTRIBUTING.md` give it (#680).
