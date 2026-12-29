# craft:debt

A map of the technical debt: where the code is large and changes often, where
it breaks the project's own layer rules, where it is copied, where the
instruction files repeat or contradict each other, which tests of the
hotspots guard nothing or repeat another, and, with ponytail, where it is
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
- **Less code, when ponytail is installed.** It installs as the
  [review-loop README](../review-loop/README.md#the-ponytail-step) says.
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

- **No cheaper model for the ponytail audit.** In Claude Code, its subagent
  runs on the model of the session. On 2026-12-16, a public NestJS repository of 5,800
  lines got eight seeded cases, and each model audited it 5 times. Opus
  found 32 of 40, Haiku 29 and Sonnet 22. Sonnet missed the two
  dependencies and the dead export in each run, and Haiku gave a wrong cut
  in 2 runs. On a fixture of 300 lines, each model found 40 of 40.
