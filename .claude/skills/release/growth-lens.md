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
- each place of a copy, and each document, that the report gives after the
  ref;
- each clone whose lines the window added: check with
  `git diff <ref>..HEAD -- <file>`. A clone whose lines are older is no
  finding of this release.

The other counts of the report are the state of the whole tree: judge none
of them.

For each place, read its change, `git diff <ref>..HEAD -- <place>`, and
what uses it: `git grep` for its name. A subject of
`git log <ref>..HEAD -- <place>` ends with the number of its pull request.
The description of that pull request, and the issue that it closes, say why
the change came.

What a place bought, by its kind:

- **A text of a skill**, as `rules.md` or an `.md` file under `skills/` but
  a `README.md`: a new capability, or a failure that runs measured. The
  pull request or its issue gives the count of those runs.
- **A test:** it catches a break that no other test catches. For `cut`,
  name the other test, and the break that both catch.
- **A fixture:** there is one copy of it, and a test or an eval reads it.
  For `cut` of a copy, name what reads each copy, and show that they can
  read one file.
- **An eval:** its question is open: an open issue names the eval, or
  `CONTRIBUTING.md` says when to run it. And no other eval counts the same.
- **A document:** a file other than itself names it.
- **A clone of code:** the three conditions of *Shared code or a copy* in
  `skills/architecture/SKILL.md` decide. `cut` only when all three hold.

A place of another kind, as a script or a scenario, has no rule here.

Give one answer for a place, or two when only a part of it is waste, each
with its part:

- `bought`: what it bought, in a few words.
- `cut`: what to remove or to join, and the proof: a `path:line`, or a
  command and what it prints. With no such proof, the answer is not `cut`.
- `not shown`: neither the tree nor the pull request shows what the growth
  bought. Say what you looked for.
- `not judged`: the kind has no rule here.

Return one line for each answer,
`<answer> | <place> | <net lines> | <the claim> | <the proof>`, with paths
from the root. Then a line `Verdict:` with one sentence: the growth is
fair, or the count of the `cut` answers and the lines that they remove. No
`cut` is a valid answer.
