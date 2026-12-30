---
paths:
  - "scenarios/**"
---

# The text of a scenario

1. Before the edit, read `scenarios/README.md`, the shape of a scenario, and
   `scenarios/TERMS.md`, the words for the things.
2. Give each case one outcome: the paragraph at the top of the file, its
   row in the table of `scenarios/README.md` and each scenario that holds
   the case give it the same outcome.
3. A term means what its row in `TERMS.md` says, and nothing more. A word
   that a case turns on, and that is not a git word or a word in its plain
   meaning, gets its row before a scenario uses it.
4. After the edit, run `scenarios/check.md` by hand, as `CONTRIBUTING.md`
   says: it reads the scenarios against each other.
5. The job `scenarios-text` of the pull request reads the scenario file
   against the files of its row in `tests/scenarios_text_eval.sh`. For a pull
   request from a fork, run the eval by hand with `--changed`. It prints
   `NO LINE` for an item that no file of the row gives, and stays green
   (ADR 0007). So before the merge, read its log for each item that you added
   or changed. When one is there, correct the item, or add the file that gives
   it to the row, or say in the pull request why the item stays. A sentence
   goes into a skill for it only by the steps of ADR 0009.
