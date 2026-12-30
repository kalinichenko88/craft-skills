# The growth report of a release

**Problem:** The repository grows with each release, and its owner cannot
tell a release that brought new function from one that brought waste: a size
limit fails both the same way.
**Touches:** `.claude/skills/release/SKILL.md:41`, step 3, where the person
says yes to the level; `skills/debt/scripts/clones.sh`, which finds copied
code; `skills/debt/suite-lens.md`, the shape of a reader's prompt;
`tests/text_size_test.sh`, the size check that #645 removes.

**Verdict:** do it another way than a size budget. Measured on 2026-12-28: a
budget gives a false alarm on 112 KB of text of five new skills, and it
misses 480 KB of copied files inside growth that looks fair.

## We decided

- No budget and no threshold: a number cannot tell waste from new function.
- A report with a verdict, once a release. Not at each pull request, and not
  in `make check`.
- It is in the release skill of this repository. The plugin does not ship it.
- A script prints three parts for the commits since a ref: the net lines by
  the type of the commit and the kind of file; the text of new skills beside
  the growth of the old ones; and waste by its shape on the whole tree. It
  runs by hand with any ref too, as `growth.sh v2.0.0`.
- One reader on Opus says for each place that grew what the growth bought,
  or what to remove and why. It judges by five rules:
  - a text of a skill: a new capability, or a measured failure;
  - a test: it catches a break that no other test catches;
  - a fixture: one copy, and a test reads it;
  - an eval: its question is still open;
  - a document: a file names it.
- The report and the verdict come at step 3 of `/release`, where the person
  already says yes to the level. They add no stop and stop no release.
- A finding that the tree bears out becomes an issue, at most three a
  release.
- The reader is tried first, on `v2.14.0..HEAD`. When the tree bears out
  none of its findings, or it faults fair growth, the reader is not built,
  and the script stays alone.
- No plan of steps (PDR 0025), and no issue: the pull request describes the
  work.

## I decided for you

- `growth.sh` reads commits only, `HEAD` and the ref, with `git` and `awk`:
  a changed file in the working tree does not change its numbers.
- The skill runs `clones.sh` beside `growth.sh`. The script does not call
  it: a module uses another through the text of its skill, and the test of
  the script then needs no fake `npx`.
- The kinds of file: `text` is `rules.md` and each `.md` under `skills/`
  but a `README.md`; `scripts` is the rest of `skills/` and `hooks/`;
  `tests` and `fixtures` split `tests/`; `scenarios`; `docs` is `docs/`,
  each `README.md` and the `.md` files at the root; `other` is the rest. A
  commit with no type of `craft:github` counts as `other`.
- The script also prints the ten places that grew most, so the reader has a
  list to read and does not choose one. A place is a file, or a folder of
  `tests/fixtures/<area>/`.
- A copy is a second tracked file with the same content, above 200 bytes:
  smaller files are equal by chance. A document with no name is a file
  under `docs/` whose file name no other tracked file holds; its own text
  does not count.
- For the copies and the documents with no name, the script gives the count
  on the whole tree, and the files that came after the ref: those that are
  so at `HEAD` and were not so at the ref. So a document that lost its last
  name counts, and so does a file that an edit made equal to another.
- The places are ranked by the net lines of `git diff --numstat`. The text
  of a skill is in bytes, as git stores it. A binary file counts in no line.
- The script exits with 0 whatever it finds, and with 2 for a wrong call or
  a ref that is no commit.
- The prompt of the reader is `.claude/skills/release/growth-lens.md`.
- The reader judges the ten places, each place of a copy and each document
  that came after the ref, and each clone of `clones.sh` in a file that the
  window changed. Older waste is in the counts of the report, and a release
  files no issue for it.
- The reader gives one of four answers for a place: `bought`; `cut`, with a
  proof from the tree; `not shown`, when neither the tree nor the pull
  request shows what the growth bought; `not judged`, for a kind with no
  rule, as a script or a scenario. Only `cut` becomes an issue.
- The proof comes from the tree, from `git` and from reads with `gh`: the
  pull request of a commit, whose number ends the subject, its issue or
  the README of the skill hold the runs of a measured failure.
- A copy is `cut` only when the reader names what reads each copy, and
  shows that they can read one file.
- A cut that the review of a pull request declined is no `cut`: the reader
  answers `bought`, with the reason that the `## Review` gives. In the
  trial, the reader asked to cut the equal files of the samples of the
  judge, which the review of the pull request that added them had declined.
- The question of an eval is open while `CONTRIBUTING.md` says when to run
  it and no other eval counts the same. The reader cannot search the
  issues: it reads only an issue whose number it has.
- A text of a skill is also `bought` when it moved from another file, and
  by what *When a case gets a sentence* in `.claude/rules/skill-text.md`
  lets into a text, which sums up ADR 0009 and ADR 0014. The lens does not
  repeat them: the reader reads that file.
- A fixture that only an eval reads counts as read.
- A clone of code is `cut` only when the three conditions of *Shared code
  or a copy* in `craft:architecture` hold, and the window added its lines.
- A place can get two answers, each for a part: a folder of fixtures can
  hold a part to cut and a part that a test needs.
- The trial is one run, with a lens written before it. A lens that changes
  after the run is tried once more on `v2.13.0..v2.14.0`, a window that it
  did not see.
- A spec under `docs/craft/specs/` is no document with no name: PDR 0025
  keeps each spec, and `skills/product/spec.md` asks no file to name
  it. The script leaves that folder out, so the count holds only what can
  be waste, and the lens says the same for a spec among the ten places.
- `filing.md` of `craft:github` gives the label of each issue.
- The `Verdict:` line of the reader counts each answer. The step shows the
  counts after the answers that the tree did not bear out are dropped.
- A move is not followed: a moved file counts as new. 2 of the 38 release
  windows up to 2026-12-28 moved a file, one each, so the header of the
  script names the limit, and what to do when a release moves a folder.
- The ref must be a commit that `HEAD` holds: the commits come from the ref
  to `HEAD`, and the places and the texts from the two trees. For another
  ref the script exits with 2.
- An old file that got an equal new file is no file that became a copy: the
  new file is. So the place of the new file gets the `after` line.
- The reader runs at each release. 0 of the 38 release windows up to
  2026-12-28 have no place with a net gain, so a condition for the call
  would skip nothing.
- A copy of a fixture is `bought` when what reads it cannot read the other
  file. A clone of code is no `cut` when a rule of `docs/ARCHITECTURE.md`
  asks for the copy, as its pattern for the functions of a script.
- This spec is in `docs/craft/specs/`, the place that PDR 0025 gives. It
  is the first file there, so `docs/ARCHITECTURE.md` gets the folder.

## Ways

1. **A report and a reader at a release.** Taken: a release comes each 2 to
   6 days with 7 to 15 commits, so the window is small and one reader is
   cheap.
2. A reader at each pull request. Not taken: one more reader on each pull
   request, and #531 already holds that question for code.
3. Two checks with zero as the limit in `make lint`, for copies and for
   documents with no name. Not now: on 2026-12-28 the tree has 169 copies
   and 14 such documents, so the checks fail until a clean-up. They can come after it.
4. A size budget for each kind of file. The person rejected it.

## Out

- A threshold, a budget, a check in `make check`, a verdict on each pull
  request.
- The clean-up of the copies and of the old plans.
- Text that says the same in other words in two files: no script finds it.
- A measured worth of a text, as a run with the text and a run without it.

## How we know it works

- `tests/release_growth_test.sh` builds a repository with a known history
  and compares each row.
- On this repository, the numbers are compared with the probes of
  2026-12-28: 82 groups of copies with 169 extra files and 479,696 bytes,
  and 14 documents with no name. Each difference gets its cause.
- The trial of the reader passes when the tree bears out one finding or
  more, and no finding faults fair growth, as a fixture that a test reads.
