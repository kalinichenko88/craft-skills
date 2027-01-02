# craft:product

A skeptical analyst. Before the work, it asks whether a task is worth doing,
and in which form: who gains and how many, the money, the direction of the
project, the law, the client, and what fails when a part fails. Another way,
a deferral or a close is a good answer, and you decide. The project keeps
its product decisions in `docs/PRODUCT.md` and one `docs/pdr/` file per
decision, as it keeps the code's decisions in `docs/ARCHITECTURE.md` and its
ADRs.

## When it starts

- A feature starts, or you ask for an issue for one: a new capability, or a
  change of what the product does for its users. With no decision in its issue,
  the check is a full one. With a decision there, or a report that you answered
  or that says to do it, it is a light one, only on what changed since, and
  none when nothing did. An issue of another person that says nothing gets one
  question first. A plan of
  [`craft:roadmap`](../roadmap/README.md) that adds a feature gets one full
  check before you approve it. These are the person's choices, from #676 (ADR
  0014, PDR 0027, which has the runs).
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

Your own bug fix or small change, as another word on a screen, gets no check
when it changes no business logic, nor does someone else's change of
documents only, a dependency bump, or a move that a script or a test proves
unchanged. A small change of a rule, a price or a limit gets one: that border
is the person's choice, from #670 (ADR 0014). The text of a skill or a prompt
that the product ships or sends to a model counts as a change of behaviour.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md)
and the files beside it.

- **A verdict before the work.** Do it, do it another way, defer until a
  condition, or close, with at most three options. Each claim has a number, a
  `path:line` or a source, or says that it has no proof.
- **Facts from outside the code.** At the full depth, two readers that do not
  see the conversation look for prices, limits, laws and known failures: in
  Claude Code, Fable and Codex, and in ZCode, Fable alone. In Codex, the
  session does it alone, and the report says so.
- **The plan in view.** When the task serves no current milestone, the report
  names each one and what waits in it. It names any open task that already
  holds the same work.
- **Questions for the right people.** Each question names who answers it: the
  client, a lawyer, or you. The report never says that something is legal.
- **Decisions on record, and checked again.** Each decision you take goes into
  a PDR, with what it rests on. When a task touches it, its ground is checked
  again. A PDR says what holds now: a decision that you change is rewritten in
  its own file, with a dated line under `## Updates` that keeps the old words.
- **A spec that others read before the code.** At a feature, after the
  report, the agent writes the spec to `docs/craft/specs/`, and readers that
  did not see the conversation check it: in Claude Code, Fable and Codex, in
  ZCode, Fable alone, and in Codex, Claude Code (ADR 0017). Then you get its
  path, with what you decided and what the agent decided for you, and the work
  goes on: nobody asks you to approve it. The spec keeps the report too, so
  that a new session does not judge the feature again. The name "spec", and
  not "design", is the person's choice, from #682 (ADR 0014). The check comes
  in part from `obra/superpowers`
  ([`THIRD-PARTY-NOTICES.md`](../../THIRD-PARTY-NOTICES.md)).
- **A test before its code.** At a feature, the agent writes the test of each
  new behaviour first, sees it fail, and then writes the code. A small change
  that is no feature does not get this step. Where a test needs a tool that
  the project and its language do not have, the agent adds none, and the spec
  says what a run showed. The step and its place are the person's
  choices, from #685 (ADR 0014); the rest is under *I decided for you* of
  [its spec](../../docs/craft/specs/2026-12-30-test-before-code.md). Before it,
  no test failed before the first code in 17 of 25 runs of craft alone. No run
  has measured the new text. The step comes in part from `obra/superpowers`
  too.
- **Simpler code in each part.** At a feature, right after the commit of a
  part, a Sonnet subagent simplifies its code once by
  [`simplify.md`](simplify.md), and the agent checks the change and adds it to
  the same commit. The step is the person's choice, from #531 (ADR 0014). On
  ten units of two private projects, two judges called five results better and
  none worse, and the ten lost four lines in all: it makes small corrections,
  and finds no large cut (PDR 0026). The text comes in part from
  `LegendApp/legend-skills`.
- **A plan when there is more to build.** When the agent divides the feature
  into three tasks or more, or when you ask for a plan, subagents or another
  model, it writes a plan of them to `docs/craft/plans/`, and deletes it
  before the review. In 7 of 10 runs on a feature of eight parts, it wrote
  none (#780): to get a plan, ask for one. It builds the tasks itself or gives
  each one to a subagent, by the size of the work, and tells you in one line
  which and why. Your word for one way wins. A reader checks each important
  task, and each task of a subagent except a simple one, before the next task
  starts. These are house choices (ADR 0014), and no run has measured their
  worth. The person made the ones under *We decided* of
  [the spec of #684](../../docs/craft/specs/2026-12-30-build-from-a-plan.md),
  and took the ones under *I decided for you* with the merge of that work. The
  steps come in part from `obra/superpowers` too.
- **You decide.** The work waits for your answer. With no one to answer, it
  goes on as asked, and the question stays open in the summary, and on your
  own branch in the spec or the pull request's description.
- **A store, when you want one.** In a project with none, the agent offers
  once a session to write `PRODUCT.md`, and writes nothing without your yes. A
  project with its own decision file keeps it.

## What it does not do

- **No sentence keeps a constraint that you bring from outside the code.**
  When the task says that the client's contract asks for something that the
  code breaks today, the report kept the requirement, and offered no option
  that breaks it unmarked, in 10 of 10 runs at the light depth and in 10 of
  10 at the full depth with Fable as its only reader, in
  `tests/product_constraint_eval.sh`. So the source rule of `reader.md` and
  the brief of the panel have no sentence for it (ADR 0009, #501).
