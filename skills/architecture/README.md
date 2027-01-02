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
  a plan; a new job in an existing file.
- You write or check `docs/ARCHITECTURE.md`, its invariants, or an ADR.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md)
and the files beside it.

- **The problem before the code.** A feature starts with one sentence on the
  problem and the code that already does similar work.
  [`craft:product`](../product/README.md) says beside them whether the problem
  needs solving. You decide.
- **One way to do one kind of work.** New code extends the code that already
  does this work. A decision comes with at most three options, each with its
  cost. The cost of your own queue, scheduler or log of changes counts what
  your open tasks will add to it.
- **You choose the technologies, if you want to.** The agent asks once. With a
  no, it chooses them, asks nothing more about them, and names each choice in
  one line of the summary before the merge (PDR 0006).
- **Your invariants, checked.** `docs/ARCHITECTURE.md`, or `ARCHITECTURE.md`
  at the root, holds numbered invariants, and `scripts/invariants.sh` prints
  PASS or FAIL for each one with a pattern to check. A known breach goes into
  a debt list.
- **Splits by job, not by number.** A new job goes into a file of its own, and
  more of the same job goes in as it is, at any length. The plugin has no size
  limit for a file or a folder: an agent that cuts a file back to a number
  splits nothing by role (#520, #643). A `Check: lines` or `Check: files` line
  of an earlier version is not run and fails nothing.
- **Decisions on record.** A decision that is costly to undo gets an ADR. In
  Claude Code, a second reader that does not see the conversation checks it
  first. An ADR says what holds now: it is corrected in its own file, with a
  dated line that keeps the old words.
- **A first file, when you want one.** In a project with none, the agent
  offers once a session to write it from the code as it is, and writes nothing
  without your yes.
- **No code of yours runs.** No step runs a package manager, a script of the
  project or a build in your project's tree.

## What it does not do

- **No step of the first file sends to `craft:product` when a move writes
  PDRs.** When the person asks to move a decisions file into ADRs, and into
  PDRs with a new `docs/PRODUCT.md`, the session loaded `craft:product`
  before the first PDR in 10 of 10 runs of `tests/product_move_eval.sh`,
  by its description alone, so the first file has no pointer to it
  (ADR 0009, #379).
- **No step asks what a repeated write or an interrupted one does.** With the
  text before #617, 10 of 10 decisions on a sender of messages, in a real
  project with craft alone, already said what happens when a message goes
  twice and when the process stops between the write and the send
  (ADR 0009, #617).
