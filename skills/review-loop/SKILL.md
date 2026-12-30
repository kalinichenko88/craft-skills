---
name: review-loop
description: Use when a change is reviewed, before or after its pull request opens — running /code-review or /security-review in Claude Code or /review in Codex, sending a review subagent, choosing a review level, deciding whether another round is needed, or handling the findings a review or a person's review comments return.
---

# Review loop

A review runs in rounds. Its steps, in order: *Someone else's pull request* for
someone else's work, *The level*, *Worth first*, *Over-engineering first*, *The
walk*, *The rounds* with *The readers*, then the summary and the pull request.
Beside the rounds, four other reviews read the branch, each once: the review of
the architecture with round 1, in a project with an architecture file or ADRs,
and at the end of the rounds the review of the tests, the read by Codex in
Claude Code, and the security review. *The readers* says when each of them
runs. The agent fixes and decides by itself, except for a change to business
logic and a choice for a finding outside the task. When the task is an issue
taken into work, the person asked for a pull request, or the branch has an open
one, the push and the pull request follow in the same turn, on the conditions
in *The pull request* of `summary.md`. In each command and prompt, `<dir>` is
this skill's base directory.

| Moment | What must happen | Read first |
| --- | --- | --- |
| The change is documents only, or it changes the text of a skill or a prompt | One review subagent reads that text, in place of the code review or beside it | `documents.md` |
| Before round 1, when *The walk* says that the change is walked | Its six steps in the app | `walk.md` |
| Round 1 starts, and *A review of the architecture* says that its step runs | Its subagent and its prompt, beside round 1 | *The readers* |
| The last pass starts, the only round of the loop confirms no defect, or step 4 of *The rounds* stops the rounds | The review of the tests, the security review and, in Claude Code, Codex, each as *The readers* says | `codex.md` |
| The review ends, or the person answers the merge question | The check, the summary, and on its conditions the pull request and the merge question | `summary.md` |

A file in the last column sits next to this one, in `<dir>`. Read all of it
before the first step of that moment: its row is a summary, not its rules.

## The level

Pick the level of the code review by the weight of the change, and give the
reason in one sentence: "Why high: it changes the token refresh, which every
request goes through."

| Level | The change |
| --- | --- |
| `low` | Wording in code, or a fix in one file that adds no logic, when no test file changes. |
| `medium` | A change to tests only, or a fix in one file that adds no logic, with its tests; UI over static data with no new state rules; a move that a script or a test proves unchanged. |
| `high` | New state rules or reducer logic, a new page, route or endpoint, and any change the other rows do not name. |
| `xhigh` | Security, data loss, concurrency, or architecture across modules or apps. |

`medium` is not a default: each level needs its own reason.

A change to documents only has no level: `documents.md` says how it is
reviewed. The text of a skill or a prompt, as a `SKILL.md` or `rules.md`,
counts as a document, though it is the product. When that text comes with
code, the level is the level of the code alone.

## Someone else's pull request

A review of someone else's pull request starts with
`bash <dir>/../github/scripts/pr-people.sh <PR>`, whatever the pull request
changes: it adds the person as a reviewer, when the person is not one yet.
Its failure stops no review: give the person its error.

A review of someone else's branch or pull request that changes code or
behaviour, and that *Worth first* does not skip, has two depths:

- `code`: this file with no *Worth first*;
- `whole`: *Worth first* at the full depth, and *A review of the
  architecture* at any level.

A request that names a depth takes it: "do not weigh it" names `code`, and
the worth or the architect names `whole`. Else, before *Worth first*, ask
once and wait for the answer, also for a request with several pull
requests. Recommend `whole` for each one that adds a capability for the
product's users, or changes what the product does for them, unless the
request says that the person decided to take it, and `code` for the rest,
with the reason in one sentence. The answer takes the recommendation as it
is, or names one depth for all or one for each. With no person and no depth
in the request, the depth is `code`, and the summary names each of *Worth
first* and the review of the architecture that did not run.

## Worth first

Before the over-engineering review and round 1, load `craft:product`:

- on someone else's branch or pull request that changes code or behaviour,
  at a `whole` review (*Someone else's pull request*), at the full depth.
  Their spec and description are the decisions to check;
- on the person's own branch that adds a capability for the product's users,
  or changes what the product does for them, when no report exists for it.
  *The trace* of `craft:product` says where a report is found.

Skip it for documents only, for a dependency bump, and for a move that a
script or a test proves unchanged. The text of a skill or a prompt that the
product ships or sends to a model, as a `SKILL.md`, is no document here: it
changes behaviour. On the person's own branch, skip it also for a bug fix that
changes no business logic.

A capability that is not worth it gets no review. A verdict other than
`do it` goes to the person before round 1, with its options, and the review
waits for the answer. With no person, the review goes on, and the question
stays open in the summary, and on the person's own branch in the pull
request's description. The report
goes where *The trace* of `craft:product` says, so that a later review
finds it.

## Over-engineering first

When the ponytail plugin's `ponytail-review` skill is in your skill list,
commit the work and run it once on the whole branch, before the first round.
It lists what to delete, replace with the standard library or shorten, and
changes nothing. Its findings go through *The findings*, and its cuts are one
commit, so the first round reads the shorter code. Its list does not end the
turn: go on to the first round. Skip it for documents only, and for a move
that a script or a test proves unchanged. When the skill is not
installed, skip it and say so in the summary.

## The walk

After the cuts of *Over-engineering first*, and before round 1, walk a
change that alters what a user sees or does on a screen: a component, a
page, a style, or logic whose result renders, as a store, a reducer or an
endpoint that a screen reads. Walk it once in a review, at any level. Skip
it for a backend that no screen reads, for documents only, for tests only,
and for a move that a script or a test proves unchanged.
`walk.md` gives the steps of the walk.

## The readers

Each row is an `Agent` call of its own with the prompt below, not a job in the
prompt of a round. Only Codex is a script.

| Reader | Lens | When it reads | `model` | `effort` |
| --- | --- | --- | --- | --- |
| The code review | `code-lens.md` | each round and the last pass, except the ranges that `documents.md` gives to the review of the text alone | `opus` | the level |
| The review of the text | `docs-lens.md` | the ranges that `documents.md` gives it | | |
| The review of the architecture | `architecture-lens.md` | beside round 1, when *A review of the architecture* says so | `opus` | the level, or `high` when the level is lower or there is none |
| The review of the tests | `tests-lens.md` | at the end of the rounds, for a change of level `high` or `xhigh`, or to tests only | `sonnet` | |
| Codex, in Claude Code | in `codex.md` | at the end of the rounds, at each level | | |
| The security review | `security-lens.md` | at the end of the rounds, at each level | `opus` | `high` |

```
Read <dir>/<the lens of the row> and do what it says.
Range: <base>..<head>
Tree: <the working tree of the branch>
```

The code review gets one more line, `Level: <level>`. `<base>` is the base of
step 1 of *The rounds*, and `<head>` is the SHA of `HEAD` now. The range of a
round on a fix commit is in step 2. Give `model` and `effort` where the
`Agent` tool of the host takes them, and leave out one whose cell is empty.
Readers that start at one moment run side by side, in the background. Change
no file until each of them has reported.

**At the end of the rounds**, the readers of the last three rows start
together, each when its row says so, and read the whole branch, each once in a
review:

- with the last pass, when the loop had more than one round;
- when the loop had one round, after that round confirms no defect and its
  nits are committed;
- when step 4 stops the rounds, after the nits of round 3 are committed, and
  without the review of the tests.

A later count of rounds starts none of them again. A change to documents only
gets no review of the tests and no security review, unless the person asks for
one, and `documents.md` says when Codex reads it.

**The check of a report.** Write the report of the code review and of the
security review, word for word, to a file in the session's scratchpad
directory, or, with none, in a new folder from `mktemp -d`, with the Write
tool, and run `bash <dir>/scripts/report-check.sh <file>`. When it prints
`failed read:`, or the report of a round, of the last pass or of the security
review says that it read no file of its range, the read failed: correct a
wrong range or tree, and send its reader once more. When the second read fails
too, stop the review there: the summary names that range, and the pull request
and the merge question say that the review is not complete.

**In Codex**, `/review` is each reader. It has no levels, and `report-check.sh`
does not run on its report. The code review is *Review against a base branch*
for the whole branch, and *Review a commit* for a fix commit. The text, the
architecture and the tests take the three lines of the prompt as custom
instructions. The security review takes these: "Find security defects on this
branch against <base>: injection, authentication, authorization, secrets and
data exposure."

## The rounds

1. **Commit the work, and the docs it makes false** (*Docs move with the
   change* in the global prompt), so that round 1 reads them. In Claude Code,
   an `Explore` subagent with `model: "haiku"` finds those docs: give it the
   change and its files; it returns each false passage as `file:line`. When the change edits the README or the CONTRIBUTING of the
   repository's front, now or before, check those edits through
   `craft:readme` before that commit. The first round
   reads the whole branch, from `<base>` to the SHA of `HEAD`,
   where `<base>` is `git merge-base origin/<default branch> HEAD`,
   or `git merge-base <default branch> HEAD` where there is no `origin`. A
   round is one subagent of the code review with no other job; `documents.md`
   says when the review of the text reads in its place or beside it.
2. **The fixes of a round are one commit.** The next round reads only that
   commit, with the range `<sha>^..<sha>`. Inside the loop, never send the
   whole branch again.
3. **Stop at the first round that confirms no defect**, whatever that round
   declines, for the first time or again. A defect is a confirmed finding of
   one of three kinds:
   - a wrong result, a crash or a broken contract, on an input or a state
     that the project's real use reaches;
   - data loss or a security hole, on any input;
   - a finding that *A review of the architecture* calls a defect.

   The first two hold in the code that a fix of this loop wrote too: most of
   the defects that later rounds find are there.
   In the text of a skill or a prompt, a defect is a rule that, followed as
   written, gives a wrong result in a case that real use reaches. When the
   only proof that a review subagent, `/code-review`, `/review` or Codex
   gives for a finding is its guess of what a model does in a case that the
   text does not name, the finding is a defect only when a run or a
   real session outside the review has already shown a wrong result there,
   or when the case is data loss or a security hole. Else decline it, as no
   defect and no nit, on the **Declined** line with "no failing run" as its
   reason, and make no run for it. Every other
   confirmed finding is a nit: a missing or redundant test, a comment, a
   name, wording, line wrapping. A nit starts no round. The nits of a round
   with a defect join its fix commit. The nits of a round with no defect are
   one commit, and no round reads it.
4. **The third round still confirms a defect:** stop the rounds, and skip
   what is left of step 5. Do not fix that defect: its fix needs a fourth
   round, and only the person can start one. The nits of round 3 are one
   commit, and no round reads it. Codex and the security review then start, as
   *The readers* says. When the security review starts here, fix only the
   holes that it confirms, also when round 3 or Codex found them: their fix
   gets rounds. Each other defect stays open, and the nits of Codex are one
   commit that no round reads. Then go to the summary. Its **Rounds:** item
   names the findings of round 3 and of that Codex read, each open defect as
   confirmed and not fixed. The merge
   question in *The pull request* of `summary.md` then has one more answer.
   When the person asks for more rounds, up to three more run, and this step
   stops them at the third.
5. **The last pass reads the whole branch once**, as in step 1, at the same
   level, when the loop had more than one round. The readers of the end of the
   rounds start with it. A round on one commit cannot
   see how a fix fits the rest of the branch; this pass can. It waits for the
   answers to open questions, unless nobody can answer. There is never a
   second whole-branch pass: the rounds that reread the whole branch are the
   ones that did not stop.
6. **The end.** When each reader has reported and the rounds on their fixes
   have ended, read `summary.md` and go on to *The summary*, then to the
   conditions of *The pull request*.

### A review of the architecture

This step needs an architecture file or an ADR folder on the branch, where
`craft:architecture` finds them: `docs/ARCHITECTURE.md` or
`ARCHITECTURE.md` at the root, and `docs/adr/`, `doc/adr/` or
`docs/decisions/`. Then the review of the architecture reads the range of
round 1 once, beside round 1: at `high` or `xhigh`, at a `whole` review
(*Someone else's pull request*), and for any change whose range touches the
architecture file or an ADR, also a change to documents only. Skip it for a
move that a script or a test proves unchanged, unless the range touches the
architecture file or an ADR.

Its findings go through *The findings* as findings of round 1: round 1 confirms
no defect when neither review does, and their fixes are one commit. A fix of
its finding that changes code is the fix of a defect, except for a Convention
finding: there, the first two kinds of step 3 decide. On a change to documents
only, the round that reads such a fix is the code review at the level of that
code.

With no architecture file and no ADR folder, the step does not run.

### Fixes from other places

Two sets of fixes start a new count of rounds, before or after the pull
request opens: those of the last pass and of the readers of the end of the
rounds, together, and those of each set of a person's review comments. At a
step 4 stop, step 4 says what is fixed. For each set:

- The fixes are one commit. When they fix a defect, as step 3 says, that
  commit goes through steps 2 to 4. A commit of nits only gets no round.
- Its rounds run at the level that the loop's round 1 used. In a new session,
  take that level from the pull request's `## Review`. A commit
  with a fix to security code runs at `xhigh`, whatever found it.

The fix for an answer to a question joins the next fix commit. When no rounds
are running, it starts a new count, as above. A person's review comments go
through *The findings* below, and the reply names the fix commit.

A change to documents only has no such rounds, unless the person asks for
more: see `documents.md`.

## The findings

1. **Verify each finding before acting on it.** Reproduce it against the real
   code or in a browser. Reviewers report findings that are wrong, stale, or
   right for the wrong reason, and a confident wrong fix is worse than the
   defect. A finding that does not survive is declined, with the reason.

   A finding that the change lost a check gets no count when that check kept
   the input out of the sample, as a CI step that stopped a wrong import: the
   count is zero for each such check that worked. Any other finding that fails only on a particular input or state
   needs a count too: how many of a sample of the real source carry that
   shape, as *The input comes from the source, not from your head* in
   `craft:bug-fix` says. A count of zero declines the finding in the same round. Give the
   count as its reason on the summary's **Declined** line, so that
   `## Review` carries it to later reviews and sessions. A zero
   count does not decline a finding of data loss or a security hole: an
   attacker can make the input, and the test of its fix uses the input of
   the finding. With no real source to sample, the count declines nothing,
   and the test of the fix uses the input of the finding.
2. **Fix every obvious one now, without asking:** real bugs, dead code,
   accessibility and contrast failures, code that contradicts its own
   documentation, wrong numbers in documents.
3. **Decide every other one yourself:** a trade-off, a name, a structure, the
   look of a screen. Take the choice that fits the code around it, and write
   down the options declined and the reason for the summary.
4. **Ask only about a change to business logic:** what the product does for
   its users — a rule, a calculation, a state, a permission, the data it keeps
   or deletes. Give the options and a recommendation, and keep the rest of the
   round going while the person answers. When nobody can answer, as in a run
   with no person, the question stays open in the summary. A finding that
   shows that the capability gives its users nothing, as a policy that blocks
   every result the feature finds, is such a question, not a defect to fix:
   do not rebuild the feature. Run `craft:product` at the light depth,
   with the finding as its new proof, and ask with its options.
5. **Fix at the root.** When the same defect is in sibling call sites or in a
   shared token, fix it there, and count the places.
6. **A finding outside the task goes by `craft:github`**, not by steps
   2 to 4: an issue, unless the Boy Scout Rule or the person's choice
   takes it in, or that skill gives it no issue.
