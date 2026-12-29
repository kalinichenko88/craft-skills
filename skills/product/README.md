# craft:product

A skeptical analyst. Before the work, it asks whether a task is worth doing,
and in which form: who gains and how many, the money, the direction of the
project, the law, the client, and what fails when a part fails. Another way,
a deferral or a close is a good answer, and you decide. The project keeps
its product decisions in `docs/PRODUCT.md` and one `docs/pdr/` file per
decision, as it keeps the code's decisions in `docs/ARCHITECTURE.md` and its
ADRs.

## When it starts

- A feature starts: a new capability, or a change of what the product does
  for its users.
- A bug fix changes business logic: a rule, a calculation, a state, a
  permission, the data.
- A branch is reviewed: someone else's that changes code or behaviour, at a
  `whole` review of [`craft:review-loop`](../review-loop/README.md), which
  asks you once when your request does not say it, and not at a `code`
  review; yours when it adds a capability or changes what the product does,
  and has no report of its worth yet. The choice of the two reviews is the
  person's, from #604 and the spec
  `docs/superpowers/specs/2026-12-16-review-depth-design.md` (ADR 0014, PDR
  0024).
- Brainstorming asks a question that chooses between ways.
- A decision concerns the whole project: the licence, open source or not,
  distribution, pricing, the money model, the hosting.

Your own bug fix that changes no business logic gets no check, nor does
someone else's change of documents only, a dependency bump, or a move that a
script or a test proves unchanged. The text of a skill or a prompt that the
product ships or sends to a model counts as a change of behaviour.

## What you get

- **A verdict before the work.** Do it, do it another way, defer until a
  condition, or close. Each claim has a number, a `path:line` or a source;
  a claim with no proof says so, and a general risk is left out. At most
  three options, the recommendation first, each with its cost.
- **Facts from outside the code.** At the full depth, Fable and Codex read
  the task in parallel (Codex not in ZCode, which runs none), each with a web search, and neither sees the
  conversation: prices, limits, terms of service, the text of a law, how
  others solve it, known failures. Where they disagree, you see both sides.
- **The plan in view.** It reads the roadmap of `craft:roadmap`. When the
  task serves no current milestone, the report names each one and its open
  tasks that wait, and any open task that already holds the same work.
- **Questions for the right people.** Each question names who answers it:
  the client, a lawyer, or you. On the law, it cites the rule and the cases,
  and never says that something is legal.
- **Decisions on record, and checked again.** Each decision you take goes
  into a PDR, with what it rests on and when to revisit it. When a task
  touches an accepted decision, its ground is checked again. A decision that
  got in the way twice comes back to you. A PDR says what holds now: a false
  fact is corrected in place, and a decision that you change is rewritten in
  its own file, with a dated line under `## Updates` that keeps the old
  words.
- **A design that others read before the code.** At a feature, after the
  report, and after your answer when it asks a question, the agent writes the
  design to `docs/craft/specs/`, and readers that did not see the conversation
  check it: Fable and Codex (Codex not in ZCode, which runs none), and in
  Codex, Claude Code through `claude -p`, by the person's decision (ADR 0017).
  When that fails, a Codex model that costs more than the session's reads it,
  and with no such model the agent reads it itself and says so. A question
  that only you can answer comes to you. Then you get the path of the design,
  with what you decided and what the agent decided for you, and the work goes
  on: nobody asks you to approve it. The design stays in the repository. The
  check comes in part from `obra/superpowers`
  ([`THIRD-PARTY-NOTICES.md`](../../THIRD-PARTY-NOTICES.md)).
- **You decide.** The work waits for your answer. With no one to answer, it
  goes on as asked, and the question stays open in the summary, and on your
  own branch in the spec or the pull request's description.
- **A store, when you want one.** In a project with none, it offers once a
  session to write `PRODUCT.md`, and writes nothing without your yes. A
  project with its own decision file keeps it: new entries go there.

## What it does not do

- **No sentence keeps a constraint that you bring from outside the code.**
  When the task says that the client's contract asks for something that the
  code breaks today, the report kept the requirement, and offered no option
  that breaks it unmarked, in 10 of 10 runs at the light depth and in 10 of
  10 at the full depth with Fable as its only reader, in
  `tests/product_constraint_eval.sh`. So the source rule of `reader.md` and
  the brief of the panel have no sentence for it (ADR 0009, #501).
