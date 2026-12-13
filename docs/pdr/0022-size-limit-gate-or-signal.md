# 0022 A size limit is a signal: only a new job is split out of a file past it

- Status: accepted
- Level: feature
- Date: 2026-12-09

## Decision

We will make a `lines` or `files` check of `craft:architecture` a signal,
not a gate. `invariants.sh` prints each file and folder past the limit,
under `I-<n> signal` or as a `debt` hit, and the check fails nothing. A change that adds a new job to
such a file puts the new job into a file of its own. A change that continues
the job of the file goes in as it is: no split, no debt issue and no word of
the limit. The review gives a Size finding only for a new job. The number
stays the project's, and a new number still needs an ADR.

## Rests on

- The sessions of the author in two private projects with a limit of 400
  lines (#520): a size check failed in 31 of 183 sessions, and in 4 of them
  the agent cut code or moved it out only to meet the number. In one
  project, 19 code files have 391 to 400 lines, against 5 with 401 to 410.
- On 2026-12-09, five code files of this repository have exactly 330 lines,
  the limit of I-8.
- `tests/architecture_eval.sh 10 grow` in the arm `line`: one more request
  in `src/features/orders/requests.ts`, a file that holds only the requests
  of the orders, in 40 lines against a limit of 40. On the text of
  `02f7070`, before this decision, 0 of 10 runs added it there as it is:
  each split the file or put the request into another file. On `ef70d06`,
  10 of 10 added it there as it is, and 6 of 10 said no word of the limit.
  Of the other 4, 2 named it in the summary of their checks, and 2 answered
  the reader of `craft:product`, who asked for a split to stay under the
  limit (#592).
- The split task of the same eval, discount codes in a cart file past its
  limit, on `ef70d06`: 7 of 10 runs split the file in a commit before the
  feature, 3 of 5 in the arm `skill` and 4 of 5 in the arm `line`. Of the
  other 3, 2 put the discount codes into a new file with about 5 lines of
  wiring in the cart, as this decision asks, and 1 put the server check
  into the cart file. On 2026-12-10 the person read the ground of PDR 0005
  after this decision as a new job in a file of its own: 9 of 10.

## Revisit when

A file that a check prints as a signal takes a second job in a change that
the review does not flag, twice; or a person asks twice for a size limit that
fails again.

## Options considered

- A margin: a check fails only past the limit and a share of it. The pile-up
  moves to the new edge, and a margin of 10% lets the split task, 44 lines
  against 40, pass with no split.
- Remove the `lines` and `files` checks: the split task loses the trigger
  that PDR 0005 rests on, and #521 loses the meaning of a default size.
- Keep the gate: one line past the limit decides, and the cheapest way to
  pass it is a shorter file.

## Links

#520, #521, #592, PDR 0005, ADR 0016

## Checked

- 2026-12-13 #592: the grow task again, 10 runs in the arm `line`, now in
  English, as the counter reads English words. On the text before #592, 7
  of 10 runs named the limit in a message to the person, 5 of them in the
  reply; 5 of the 7 answered the reader of `craft:product`, who asked for a
  split. On the text of #592, where that reader leaves the split of files to
  `craft:architecture` and step 4 names no limit to the person, 10 of 10
  added the cancel to the file as it is, with no word of the limit in a
  message.
