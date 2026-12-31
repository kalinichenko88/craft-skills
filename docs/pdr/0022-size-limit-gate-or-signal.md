# 0022 A file does one job, and nothing in craft limits its size

- Status: accepted
- Level: feature
- Date: 2026-12-09

## Updates

- 2026-12-31 #643: Title. Was: "A size limit is a signal: only a new job is split out of a file past it".
- 2026-12-31 #643: Decision. Was: "We will make a `lines` or `files` check of `craft:architecture` a signal, not a gate."
- 2026-12-31 #643: Rests on, Revisit when, Options considered, Links and Checked. Rewritten for the new decision; the old text is at `7b066a4`.

## Decision

We will have no check on the size of a file or a folder in craft. A file does
one job. A change that adds a new job puts it into a file of its own, and a
change that continues the job of a file goes in as it is, at any length. The
jobs of a file are the whole judgement, at the change and in the review. An
architecture file that still holds a `lines` or a `files` check keeps working:
`invariants.sh` prints `size check, not run` for it, no gate and no review
judges by its number, and the agent asks whether it goes out only in a change
that edits the architecture file for another reason.

## Rests on

- The person, 2026-12-28 and 2026-12-29 (#643): a limit is a number with no
  judgement behind it. It cannot tell a file that grew with a reason from one
  that grew without one, and an agent then works for the number.
- The split task of `tests/architecture_eval.sh`, discount codes in a cart
  file, on 2026-12-31, with no size check in the project and no limit in the
  text: 10 of 10 runs put the server check of a code outside the cart file, 5
  of 5 in the arm `skill` and 5 of 5 in the arm `line`. In 9 runs it is in a new
  file of the discount, and in 1 in the file of the cart's requests, which the
  run split out first. With the limit, by the same measure, it was 9 of 10 on
  2026-12-10 and 10 of 10 on 2026-12-13.
- What that measure does not count, in the same 10 runs: 6 also put the
  percent of the discount outside the cart file, and 4 left it in the cart's
  total. 1 split the jobs that the cart file already had, in a commit before
  the feature. The December runs gave 7 of 10 and 6 of 10 here, but by a looser
  counter, which also took a feature commit with a later commit after it: by
  that counter, these 10 runs give 8 of 10. The logs of December are gone, so
  nothing says how many of the 7 and the 6 were such splits.
- A check that failed the run, in the sessions of the author in two private
  projects with a limit of 400 lines (#520): it failed in 31 of 183 sessions,
  and in 4 of them the agent cut code or moved it out only to meet the number.
  In one project, 19 code files had 391 to 400 lines, against 5 with 401 to
  410.
- A sample of 11 sessions with a failed size check, read on 2026-12-28: in 5
  the agent cut or split a file to meet the number, and in none did the text
  around the output judge the jobs of the file.
- A private project with several users, read on 2026-12-29, with the check as
  a signal: 105 of about 2,800 code files were past a limit of 400 lines, its
  `debt` list held 87 paths, and the users reported that a change with new
  logic met a complaint about the number each time.

## Revisit when

A file takes a second job in a change that the review does not flag, twice;
or real sessions show, twice, that a file grows with no reason and no word of
it.

## Options considered

- A signal that fails nothing, as from 2026-12-09 to 2026-12-31: the number
  has no judgement behind it, at least 12 passages of the skills only kept it
  from use, and the users of a team still met it.
- A gate: one line past the limit decides, and the cheapest way to pass it is
  a shorter file.
- A margin: a check fails only past the limit and a share of it. The pile-up
  moves to the new edge.
- A verdict in each review for the files that a change makes larger: declined
  on 2026-12-29, until real sessions show the need.

## Links

#520, #521, #592, #643, PDR 0005, ADR 0016
