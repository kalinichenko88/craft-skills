# 0023 The debt map reads the tests of its hotspots, with one Opus reader per area

- Status: accepted
- Level: feature
- Date: 2026-12-16

## Decision

We will read the tests of the hotspots in the debt map of `craft:debt`. The
test files of the table of `measure.sh`, and the test files that check its
other files, in any folder, are grouped by their folder, and the three
folders with the highest score are the areas. One reader on Opus reads each
area for tests that are hollow, stale, redundant or heavy, by the kinds of
the tests review of a branch. The findings that hold against the code go
into one debt issue, outside the three places of a run, as the issue of the
instruction files does. While that issue is open, the debt map does not read
the tests again.

## Rests on

- The tests review of a branch reads only the tests of the code that the
  branch changes. On 9 merged pull requests it found 11 defects in tests that
  the review loop had not reported, 6 of them redundant or heavy (#60).
- A private project with 227 test files, started on 2026-11-11, where the
  tests review of a branch ran in 61 of 114 sessions: one Opus reader on each
  of four areas, 63 test files, found 31 candidates. 27 held against the
  code, 2 of them already filed by an earlier debt map; 3 were nits and 1
  did not hold. 5 of the 27 were hollow: each passed with the behaviour it
  names broken.
- The two areas with files in the top 15 of `measure.sh` gave 22 of the 27,
  and 4 of the 5 hollow tests; the two areas with none gave 5, and 1 hollow
  assertion.
- The four readers took 878,000 tokens: 141,000 to 304,000 an area, 4 to 8
  minutes each in parallel. At the price of 2026-12-16, Opus 5.5 costs $4 and
  $20 per million tokens of input and output, Sonnet 5.5 $2 and $10, Haiku
  5.5 $0.10 and $0.50 up to 100,000 tokens of a prompt
  (https://platform.claude.com/docs/en/about-claude/pricing).
- On two of the areas, with the same prompt, one run a model: Opus named 13
  of the findings that held, and 3 of 3 hollow tests; Sonnet named 5 and 0 of
  the 3, with 3 claims that did not hold; Haiku named 4 and 0 of the 3.
- The person chose Opus and the hotspots on 2026-12-16, with these counts.

## Revisit when

The person closes the tests issue of a debt map as not planned; or Sonnet,
on the areas of a real suite where Opus names hollow tests, names at least
two thirds of them. `tests/debt_suite_eval.sh` cannot show it: on its
fixture of one file, Sonnet passed 3 of 3 runs, as Opus did.

## Options considered

- The whole suite, one reader an area: about 3.2 million tokens a run on
  the project of the measurement.
- Sonnet or Haiku as the reader: 2 to 40 times cheaper per token, and none
  of the hollow tests.
- A re-measure of the open issue that merges its old findings with the new
  ones: it drops a finding that is not fixed when a reader does not name it
  again, and no run measured how often a reader does. In the review of this
  decision, each rule of the merge drew a new defect, six rounds running.
- No step: the tests review of a branch alone, which leaves a test that a
  merged branch made redundant until someone changes its code.

## Links

#147, #60, `skills/debt/SKILL.md` step 6, `skills/debt/suite-lens.md`,
`skills/review-loop/tests-lens.md`
