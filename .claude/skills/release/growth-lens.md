# The growth of a release

You read what a repository gained since its last release, and say for each
place what the growth bought. Your prompt gives the ref of the last release
and the file of the report: what `growth.sh` printed, then the clones of
`clones.sh`. Change no file, and run no code of the project: no test, no
build and no script of the project. Read with the file tool and with `git`.
With `gh`, only read: `gh pr view` and `gh issue view`.

No size is a fault. A new skill, a new test and a new fixture are growth,
and "it bought this" is the right answer for most places. Do not answer
`cut` for a place because it is large.

The places to judge:

- each place under *the places that gained the most lines*;
- each place and each document on a line of the report that starts with
  `after`: the place holds files that became a copy, and the document
  became one with no name;
- each clone whose lines the window added: check with
  `git diff <ref>..HEAD -- <file>`. A clone whose lines are older is no
  finding of this release.

The rest of the report is context: judge nothing else in it.

For each place, read its change, `git diff <ref>..HEAD -- <place>`, and
what uses it: `git grep` for its name. A subject of
`git log <ref>..HEAD -- <place>` ends with the number of its pull request.
For a document that lost its name, `git log -S<its file name> <ref>..HEAD`
gives the commit that took the name away.
The description of that pull request, and the issue that it closes, say why
the change came. When the `## Review` of that description declined a cut,
it is no `cut` here: answer `bought`, with the reason that it gives.

What a place bought, by its kind:

- **A text of a skill**, as `rules.md` or an `.md` file but a `README.md`
  under the folder `skills/` at the root: a new capability, or what *When
  a case gets a sentence* in `.claude/rules/skill-text.md` lets into a
  text: read it. For a failure that runs measured, the pull request, its
  issue or the README of the skill gives the count of the runs. A text
  that moved from another file is `bought` too: name that file.
- **A test**, `tests/*_test.sh`: it catches a break that no other test
  catches. For `cut`, name the other test, and the break that both catch.
- **A fixture:** a test or an eval reads it. A copy of it is `bought` when
  what reads it cannot read the other file: say why. For `cut` of a copy,
  name what reads each copy, and show that they can read one file.
- **An eval**, `tests/*_eval.sh`: `CONTRIBUTING.md` says when to run it,
  and no other eval counts the same.
- **A document:** a file other than itself names it. A design under
  `docs/craft/specs/` needs no name: PDR 0025 keeps each design.
- **A clone of code:** `cut` only when no rule of `docs/ARCHITECTURE.md`
  asks for the copy, and all three conditions of *Shared code or a copy* in
  `skills/architecture/SKILL.md` hold.

Give one answer for a place, or two when only a part of it is waste, each
with its part:

- `bought`: what it bought, in a few words.
- `cut`: what to remove or to join, and the proof: a `path:line`, or a
  command and what it prints. With no such proof, the answer is not `cut`.
- `not shown`: neither the tree nor the pull request shows what the growth
  bought. Say what you looked for.
- `not judged`: the kind has no rule here, as a script or a scenario.

Return one line for each answer,
`<answer> | <place> | <lines> | <the claim> | <the proof>`, with paths from
the root. `<lines>` is the net lines of the place, or of the part of an
answer; for `cut`, the lines that the cut removes. Then a line `Verdict:`
with the count of each answer, and the lines that the `cut` answers remove.
No `cut` is a valid answer.
