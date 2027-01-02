# 0006 The agent asks once whether the person chooses the technologies

- Status: accepted
- Level: feature
- Date: 2026-11-09

## Updates

- 2027-01-02 #750: Decision. Was: "After a no, the agent chooses them, asks nothing more about them, and does not tell the person its choice afterwards; the ADR and the pull request still record it."
- 2027-01-02 #750: Rests on. Was: "The person's decision on #266, 2026-11-09: a person who said no does not need to see the choice."
- 2027-01-02 #750: Options considered. Was: "Ask first, and after a no show the choice at the end, as information: rejected by the person, because a person who said no does not need it." and "Ask first, and after a no say nothing more: chosen."

## Decision

We will have the agent ask the person one question when the work needs a new
technology, as an external dependency, a framework, a build tool or a data
store, before it chooses the first one: do you want to choose the
technologies yourself? After a no, the agent chooses them and asks nothing
more about them. It names each choice to the person in one line of the
summary before the merge question, and not as a question. No earlier message
names it; the ADR and the pull request record it. After a yes, each choice
goes to the person as a question with its options, before the first edit that
uses it. With no person, the answer is no.

## Rests on

- In a real session, the agent chose a build tool and a router itself, and
  the person stopped it after the code started
  ([#266](https://github.com/kalinichenko88/craft-skills/issues/266)).
- The person's decision on #750, 2027-01-02: a person who said no sees the
  choice before the merge, in the summary that names each choice of the task.

## Revisit when

A person who answered no stops the agent over a technology that it chose, or
a person who answered yes calls a question about a technology too small to
ask.

## Options considered

- The agent always chooses, as before: the person learns of the choice after
  the code starts (#266).
- A question at each choice: a person who does not want to choose gets
  questions all the same.
- Ask first, and after a no show the choice at the end, as information:
  rejected by the person on 2026-11-09 (#266), and chosen by the person on
  2027-01-02, as one line of the summary (#750).
- Ask first, and after a no say nothing more: chosen on 2026-11-09, and
  dropped on 2027-01-02. The summary names each choice of the task, so the two
  rules could not both hold.

## Links

#266, #750, `skills/architecture/SKILL.md` *Who chooses the technologies*,
`skills/review-loop/summary.md` *The summary*

## Checked

- 2026-11-09 8 Opus runs of `claude -p` on a web-app task in
  `tests/fixtures/architecture/repo`, 3 on the text before and 5 on the new
  text: 0 of 8 asked. `claude -p` gives no question tool, and the runs wrote
  that no one can answer, so they took the answer no, as the decision says
  for a run with no person. The branch with a person is not measured.
