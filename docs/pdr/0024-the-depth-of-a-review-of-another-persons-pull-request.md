# 0024 The person chooses a code or a whole review of another person's pull request

- Status: accepted
- Level: feature
- Date: 2026-12-16

## Updates

- 2027-01-02 #676: Decision. Was: "Else the agent asks once, also for a request with several pull requests: it recommends `whole` for each one that adds a capability for the product's users".
- 2027-01-02 #676: Revisit when. Was: "On five requests in a row with no depth, the person answers the question with the same depth: then that depth becomes the default with no question."

## Decision

A review of another person's pull request that changes code or behaviour
has two depths. A `code` review is the review loop with no worth report
before round 1. A `whole` review gives the worth report of the full depth,
with its two readers, and runs the review of the architecture beside round
1 at any level. A request that names a depth takes it. Else the agent asks
once, also for a request with several pull requests, each time: no answer
becomes a default. The question says what each depth checks and when it
fits. The agent keeps the answer for an author and a kind of change in its
own memory, where the host has one, and not in the project; at the next such
change of that author it recommends that depth and says so, unless the
request says that the person decided to take the change: that gets `code`.
With none remembered, it recommends `whole` for each one that adds a capability for the product's users, or changes
what the product does for them, unless the request says that the person
decided to take it, and `code` for the rest, with the reason in one
sentence. With no person and no depth in the request, the review is `code`,
and its summary says what did not run. Until this decision, another
person's work that changes code or behaviour got the full depth at each
review.

## Rests on

- In the person's sessions, 9 requests to review another person's pull
  request, in 5 private projects. None asks for the worth of the change,
  and one refuses it: the person stopped a panel of about 157,000 tokens of
  Fable and a Codex run, whose verdict was `do it` (#604). One asks only for
  a high-level read of the architecture, one only for the safety of an
  outside pull request.
- In one private project, a line of the project's memory already skipped
  the panel on the person's decided work: each project repeated it by
  itself.
- The panel is the user's tokens (`docs/PRODUCT.md`, *Money*).
- The person values one question on a request that names no depth. No run
  measured how often the question stops a review that needed none.

## Revisit when

The person declines the remembered depth of one author twice in a row, or
asks for a depth with no question.

## Options considered

- Five equal answers in a row end the question: dropped on 2027-01-02 (#676).
  The agent cannot know whether the product decision of a pull request is the
  person's to check, and it differs from author to author.
- Take the remembered depth of an author with no question: the same reason.
- Ask when the request names no depth: chosen. One stop on most requests.
- Ask only when the pull request adds a capability for the product's
  users, else `code` with one line: fewer stops, but the agent decides what
  a capability is, and can be wrong on a change to a screen.
- `code` always, with words in the request that turn on `whole`: no stop,
  and the person can forget that `whole` exists. One reader of the worth
  report recommended it, against the stop that a question adds to the
  goal of M3 · Skills hold in real runs.
- No change in the plugin, and a line in each project's own instructions:
  #604 stays a defect for other users.

## Links

#604, #370, #676, PDR 0027, `docs/superpowers/specs/2026-12-16-review-depth-design.md`,
*Someone else's pull request* in `skills/review-loop/SKILL.md`, *The trace*
in `skills/product/SKILL.md`
