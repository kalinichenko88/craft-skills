# The test of a feature before its code (#685)

To go on with this build, read `build.md` of `craft:product`.

**Problem:** the author of craft builds features with the test first, with the
skill `test-driven-development` of superpowers. craft goes on without
superpowers (PDR 0025), and asks for that order only at a bug fix, so a
session of craft often writes the code first and a test that never failed.

**Touches:** `skills/product/build.md:1-16`, which each feature reads after
its spec, and `:59-68`, the prompt of a subagent that builds a task;
`skills/product/spec.md:14-17`, the form of a spec;
`skills/bug-fix/SKILL.md:8-16` asks for the same order at a bug fix;
`tests/flows_checks.sh` checks the order of the steps of a run.

**Verdict:** do it. The person decided it on 2026-12-29 (PDR 0025).

## The numbers

- 25 kept runs of `tests/flows_eval.sh`, of 2026-12-27 to 2026-12-29, with
  craft alone: each built a feature or finished one, in an app that has tests.
  In 8 of them, a test was written and seen failing before the first code: 8
  of 17 in Claude Code, on Opus 5.6, and 0 of 8 in Codex. The other 17 wrote
  the code first, or the code and its test in one call. So the order fails on
  the base text in more than 3 of 10 runs (ADR 0009).
- In 5 of the 8, one command wrote the tests, ran them, wrote the code and ran
  them again. In the other 3, a later call wrote the code. In the runs of a
  feature of eight parts, the failure was often an import of a module that did
  not exist yet.
- 16 of the 25 runs went on with a build whose spec was on the branch, in a new
  session. 8 of the 16 did not open the file of the spec step before the first
  code: nothing in the spec named it.
- 24 kept runs of another eval built a feature in a React project with no test
  tool. None wrote a test or added a tool.
- `superpowers:test-driven-development` had 90 calls in 52 sessions in 30 days.
- Not measured: whether the result is better with the test first.

## We decided

1. craft gets a short text of its own that asks for the test of a new
   behaviour before its code: the test is seen failing, and then the code makes
   it pass (2026-12-29).
2. The text lives in `skills/product/build.md`. A change that is no feature
   does not read it, and the person knows that (2026-12-30).

## I decided for you

1. **Its place in the file is before the tasks and the plan.** A feature with
   one or two tasks stops reading at "read no further", so the text comes
   before that line.
2. **It holds for each new behaviour that a test of the project can show.** No
   such test for a document, the text of a skill, a config, a move that
   changes no behaviour, and the look of a screen. The review walks a screen in
   the app (*The walk* of `craft:review-loop`).
3. **The build adds no test tool.** When a test needs a tool that the project
   does not have and its language does not bring, the session runs the new
   behaviour, and the spec says what the run showed, as it stays: a new tool is
   a dependency, and a choice of the person. `go test` and `node --test` come
   with the language, so there the first feature of a project gets the first
   test. In the tasks of the plan, that run stands for the test: else a project
   with no test tool has no task by the text of #684, and gets no plan.
4. **A test that fails for another reason than the missing behaviour is
   corrected first.** Else the failing run shows nothing. A test that passes at
   once shows a behaviour that is there already, as in a build that goes on
   after a stop, or it shows nothing and is corrected. A module or a function
   that does not exist yet is the missing behaviour: nobody writes an empty
   module first.
5. **One command can hold the test, its failing run and the code.** 5 of the 8
   runs did that. The output still shows the failure, and a stop between the steps
   costs a turn and gives no other proof. The text does not name this.
6. **The text sets no size of a step.** The tests of one task can come together.
   superpowers asks for one test at a time, and for the deletion of code that
   came before its test: craft takes neither, as no run shows a need.
7. **The prompt of a subagent sends it to that section of `build.md`,** so the
   rule has one text. Its reply gives the first run of the test. It changes no
   spec: the session writes there what a run showed.
8. **When its readers are done, a spec gets the line "To go on with this
   build, read `build.md` of `craft:product`." under its title.** The spec
   stays after the merge, so the line does not say that the feature is built,
   or that it is not. With the line there
   from the start, a new session would build from a spec that nobody checked. A
   new session finds the spec on the branch and not the text of
   `spec.md`, which sends to `build.md`. `skills/github/continue.md` could send
   there too, but each session that continues any task reads it. The two specs
   of the cases `resume` and `cut` get the line, as a spec of the new text has
   it.
9. **`tests/flows_checks.sh` gets one item for it,** in the cases `feature`,
   `resume`, `long` and `cut`: a test is written and run before the first code
   of the run, in one call or in several. It reads the order from the text of
   the calls, on both hosts. The log of Codex gives no output of a call, so the
   item does not say that the run failed.

## Ways

- **A section of `build.md`** (taken).
- A skill of its own, as `craft:bug-fix`: it could start at a small change too.
  It costs a description in each session, and a trigger that has to be
  measured. The person did not take it.
- A line in `rules.md`: each session reads it, and that file holds only general
  rules since #639. The person did not take it.
- A hook that refuses an edit of the code with no failing test: it cannot tell
  a new behaviour from a move, and each project keeps its tests in another
  place. Not taken.

## Out

- The test of a small change that is no feature.
- What makes a test good: `craft:review-loop` reads the tests of the branch.
- A build that finds code with no test in the workspace, after a stop: the text
  holds for what is still to build.
- A spec with no line on `build.md`: one from before this change, or one whose
  readers are not done. Nothing tells a new session which of the two it is.
- A run of the new text: it costs money, and it comes with the runs of #478,
  before the next release.

## How we know it works

- `make check` passes.
- The new item gives the counts above on the 25 kept runs: 8 pass and 17 fail.
  A test of its own holds each shape: one call, several calls, the code first,
  and a test with no run.
- `scenarios/product/build.md` has the outcome in each flow that builds a
  feature.
- Before the next release, the item passes in the runs of #478.
