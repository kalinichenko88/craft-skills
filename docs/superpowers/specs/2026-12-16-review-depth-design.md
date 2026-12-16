# The depth of a review of another person's pull request — design

Date: 2026-12-16. Status: approved by the person on 2026-12-16. Closes #604; part of #370.

When the person asks for a review of another person's pull request, the
agent offers two depths, light and full, with a recommendation, and waits
for the answer. A request that already names the depth gets no question.

**Problem:** When the person asks for a review of another person's pull
request, `craft:review-loop` always sends the worth panel of
`craft:product`, two readers with a web search, also when the person only
wants the code checked: in #604 the person stopped a panel of about 157,000
tokens of Fable and a Codex run, whose verdict was `do it`. And the review
of the architecture runs only at `high` and `xhigh`, also when the person
wants the architect's read.
**Touches:** `skills/review-loop/SKILL.md:82-87` *Someone else's pull
request*, the step before the review; `skills/review-loop/SKILL.md:89-112`
*Worth first*, which loads `craft:product` at the full depth on another
person's work, always; `skills/review-loop/SKILL.md:210-222` *A review of
the architecture*, at `high`, `xhigh` and a change to the architecture file;
`skills/product/SKILL.md:19` the row of a review of someone else's work, and
`skills/product/SKILL.md:52-57` *The trace*; `scenarios/product/worth.md:15-16`
and `:308-323`; `scenarios/review-loop/review.md:1089-1098`;
`tests/product_eval.sh:20,78,211`, the case `foreign`, which expects the
full depth on a teammate's branch.

## The worth of the task

The report of `craft:product`, merged from its two readers, Fable and
Codex, on 2026-12-16. They did not see the conversation.

**Verdict:** do it, as #604; the readers disagree on the form.
**Why:**
- In the person's sessions, 9 requests to review another person's pull
  request, in 5 private projects. None asks for the worth of the change; one
  refuses it (#604). One asks only for a high-level read of the
  architecture, one only for the safety of an outside pull request; five
  ask for a code review or "check and merge", two ask whether to merge.
- In one private project, a line in the project's memory already skips the
  panel on the person's decided work: each project repeats it by itself,
  and #604 stays a defect for other users.
- The panel is the user's tokens (`docs/PRODUCT.md:53`).
**Readers disagree:** Codex: offer light or full with a recommendation, as
the person asks; a request that names the depth costs no question. Fable:
no question; light by default, and the first line of the review says what
did not run and the words that turn it on: a question is a stop for the
person, against the goal of M3 · Skills hold in real runs, "with no step
left for the person", and one request covered six pull requests.
**Rests on:** the person values one question on a request that names no
depth. Cheapest test: the eval cases below, and the next five real reviews
of another person's pull request.
**Touches decisions:** no PDR holds "someone else's work gets the full
depth always": only `docs/superpowers/specs/2026-11-02-product-skill-design.md:195`.
A new PDR records the choice. ADR 0014: a house choice of the person enters
the text with no run, and the README of each skill names its source. PDR
0003: the walk of a screen runs at both depths. PDR 0017: the plugin's own
lenses read at both depths.
**Sources:** [CodeRabbit review profiles](https://docs.coderabbit.ai/pr-reviews/review-style),
[Google, What to look for in a code review](https://google.github.io/eng-practices/review/reviewer/looking-for.html).

## Approaches

1. **Ask when the request names no depth** (chosen by the person). One
   question with a recommendation and its reason in one sentence. Cost: one
   stop on most requests.
2. Ask only when the pull request adds a capability for the product's
   users; else light with one line. Fewer stops, but the agent decides what
   a capability is, and can be wrong on a change to a screen.
3. Light always, with no question; words in the request turn on full
   (Fable). No stop; the person can forget that full exists.

The person chose 1: they asked that the agent offer the depth, and the
answer costs one reply.

## The design

The person approved the design with each call below that is marked as the
agent's: they were listed to the person with this spec, on 2026-12-16.

**The two depths.** The person calls them light and full. In the text of
the skills they get names that `craft:product` does not use for its own
depths, *Light* and *Full*, so that a reader does not take one for the
other; the builder picks them.

- **Light:** the review loop as it runs on the person's own branch with a
  worth report: the over-engineering review, the walk of a screen, the
  rounds, the review of the architecture at `high`, `xhigh` and a change to
  the architecture file, Codex, the review of the tests, the security
  review. *Worth first* does not run. Step 4 of *The findings* runs as
  today: a finding that shows that the capability gives its users nothing
  still runs `craft:product` at its light depth, with the finding as its
  proof.
- **Full:** `craft:product` at the full depth, as *Worth first* runs it
  today, then the loop of light, with the review of the architecture beside
  round 1 at any level, when the branch has an architecture file or an ADR
  folder. That holds also for a change to the text of a skill or a prompt
  only, which has no level: `documents.md` says so too.

**When the agent asks.** In a review of another person's branch or pull
request that changes code or behaviour, the same work on which *Worth
first* loads `craft:product` today, after `pr-people.sh` and before *Worth
first*. One request gets one question, also when it names several pull
requests: the answer holds for each of them. Another person's change to
documents only, a dependency bump and a move that a script or a test proves
unchanged get no question, as they get no worth report today.

**The recommendation.** Full when the pull request adds a capability for
the product's users, or changes what the product does for them, and the
request does not say that the person decided to take it. Else light. The
reason is one sentence, as the reason of a level is. When the pull requests
of one request get different recommendations, the one question names the
pull requests that it recommends for full, and the rest get light: one
panel for each pull request that needs it, not one for each pull request of
the request. The person's answer can take the recommendation as it is, or
name another depth for all of them or for each one. (The agent's call.)

**A request that names the depth** gets no question: a request that says not
to weigh the change names light, and a request that asks for the worth or
for the architect names full. A depth that the request names wins over the
rule with no person below. (The agent's call.)

**With no person,** as in a run that a script starts or with "do not ask
questions", and no depth in the request: light, and the summary says that
the worth and the review of the architecture below `high` did not run.
Today such a run gets the full depth. (The agent's call: the run costs
less, and the summary keeps the gap visible.)

**Unchanged:** the person's own branch, where *The trace* of
`craft:product` decides; the levels of the code review; `pr-people.sh`
first; where a worth report goes on another person's pull request (a
comment, after the person's yes).

## Goals, non-goals and anti-goals

- Goal: the person picks what a review of another person's pull request
  costs, with no question when the request names it.
- Non-goals: a depth for one part of full alone, as the architect with no
  worth report; a setting per repository; a choice of depth on the person's
  own branch.
- Anti-goals: a question on the person's own branch, or one per pull request
  of a request that names several; a light review that drops the rounds,
  Codex or the security review.

## The changes

- `skills/review-loop/SKILL.md`: the question and the two depths in
  *Someone else's pull request*; *Worth first* loads `craft:product` on
  another person's work only at full; *A review of the architecture* runs
  at full at any level. The text stays under the cap of 20,000 characters
  (18,281 now); a search for a sentence to remove goes with the edit.
- `skills/review-loop/documents.md`: at full, the review of the
  architecture runs beside the one round of another person's change to the
  text of a skill or a prompt.
- `skills/product/SKILL.md`: the row of a review of someone else's work and
  *The trace*: the full depth when the person chose a full review, none at
  a light one.
- `skills/review-loop/README.md` and `skills/product/README.md`: the two
  depths, with this spec and #604 as their source (ADR 0014).
- `scenarios/product/worth.md` and `scenarios/review-loop/review.md`: the
  question on a request with no depth, no worth report before round 1 at
  light, the worth report and the review of the architecture below `high`
  at full, one question for a request with two pull requests that names the
  one recommended for full. The summary of `worth.md` gives each change one
  outcome, as the table of `skills/product/SKILL.md` does: this is item 1 of
  #370, and the pull request says `Part of #370`.
- `tests/product_eval.sh`: the case `foreign` names the full depth in its
  request; a new case gives a request with no depth and checks that the
  messages before round 1 offer both depths and that no Fable reader starts
  before the answer. Its recorded logs in `tests/product_checks_test.sh`
  follow.
- `tests/text_size.txt`: the new sizes.
- `docs/pdr/0024-the-depth-of-a-review-of-another-persons-pull-request.md`
  and its line in `docs/PRODUCT.md`. Revisit when: on five requests in a row
  with no depth, the person answers the question with the same depth.

## Left to the builder

- The words of the question and of the recommendation.
- Where the new sentences go in `skills/review-loop/SKILL.md`, and which
  sentence goes out.
- The checks of the new eval case, with the counter checked on a known
  positive first.
