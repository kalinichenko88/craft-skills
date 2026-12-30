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
5. The job `scenarios-text` of the pull request reads each changed scenario
   file against the files of its row in `tests/scenarios_text_eval.sh`. Beside
   `LOST`, it prints `NO LINE` for each other item that most runs on the
   working tree find in no file of the row, and stays green on it (ADR 0007).
   Before the merge, read its log for each item of a scenario that you added
   or changed, also when you changed only its Given or When. A `NO LINE` is a
   sign, not a proof: look for the item in the files of the row yourself. When
   they do not give it, correct a wrong item. For a right one, add to the row
   the file that gives it, when the flow reads that file, or change the skill
   by `skill-text.md`, next to this file, or say in the pull request why the
   item stays.
