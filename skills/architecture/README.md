# craft:architecture

New code grows into the project's existing structure, not beside it: one HTTP
client, one way to format a price, files that a person can read. The project
keeps a short `docs/ARCHITECTURE.md` with numbered invariants that a script
checks, and an ADR for each decision that needs one.

## When it starts

- A new feature starts: a screen or page, an endpoint, a module, an
  integration.
- A decision comes up: where new code goes; a new module, layer, dependency,
  pattern or data store; a choice between options in brainstorming, a spec or
  a plan; a change to a file or a module past its size limit.
- You write or check `docs/ARCHITECTURE.md`, its invariants, or an ADR.

## What you get

- **The problem before the code.** At the start of a feature, two short
  answers: the problem in one sentence, and the code that already does
  similar work. Beside them, [`craft:product`](../product/README.md)
  says whether the problem needs solving, and gives the simplest way first.
  You decide.
- **One way to do one kind of work.** At a decision, the agent finds the code
  that already does this kind of work and extends it. A new structure needs a
  reason why the existing one cannot take the change. At most three options,
  each with its cost, and no abstraction for a future need.
- **You choose the technologies, if you want to.** When the work needs a new
  external dependency, framework, build tool or data store, the agent first
  asks once whether you want to choose them. Yes: each choice comes to you as
  a question with its options, before the code that uses it. No: the agent
  chooses and asks nothing more about them; the ADR and the pull request
  still record the choice.
- **Your invariants, checked.** `docs/ARCHITECTURE.md` (or `ARCHITECTURE.md`
  at the root) holds numbered invariants. Each has a `Check:` line, or is
  checked in review only. A check is a pattern that must find nothing, a size
  limit for a file, or a size limit for a folder. `scripts/invariants.sh`
  runs the checks and prints PASS or FAIL for each, `review only` for an
  invariant with no check, and `no code yet` for a check in a project that
  has no code file yet. A size limit is a signal, not a gate: its check
  prints `signal` with the files and folders past the limit, and fails
  nothing. A known breach is debt, listed in the check, so the check passes
  now and the list shrinks over time. With `--new-since <base>`, it marks
  the hits that a branch adds.
  It needs only bash, git, awk and the debt skill beside it.
- **Splits by job, not by number.** A change that adds a new job to a file
  at or past its limit names the split first. A change that continues the
  one job of the file goes in as it is, with no split and no word of the
  limit: an agent that cuts a file back to the number splits nothing by role
  (#520).
  A split that only moves code goes into the same pull request, as its own
  commit before the feature; one that needs decisions of its own becomes a
  debt issue.
- **Shared code only when it pays.** Duplicated code becomes shared code only
  when the copies do one job, need no flag for each caller, and tie no two
  unrelated modules together. Otherwise the copy stays.
- **Decisions on record.** A decision that changes the structure, is costly
  to undo, adds a dependency or sets a pattern gets an ADR in `docs/adr/`,
  with at least two options and its costs. A second reader that does not see
  the conversation checks it first. An option you reject for a lasting reason
  gets an ADR too, so no agent offers it again. An accepted ADR says what
  holds now: when a later fact or a changed decision makes a sentence of it
  false, the ADR is corrected in its own file, with a dated line under
  `## Updates` that keeps the old words. A changed decision rewrites the
  ADR, and its old choice goes into the options considered; no ADR
  supersedes another. When a false fact was a reason for the decision, an
  issue asks whether the decision is still right.
- **A first file, when you want one.** In a project with none, it offers once
  a session to write `docs/ARCHITECTURE.md` from the code as it is, and writes
  nothing without your yes. After a no, one line in `CLAUDE.md` stops the
  offer, or in `AGENTS.md` when the project has only an `AGENTS.md`: a new
  `CLAUDE.md` would stop Claude Code from reading `AGENTS.md`. What your
  `CLAUDE.md`, `AGENTS.md` and `.claude/rules/` already say
  about the architecture, as the list of modules or the direction of
  imports, moves into the new file, after your yes to each move, so that no rule lives in
  two places. Without the line that points to the file, a moved rule stays
  in both places, and you are told so.
- **No code of yours runs.** No step runs a package manager, a script of the
  project or a build in your project's tree. The text of `docs/ARCHITECTURE.md` never runs as a
  command: `invariants.sh` passes each pattern and path to `git grep` as an
  argument of its own.

## What it does not do

- **No step of the first file sends to `craft:product` when a move writes
  PDRs.** When the person asks to move a decisions file into ADRs, and into
  PDRs with a new `docs/PRODUCT.md`, the session loaded `craft:product`
  before the first PDR in 10 of 10 runs of `tests/product_move_eval.sh`,
  by its description alone, so the first file has no pointer to it
  (ADR 0009, #379).
