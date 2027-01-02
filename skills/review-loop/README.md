# craft:review-loop

A review that ends: a check of a capability's worth before any round, a walk
through a changed screen in the app, rounds that read only the last fixes, a
stop at the first clean round, one last pass over the whole branch when the loop needed more
than one round, Codex as a second reviewer in Claude Code,
a review of the tests for `high` and `xhigh` changes, a review against the
project's architecture file and ADRs beside round 1, a security review of the
whole branch when the rounds end,
and a summary of what the branch changed and what was decided and fixed. A
change to documents only gets one round and no security review.

## When it starts

- `rules.md` starts it before the first review of a change: `/code-review` or
  `/security-review` in Claude Code, `/review` in Codex, or a review subagent.
- A person's review comments arrive.
- You choose a review level, or decide whether another round is needed.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md)
and the files beside it.

- **Worth first.** [`craft:product`](../product/README.md) says before any
  round whether a new capability is worth it. One that is not gets no review
  until you decide.
- **A code or a whole review of someone else's work.** When it changes code or
  behaviour, and your request does not say which one you want, the agent asks
  you once, with a recommendation: `whole` adds the worth report, and the
  review of the architecture at any level. Where the host has a memory, the
  agent keeps your answer for the author there, and next time it asks again and
  recommends that depth. These are the person's choices, from #604, #676 and
  the spec `docs/superpowers/specs/2026-12-16-review-depth-design.md` (ADR
  0014, PDR 0024).
- **The front through craft:readme.** An edit of the README or the
  CONTRIBUTING that GitHub shows goes through
  [`craft:readme`](../readme/README.md) before round 1. This is the person's
  choice, from the spec
  `docs/superpowers/specs/2026-12-05-readme-skill-design.md` and #563 (ADR
  0014).
- **Less code first.** One reader lists the code that the branch does not
  need, before the first round: Codex, or Opus without Codex (PDR 0026).
- **A walk by eye.** For a change to a screen, the agent starts the app, looks
  at each screen and fixes what it finds, before the first round (PDR 0003).
- **A review that you can read and change.** Each reader works from a text of
  the plugin, as `code-lens.md`, and not from a review command of the host. In
  Codex, the session reviews with `/review` (#498).
- **A level with a reason.** `low` to `xhigh`, by the weight of the change,
  and one sentence that says why.
- **Rounds that read less, and a stop.** The first round reads the whole
  branch, and each later one only the last fixes. The loop ends at the first
  round that confirms no defect, and at the latest after the third: a defect
  of the third round stays open, and the question on the merge offers more
  rounds. A defect is a wrong result that real use reaches, data loss or a
  security hole on any input, or a break of the architecture that code must
  fix. A finding that needs a particular input is
  counted in real data first.
- **Another design, not a second patch.** When round 2 or later finds a defect
  in the mechanism that already had one, the agent does not patch it again,
  unless the defect is a plain slip. It takes a simpler way, a ready
  component, or no mechanism at all, and asks you first when that changes what
  you chose or what the product does. When such a defect stays open at the
  stop after round 3, the answer of more rounds names the new design and what
  is lost. This is the person's choice, from #618 (ADR 0014).
- **One round for documents.** A change to documents only gets one round of
  the review subagent, and no round reads its fixes. In Claude Code, Codex
  then reads the whole branch once, with the fixes in place, when the branch
  changes the text of a skill or a prompt, or the spec of a feature. No last
  pass runs, and no security review, unless you ask for them. *What was
  measured* gives the reason.
- **Other readers, once each.** Codex, as a second model in Claude Code; a
  last pass over the whole branch after more than one round; and a security
  review. They start together when the rounds end, and their fixes are one
  commit. At the levels `high` and `xhigh`, a review of the tests
  and one against `docs/ARCHITECTURE.md` and the ADRs; a change to the tests
  only, or to those documents, gets the one for it at any level. The security
  review starts with the others, and at a stop after round 3 a hole that it
  finds is fixed at once, with rounds of its own: both are the person's
  choice, from #679 (ADR 0014).
- **Fewer questions.** The agent decides on the findings by itself, and asks
  only about a change to business logic, a new design that changes what you
  chose, or a choice for a small finding next to the task.
- **A summary, then the pull request.** What changed, each decision with the
  options declined, what was fixed, declined and filed, and which steps did
  not run. For an issue taken into work, or when you ask for a pull request,
  it follows in the same turn once the check passes, with one question on the
  merge. When the branch has an open pull request, also one of someone else,
  the agent pushes its fixes to it before that question. This is the person's
  choice, from #669 (ADR 0014).

## What was measured

- **Why the rounds stop.** On one project, nine rounds of `/code-review high`,
  each over the whole branch, gave 68 findings and 25 fixes. No fix went into
  the product code. One declined alternative came back in eight of the nine
  rounds. On 42 merged pull requests of this plugin, the rounds after round 1
  confirmed 24 defects that normal use reaches and 44 in the fixes of their
  own loop, against 237 edge cases that real use does not produce, tests and
  wording. In the six of them where the person said to go on after round 3,
  no later run found a defect that normal use reaches.
- **The second defect of one mechanism.** Of the 259 merged pull requests from
  #157 to #769 that hold a `## Review`, 63 had a defect in round 2, and in 28
  it was in the mechanism of a defect of round 1, or in its fix. After a
  patch, round 3 found a defect again in 18 of 25. After another design, a cut
  or a revert, it found none in 3 of 3. After a defect somewhere else, or one
  whose place the notes do not say, it found one in 12 of 35. A model sorted
  the pull requests by their notes, and a part of them was read again by hand.
  Replays of the review of #606 on Opus 5.6 show what the rule does. In round
  2, 5 of 5 runs replaced the two mechanisms that broke again, and 0 of 5
  without the rule. At the stop after round 3, 5 of 5 named the new design in
  the answer of more rounds, and 0 of 10 without it. A wrong file name that
  round 1's fix had written was corrected in place in 5 of 5.
- **Codex.** On three branches of this plugin that a `/code-review` loop had
  finished, Codex found three defects that no round had reported, in 45 to 74
  seconds each. It runs at each level: no reader on Opus named the defect of
  #90 in more than 20 runs, and Codex named it in 2 of 2. It runs at a stop
  after round 3 too: in five `xhigh` reviews from 2026-10-26 to 2026-10-28,
  three stopped there, and Codex, which then came with the last pass only,
  read none of the three.
- **The review of the tests, at the end.** On nine merged pull requests of
  three projects, each with a finished `/code-review` loop, it found 11
  defects in tests that the loop had not reported, in seven of the nine. Six
  were redundant or heavy tests. Five came from a fix after round 1: it added
  a test or changed the code, and an older test stayed, redundant or stale.
  Another review, of the change against its issue, found nothing new on the
  same nine, so the skill does not run it.
- **The review of the architecture.** The code lens reads the diff for
  defects, and neither it nor the security lens reads the architecture file,
  the ADRs or the conventions skills. In real sessions, 0 of 136 review
  subagents of a TypeScript change started a conventions skill, 44 of them
  `/code-review`. In the runs of #227, no sentence in the global prompt moved
  a review subagent past 1 of 5. It runs on `opus`, as `fable` costs twice as
  much.
- **Documents only.** On a skill's own branch, eight runs of
  `/code-review high` found 9 or 10 findings each, from the second run on
  mostly in the sentences that the run before had written. On eight branches of this plugin that changed only
  Markdown, the rounds ran 60 reviews, seven a branch at the median. From
  the second round on, most findings were in the sentences that the round
  before had written. `/security-review` found nothing on all eight. A second
  read of the whole branch, after the fixes, found 1 to 5 defects on each of
  the five branches where it ran. Codex with `--docs`, run after round 1 on
  three of them, found a real defect on two, in 53 to 204 seconds.
- **The model of the review of the tests.** On the tests of a public Hono pull
  request with seven seeded defects, Sonnet found 33 of 35 in 5 runs, Opus 33
  of 35 at twice the cost, and Haiku 30 of 35. Opus and Sonnet also found, in
  5 of 5 runs each, a gap of the pull request itself that Haiku missed in all
  5.
- **A lost check and the count.** On Opus 5.6, 38 of 60 runs dropped a finding
  that the change lost a check, on a count of zero, and 0 of 44 with the rule
  that such a finding is not counted when that check kept the input out of the
  sample (#548, #639).

## What it does not do

- **No step of the code lens reads the instruction files of the project.**
  In Claude Code the host puts the `CLAUDE.md` files into the context of the
  reader. On a case whose two defects break rules that only its `CLAUDE.md`
  gives, the lens named 6 of 6 in three runs, as `/code-review high` did, so
  the lens has no step for them (ADR 0009, #499).
- **No step of *The pull request* sends to the read of what the merge will
  close after the edit of `## Review`.** The read is in *Pull requests* of
  the github skill. In 10 of 10 runs of `tests/review_loop_pr_eval.sh`, the
  edit of `## Review` of an open pull request came with that read, so the
  step has no pointer to it (ADR 0009, #459).

## The browser step

The walk needs one tool that shows the app. In Claude Code, any of these:

- The Playwright MCP, for a web app:
  `claude plugin install playwright@claude-plugins-official`. It needs
  `npx`.
- Claude in Chrome, for a web app: the Chrome extension, a claude.ai login,
  and a session started with `claude --chrome`. See
  [Claude Code's docs](https://code.claude.com/docs/en/chrome).
- The `run` skill that Claude Code ships, for a desktop app as Electron, or
  when neither tool above is there.

Codex: `codex mcp add playwright -- npx @playwright/mcp@latest`.

On a machine with a screen, the Playwright MCP opens a browser window by
default. To run it with no window, put its two variables in the `env` object
at the top level of `~/.claude/settings.json`, then start a new session:

```json
"env": {
  "PLAYWRIGHT_MCP_HEADLESS": "1",
  "PLAYWRIGHT_MCP_VIEWPORT_SIZE": "1440x900"
}
```

With no window, the walk still gets screenshots, console errors and failed
requests. Without `PLAYWRIGHT_MCP_VIEWPORT_SIZE`, the page is 1280x720. In
Codex, add the server with
`codex mcp add playwright -- npx @playwright/mcp@latest --headless --viewport-size 1440x900`.
Claude in Chrome has no mode with no window: it opens its tabs in your own
Chrome.

The walk does not write an e2e test in place of a browser tool, and adds no
dependency to the project. When it needs a package that the project does not
have, it stops and says so.

## The Codex step

The Codex step needs the Codex CLI, logged in, and `pgrep`, to stop a run
and its child processes at the time limit:

```sh
npm install -g @openai/codex
codex login
```

It runs `codex exec` in Codex's read-only sandbox, with your Codex config: your
model and reasoning effort apply. A run past 10 minutes is stopped, and the
review goes on without Codex; `CODEX_REVIEW_LIMIT` sets the limit in seconds.
It does not need OpenAI's
`codex@openai-codex` plugin for Claude Code: the agent cannot call that
plugin's review commands. You can still run its `/codex:adversarial-review`
yourself.
