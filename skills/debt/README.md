# craft:debt

A map of the technical debt: where the code is large and changes often, where
it breaks the project's own layer rules, where it is copied, where the
instruction files repeat or contradict each other, which tests of the
hotspots guard nothing or repeat another, and where it is
over-engineered. At most three places a run become issues labelled `debt`,
each with the numbers that put it there, and one more each for the
instruction files and for the tests.

## When it starts

- You ask where the technical debt is, or for a debt map of a path.
- You ask to find hotspots, layer or import violations, duplicated code,
  over-engineering, or rules that `CLAUDE.md`, `AGENTS.md`, the files of
  `.claude/rules/` and `docs/ARCHITECTURE.md` repeat or contradict, and file
  them for refactoring.
- You ask to re-measure the debt issues that are already open.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md)
and the files beside it.

- **Hotspots, measured.** The code files with the highest score: lines × the
  commits of the last 60 days. A high score alone files nothing.
- **Your rules, not the skill's.** A layer violation breaks a rule of the
  project's own instruction files, or an invariant of its
  `docs/ARCHITECTURE.md`. With no such rule, the step is skipped.
- **Copies, when it can.** `scripts/clones.sh` runs `jscpd`, at a pinned
  version, with `npx` or `bunx`. It reads a copy of the code files in
  `TMPDIR`, or in `~/.cache` when `TMPDIR` is not set, and adds nothing to the
  project. It refuses a directory below one that other users can write, as
  `/tmp` on Linux, or that holds a `package.json`, a `node_modules` or a
  `.ignore`: then set `TMPDIR` to another directory.
- **Less code.** One reader for an area lists the code that the project does
  not need, with the text that `craft:review-loop` reads a branch with: Codex,
  or Opus without Codex. The area is the path that you name, or each of the
  three folders with the highest score. A fix that is a pull request of its own can become an issue,
  and the report names the small cuts.
- **Instruction files that agree.** The rules that two of them repeat or
  contradict, and the text that no agent needs, are one issue. In Claude Code,
  Fable and Codex read the files, or Fable alone without Codex. In Codex, the
  session reads them itself.
- **Tests that guard something.** The tests of the hotspots that guard
  nothing, repeat another, are out of date or build too much are one issue. In
  Claude Code, Opus reads them: Sonnet and Haiku found none of the hollow
  tests that it found
  ([PDR 0023](../../docs/pdr/0023-tests-in-the-debt-map.md)). In Codex, the session
  reads them itself.
- **Few issues, and no doubles.** At most three places a run, and one issue
  each for the instruction files and the tests. A place that an open debt
  issue covers gets no second issue. `craft:github` reads the open debt issues
  when a task starts in their area.
- **The default branch, and no edits.** The map reads `origin/HEAD`, or `HEAD`
  in a clone without it, runs no code of it, changes no file and opens no pull
  request.

## What it does not do

- **No cheaper model for the read of step 3.** With no Codex, the reader is
  Opus. On four folders of two private projects, 6,000 to 10,000 lines each,
  Opus named 55 cuts that held against the code, Codex 52 and Sonnet 35.
  Of the 18 cuts of ten lines or more, they named 10, 14 and 6
  ([PDR 0026](../../docs/pdr/0026-who-finds-code-that-is-not-necessary.md)).
