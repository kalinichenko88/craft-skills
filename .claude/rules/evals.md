---
paths:
  - "tests/*_eval.sh"
  - "tests/fixtures/**"
  - "tests/scenarios_take_in.sh"
  - "tests/scenarios_take_in/**"
  - "tests/fake_gh.sh"
  - "tests/go_conventions_checks.sh"
  - "tests/go_conventions_log.sh"
  - "tests/go_conventions_harness.sh"
  - "tests/go_conventions_judge.sh"
  - "tests/skill_load_ts_checks.sh"
---

# Evals

An eval calls the model, and one run proves neither a failure nor a fix.
A result counts only against a control that ran in the same way.

1. Run an eval alone, with no review or other eval at the same time.
2. Before a zero counts, run the counter on a known positive: a regex that
   stops early counts zero too.
3. Run a control on the base text with the same number of runs as the
   variant. ADR 0009 asks for 10 runs before a case gets a sentence, and
   for a lens file of the review, `code-lens.md` or `security-lens.md`,
   three runs of each case of `tests/review_loop_reader_eval.sh`, compared
   by the sums of all passes.
4. Do not edit a skill while a batch runs: `tests/scenarios_eval.sh` reads
   the text of the checkout in each round.
