# `invariants.sh`

```bash
bash <dir>/scripts/invariants.sh [ref]
bash <dir>/scripts/invariants.sh --new-since <base> [ref]
```

Run it from the project's checkout. With no ref it reads the working tree,
with the untracked files that git does not ignore; with a ref, that commit.
`<base>` is the base of the branch:
`git merge-base origin/<default branch> HEAD`, or
`git merge-base <default branch> HEAD` where there is no `origin`. With a
ref, the ref takes the place of `HEAD`.
It runs each `Check:` line of the architecture file (syntax: `first-file.md`)
and prints one line per invariant:

```
I-1 FAIL
  new src/feature/b.ts:1:fetch(v);
  src/feature/list.ts:2:const r = fetch('/list');
  debt src/legacy/summary.ts:12:fetch(x);
I-2 PASS
  no longer debt src/legacy/old.ts
I-3 size check, not run
I-4 review only
```

Under each invariant: the hits that break it; then `debt`, the hits under a
path of its `debt` list; then `no longer debt`, a path of the list with no hit,
which leaves the list. With `--new-since`, the script also runs each invariant
at the base, by the base's own architecture file: the invariant with the same
number. `new` marks each hit that the base does not have with the same status,
as a hit outside the `debt` list or as a debt hit: those are the branch's. So a
hit is `new` also when the branch adds or widens the invariant, moves the hit
out of its `except` paths, or moves it into or out from under a path of its
`debt` list, by a change of the list or of the file's path. With `--new-since`,
a FAIL whose failing hits have no `new` mark was on the base already: it is a
finding outside the task.

**A size check.** `I-<n> size check, not run` is an invariant with a
`Check: lines` or a `Check: files` line, from an earlier version of this
skill. It is no gate and gives no finding, whatever number its statement
holds: *Decomposition* in `SKILL.md` counts the jobs of a file. When the
change edits the architecture file for another reason, ask the person once in
that change whether this invariant and its `debt` list go out of it. Its removal
needs no new ADR, and leaves a paragraph below the invariants that says that
its number is not used again. When an accepted ADR sets the limit, rewrite that
ADR, as *A changed ADR* in `adrs.md` says. In a change that does not edit the
file, say nothing of it.

Four cases mark hits `new` that are not the branch's. Read the diff for them:

- Hits with the same status, path and text are counted, not matched
  one to one: `new` marks the last of them in the file, as many as the file
  has more than at the base. These can be the base's lines.
- A file that the branch moves is compared with its old path only when git
  sees the rename: the move is committed or staged, and the file stays at
  least half the same. A move that git does not see makes each hit of the
  file `new`.
- With no architecture file at the base, each hit is `new`, as for a branch
  that adds the first one.
- At a fault in the base's file, or when a check cannot run at the base, each
  hit of an invariant that the script leaves out there is `new`. At a code
  fence that it cannot read, those are the invariant that holds the fence and
  each one after it.

In the last two cases, lines on stderr after `at <base>:` say so.

- **Exit 0:** no invariant fails. `I-<n> no code yet` is no failure: the
  tree has no code file at all, and the check waits for the first code
  file of the tree.
- **Exit 1:** one fails. A hit of the change is a defect: fix the code, or
  end it by the gate. On a branch, run the script with `--new-since <base>`:
  the paragraphs above tell which hits are the branch's. An ADR never excuses
  a FAIL: an ADR that amends an invariant changes its `Check:` line in the
  same commit.
- **Exit 2:** a check did not run: each invariant with no line on stdout. The
  lines on stderr give what to correct: the call, a line of the architecture
  file (its syntax is in `first-file.md`), or the install. The lines of the
  invariants that ran count as for exit 0 and 1: a hit of the change under a
  FAIL is a defect. A fault in the base's file, or a check that cannot run at
  the base, gives no exit 2: see the cases above.
- `No architecture file …`, exit 0: see `first-file.md`.

It needs bash, git and awk, and reads `<skills>/debt/scripts/data.ere` to
tell code from data.
