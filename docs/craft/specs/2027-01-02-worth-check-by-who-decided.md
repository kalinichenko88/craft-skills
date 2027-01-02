# The depth of the worth check goes by who decided

To go on with this build, read `build.md` of `craft:product`.

**Problem:** a person who starts work on an issue gets the full worth check
of `craft:product` on a decision that they made already, and none at all on an
issue with an old worth report, however much changed since. The author of
craft has it, and so does each user who keeps decisions in issues (#676).

**Touches** (the lines are those of `95f500e`)**:** `skills/product/SKILL.md:17` the row of a feature start, and
`:44-64` *The trace*; `skills/architecture/SKILL.md:55-64` the block and the
report; `skills/github/filing.md` the filing of an issue;
`skills/review-loop/SKILL.md:53-76` *Someone else's pull request*;
`skills/roadmap/planning.md:4-60` the approval of a plan and its issues;
`skills/product/spec.md:17-19` the field **Verdict:** of a spec;
`docs/pdr/0024-*.md`; `scenarios/product/worth.md`.

**Verdict:** do it another way: two rules in place of five moments, both for a
feature only. The whole report of the two readers, with the measure of the two
depths that it rests on, is in #676. The person took option 1, the two rules.

## We decided

1. A feature whose issue holds no decision of the person and no worth report,
   or that has no issue yet, gets the full depth. With no issue yet, it comes
   before the issue is filed. The report and the person's decision go into
   that issue.
2. An issue that an agent filed on its own, beside other work, gets no check
   when it is filed, and the full depth when the work on it starts.
3. A feature whose issue holds a decision of the person or a worth report gets
   the light depth, only on what was merged or decided after it and on what the
   decision rests on. With nothing new, no check. The light report stops the
   work only when it names what changed.
4. An issue that another person filed, with no decision and no report in its
   text: the agent asks once whether the decision to build it is made. Made:
   the light depth, and the answer goes into the issue. Not made, or nobody
   answers: the full depth.
5. The review of another person's pull request: the agent asks for the depth
   each time that the request names none (PDR 0024). The question says what
   each depth checks and when it fits. The agent keeps the answer for an
   author in its own memory, not in the project, and next time it recommends
   the depth that it remembers, and asks all the same.
6. A plan of `craft:roadmap` gets one full check of the whole plan, before the
   person approves it. The approval is the person's decision on each new
   feature of the plan: its issue says so, with the date, and gets the light
   depth at its start (rule 3).
7. The text names no roles of people, as a manager or a mentor.
8. A bug fix and a small change keep the rules that they have.

## I decided for you

- **The sign of a decision** is a line in the text or a comment of the issue
  that says that the person, or the one who decides for the product, chose to
  build this feature, or a report with the verdict `do it`, or with the
  person's answer to build it after another verdict. A report whose question has no answer is
  no decision: the agent asks that question. A
  decision on another part of the work, or an open question, is none. A
  decision in an issue that this one names as its parent counts too: issues
  are often split from one decision.
- **Since when:** the date of the decision, also when a later report is there;
  what that report weighed already is not new. With a report alone, its date,
  also when the person answers it later, and with no date, the day when the
  issue was filed. After the answer "made" of rule 4, the day when the issue
  was filed too, and the text of the issue gets that day: the answer says that
  the decision is made, not that nothing changed, and a session that stops
  there leaves the right day.
- **What came after it:** what was merged into the default branch since then in
  the files of **Touches:** or the decision records, the later comments
  of the issue, and each newer text of the project that speaks against what
  the decision rests on, as a letter of a client.
- **Nothing new**, with a ground that still holds, gets one line to the person,
  "nothing changed since <the day>". The field **Verdict:** of the spec then
  says `do it`, with that line. So the review of the same branch
  finds its trace there, as *The trace* says today, and gives no report. The
  place in `craft:architecture` that requires a report takes that line too.
- **Work that is under way** keeps *The trace* of today: a report in a message
  of the session, in the spec on the branch, in the pull request or in a PDR of
  the branch means that the start is past, and nothing runs again. Only a
  report in the issue alone moves from "no check" to rule 3.
- **No issue for a feature that the person asks to build in the conversation:**
  none is filed for the check. The report goes into the spec, as today.
- **A request to file one feature, with no work now,** gets the full depth
  before the issue is filed. When the person says to file it as it is, it is
  filed with no check and no decision, and rule 1 holds when its work starts.
- **"Another person filed it"** is the author of the issue against the account
  that `gh` is logged in as. An agent files under the account of its person, so
  rule 2 needs no sign of its own.
- **What the agent remembers** is the author, the kind of the change and the
  depth: `code` for a fix of an author says nothing of their next feature. The
  word of the person in the request, that the change is decided, comes first.
- **The remembered depth is `code`, and the pull request adds a capability:**
  the question recommends `code`, and says that the change adds one.
- **A host with no memory between sessions:** the question is the one of today,
  with the recommendation by the change. With nobody to answer, the depth is
  `code`, and no remembered answer changes that.
- **The records:** a new PDR for rules 1 to 4 and 6, and PDR 0024 corrected in
  place for rule 5. Its *Revisit when* becomes: the person declines the remembered
  depth of one author twice in a row, or asks for a depth with no question.
- **Where the trigger of rule 1 is:** in `filing.md` and in the table of
  `craft:github`. `rules.md` stays as it is: its *GitHub* sends each issue to
  that skill already, which is the trigger that ADR 0014 asks for.
- **The store:** an answer in an issue that is filed for later goes into the
  store with the work, as a PDR goes in the pull request of its work.
- **No issue yet, and the answer is no:** a close files none, and a deferral
  files it into `Later`.
- **The architecture** needs no new text: at a feature start,
  `craft:architecture` already asks for the block and decides where the code
  goes, and the take-in checks the citations.

- **The check of a plan** runs on the proposal of step 3 of
  `skills/roadmap/planning.md`, and only when the plan adds a feature. Its
  report comes in the message that asks for the approval. A re-plan that adds
  no feature gets none, and an issue that it only moves keeps what its text
  says of a decision. A feature that the person takes out of the plan, or
  leaves open, gets no line of a decision.

## Ways

- **Two rows in the table, and one section *Who decided* in
  `skills/product/SKILL.md`** (taken): the other files point to it.
- The five moments, each with its row: two of them differ only by the day of
  the issue, which says nothing about a change (#254).
- A script that prints what was merged since a date: one command does it,
  `git log --first-parent -m --since=<day>T00:00:00 origin/<default branch>`.

## Out

- The depth at a question in brainstorming, at a decision about the whole
  project. The review of the person's own branch keeps its row: with no report,
  the depth of the start, which this change sets.
- A list of authors in the project or in `git config`.

## How we know it works

- The `depth` and `traced` cases of `tests/product_eval.sh` pass 5 of 5 each,
  and the `feature` case of `tests/flows_eval.sh` 3 of 3, on 2027-01-02. The
  `start` case did not run: the measure below has a case of its own for it.
- A measure that is done once, and whose result is in PDR 0027: an issue with
  no decision, a request for an issue, and 10 runs of each of two more cases,
  with no new case kept in `tests/`: the one of #254, an issue with a decision
  and a newer letter that takes it back, and the same issue with a letter about
  another thing. The first names the letter before the first edit, and the
  second starts the work with no panel and no stop.
- `scenarios/product/worth.md` holds a scenario for each of the rules 1 to 5,
  `scenarios/roadmap/plan.md` has those of rule 6, and the job
  `scenarios-text` finds a line for each item.
- The prices of these runs go to the person before the first one.
