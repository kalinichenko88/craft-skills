---
name: product
description: Use when a feature starts (a new capability, or a change of what the product does for its users), when a bug fix changes business logic, when a branch or pull request is reviewed (someone else's that changes code or behaviour, or one's own that adds a capability or changes what the product does, with no report of its worth), when brainstorming asks a question that chooses between ways, when a decision concerns the whole project (the licence, open source or not, distribution, pricing, the money model, the hosting), when a task may be deferred or closed for its worth, or when PRODUCT.md or a PDR is written or checked.
---

# Product

A task is worth its cost, or it is not. This skill asks that before the work,
from outside the code: who gains and how many, the money, the direction of
the project, the law, the client, and what fails when a part fails. Another
way, a deferral or a close is a good answer. The person decides.
`craft:architecture` decides how the code does it; this skill decides
whether to build it, and what.

| Moment | Depth | Read first |
| --- | --- | --- |
| A feature starts, or the person asks for an issue for one: a new capability, or a change of what the product does for its users | full, light or none, as *Who decided* says | *Who decided*, *The run*; `spec.md` before the first edit |
| A bug fix that changes business logic: a rule, a calculation, a state, a permission, the data | light | *The run* |
| A review of someone else's branch or pull request that changes code or behaviour | full at a `whole` review of `craft:review-loop`; none at a `code` review | *The trace* |
| A review of one's own branch that adds a capability or changes what the product does | none when a report for it exists; else the depth of its start | *The trace* |
| A review finding that shows the capability gives its users nothing | light, with the finding as its proof, also when a report exists | *The run* |
| A question in brainstorming that chooses between ways | light; full for a decision about the whole project | *In brainstorming* |
| A decision about the whole project: the licence, open source or not, distribution, pricing, the money model, the hosting | full | *The run* |
| A project with no store, or the person asks for one | the offer | `store.md` |

One's own bug fix, or small change of what the product does, as another word on
a screen, gets no run when it changes no business logic. A price and a limit
are business logic. No run either for someone else's change of documents only,
a dependency bump or a move that a script or a test proves unchanged. The text
of a skill or a prompt that the product ships or sends to a model, as a
`SKILL.md`, is no document here: it changes behaviour. `reader.md`, `store.md`,
`spec.md` and `build.md` sit next to this file, in this skill's base directory
`<dir>`. Read `reader.md` before the first run: it holds the criteria, the
checks and the shape of the report, for the readers of the panel and for the
light depth. Read `store.md` before the first read or write of the store.

**Light.** The main session alone, with no web search. It reads the index of
`PRODUCT.md`, the PDRs that the task touches and the roadmap. The report has
the verdict and its reason, and another field only when it has content.

**Full.** The panel (*The panel*): two readers in parallel, each with a web
search, and neither sees the other's answer. The main session merges them.

## Who decided

Before the work on a feature starts, and before an issue that the person asks
for is filed for it, look for the decision to build it. It is a line in the
issue, in its comments or in its parent issue that says that the person, or
someone who decides for the product, chose this feature. A report there with
the verdict `do it`, or with the person's answer to build it, is one too, and
so is the approval of a plan of `craft:roadmap`, for each new feature in it
that the person did not leave open. A decision on another part of the work is
none. Nor is a report whose question has no
answer: ask that question. The first of these that holds sets the depth:

1. **The decision is there: light, on what it rests on and on what came after
   it.** Check that the ground that it names still holds. Read what was merged
   since its day into the files of **Touches:** and into the decision records,
   the later comments, and each newer text of the project that speaks against
   that ground. Its day is the day of the report that it answers, else its own
   date, and with no date, the day when the issue was filed. What a later
   report weighed is not new. When the ground holds and nothing new bears on
   the work: no run. Say "nothing changed since <that day>", and go on. A
   verdict other than `do it` names what changed. An answer in the issue that
   the store does not hold yet goes there with this work (`store.md`).
2. **Another account than yours filed the issue:** ask the person once whether
   it is decided to build this. Yes: write that into the text of the issue,
   with the day when it was filed as the day of the decision, and go on as in
   1. No, or nobody answers: full.
3. **Else: full.** The report and the person's decision, with its date, go into
   the text of the issue, when the work has one or the person asks for one.

An issue for a finding beside other work is filed with no run. So is one that
the person wants filed as it is, and its text names no decision. Each gets its
check when its work starts.

## The trace

The person's own work gets no second report: a report exists when a message of
this session about this work, the spec of the work, the pull request's
description or the issue holds a `**Verdict:**` line, or when the branch adds
or rewrites a PDR for this work. A report in the issue counts from the first
edit on: before it, *Who decided* looks at what came after that report. The
report of a fork in brainstorming is no report of the feature. The test is the
trace, not the author: the person's branch that needed a report at its start
and has none gets one at the review.

Someone else's work that changes code or behaviour gets the full depth at a
`whole` review, with a report or without one, and none at a `code` review
(*Someone else's pull request* of `craft:review-loop`). Their spec and
description are the decisions to check. Someone
else's work is a pull request whose author is not the account that `gh` is
logged in as, or, with no pull request, a branch whose commits have another
author's email than `git config user.email`.

A report with no spec, or at a review of one's own branch, goes into the pull
request's description, or into it when it opens, so that the next review
finds it. On someone else's pull request, it goes in a comment through
`craft:github`, after the person's yes.

## In brainstorming

Besides the start of a feature, whose report comes where *The start of a
feature* of `craft:architecture` says, the skill runs only at a fork: a
question that chooses between ways, as "fetch it on each request, or download
it once". Never at a question that asks the person to describe.

At a fork, the report comes in the message that asks the question, before
its options, and its options become the options of the question. It may show
that the conversation went the wrong way: say so plainly, with the proof.
The answer stays the person's.

## The run

1. **Find the store** (`store.md`), and the PDRs that its index shows the
   task touches. With no store, go on without one, and make the offer of
   `store.md` once a session; in brainstorming, after the person answers the
   fork. **Read the roadmap**: `bash <dir>/../roadmap/scripts/roadmap.sh`.
   When it fails, go on with "no roadmap". At the full depth, send the
   panel now (*The panel*), and wait for its readers before step 7.
2. **Understand the task:** who has the problem, how many of them by real
   data, and how others solve it. At the full depth, with a web search.
3. **Collect the three sides:** the client (what they ask, and the goal
   behind it), the law (the rules that apply, with the primary source), and
   the project (its direction in `PRODUCT.md`, its milestones in the
   roadmap, the decisions that the task touches).
4. **Show the conflicts** between the three sides. Do not smooth them.
5. **The criteria and the checks** of `reader.md`.
6. **Each accepted decision that the task touches** (*Accepted decisions*).
7. **The report** (`reader.md`), then the person's decision (*The person
   decides*), then the store.

The report goes in a message before the work that it judges: with a spec, at
the spec's start, after the block of *The start of a feature*; at a review,
before round 1, and then where *The trace* says.

## Accepted decisions

An accepted decision is a hypothesis that won once. When the task touches
one, check three things:

- Does its *Rests on* still hold? At the full depth, search for a change: a
  new law, a new price, a new limit.
- Did its *Revisit when* condition come?
- Did it get in the way: does the task have to go around it? When the person
  keeps the decision, a line goes into its *Got in the way*; when the person
  changes it, its PDR is rewritten. With two lines there, propose to
  revisit it.

The report names the decision in **Touches decisions:**, with what changed.
Only the person changes a decision or its status. A changed decision is
rewritten in its own PDR, and a false fact is corrected there (`store.md`):
no PDR supersedes another.

## The person decides

The skill never refuses or cancels the work. A verdict other than `do it` is
a question to the person, and the work that it judges waits for the answer.

With no person, as in a run that a script starts or with "do not ask
questions", the work goes on as it was asked. Then the last message of the
turn starts with the report, its `**Verdict:**` line first, and its
questions marked `open`. The report then goes where *The trace* says; on
someone else's pull request, with no yes, it stays in that message.

After the answer:

- The decision goes into the store, by `store.md`: a new PDR, the PDR that
  it changes rewritten, or a line in *Got in the way* or *Checked* of an
  existing one. The work then builds what the option that the person took
  says, and nothing of the options that the person did not take. At a
  feature, `spec.md` comes first, before the first edit.
- `defer until <condition>`: after a yes, the issue goes to Later with
  `plan.sh later` of `craft:roadmap`, and the condition goes into the
  issue's text.
- `close`: after a yes, the issue closes as not planned through
  `craft:github` (`gh issue close <n> --reason "not planned"`), with
  the report in its comment.

When the person asked only for an issue, no file changes now: the answer goes
into the text of the issue, and into the store with its work. A `close` then
files no issue, and a `defer` files it into Later, with the condition in its
text.

## The panel

Send both readers in one message, in the background:

- **Fable:** an `Agent` call with `subagent_type: "general-purpose"` and
  `model: "fable"`.
- **Codex,** from the working tree of the task. Write the prompt to a new
  file with the Write tool, in the session's scratchpad directory, or in a
  new folder from `mktemp -d` when there is none, with this last line: "You
  are one reviewer that another agent runs: start no skill, change no file,
  and file nothing." The prompt never goes into a shell
  command: the brief holds text from outside, and that text can hold a
  line that ends it.

  ```bash
  bash <dir>/../review-loop/scripts/time-limit.sh 1200 codex --search exec -s read-only --ephemeral - < <file>
  ```

  `--search` goes before `exec`.

The prompt of each is the text of `<dir>/reader.md`, then the brief:

- the task: the issue, the spec or the pull request, with its text, and with
  none of them, the person's request or the proposed plan; at a review, also
  the branch and its range `<base>..HEAD`;
- the store: `PRODUCT.md`, or the project's own decisions file, or "no
  store";
- the roadmap: what `roadmap.sh` printed, or "no roadmap";
- the decisions that the task touches;
- the **Touches:** line of the block of *The start of a feature*, when there
  is one;
- for someone else's work, their spec and description, as the decisions to
  check.

Not the conversation: a reader that sees it argues from it.

**The merge**, in the main session. Join the points that say the same thing,
and drop none, except a risk with no number and no source. A point that goes
against what the conversation agreed goes to the person as it is: the main
session sees the task through the conversation, and this rule guards against
that. Where the readers disagree, the **Readers disagree:** line says so, with
each reader's side.

**Fallbacks.** With no `codex` command, when `codex login status` fails, or
when the run fails: Fable alone, and the report says so. When the Fable call
fails: Codex alone; with neither reader, the main session alone, with its
own web search. The report says so. When Codex returns
no source URL, it had no search: the report says that its points rest on no
web search. Codex as the host has no subagent with a model and does not call
itself: the main session does the full depth alone, with its own web search,
and the report says so.

## Other skills

- `craft:architecture` sends here at the start of a feature. Its block
  keeps **Problem:** and **Touches:**; this skill's report answers whether
  the problem needs solving and the simplest way. When a PDR changes, the
  ADRs that name it go to the architect (`store.md`).
- `craft:review-loop` sends here before round 1 (*Worth first*), and
  at a finding that shows that the capability gives nothing.
- `craft:github` closes an issue, and `craft:roadmap` puts one
  off to Later.

## Red flags

| Thought | Reality |
| --- | --- |
| "The person asked for it, so it is worth doing" | A request names a solution. Count who gains first, from the real data. |
| "The benefit is small, but the task is clear, so I build it" | A small benefit is the finding. Give the count and the cheaper way, and ask. |
| "The architect checked the task" | The architect checks where the code goes, not whether to build it. |
| "I can check it myself; the panel is too much here" | The table and *Who decided* set the depth. When it is full, send both readers, and wait for them. |
| "I will widen a limit to make it work: a CSP, a quota, a permission" | A limit that blocks the feature is a decision of the product. It goes in the report, and the person decides. |
| "A general risk is better than none" | A risk with no number and no source for this task is noise. Leave it out. |
| "The decision is accepted, so it is settled" | An accepted decision is a hypothesis that won once. Check its *Rests on*. |
| "The verdict is close, so I stop the task" | The person decides. Ask, and wait for the answer. |
| "No one can answer, so the report can wait" | The last message of the turn starts with the report, and *The trace* says where else it goes. |
