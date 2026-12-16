# craft:review-loop

A review that ends: a check of a capability's worth before any round, a walk
through a changed screen in the app, rounds that read only the last fixes, a
stop at the first clean round, one last pass over the whole branch when the loop needed more
than one round, Codex as a second reviewer in Claude Code,
a review of the tests for `high` and `xhigh` changes, a review against the
project's architecture file and ADRs beside round 1, a security review last,
and a summary of what the branch changed and what was decided and fixed. A
change to documents only gets one round and no security review. In Claude
Code, Fable and Codex also read a
superpowers spec, and one more subagent checks its plan against it.

## When it starts

- `rules.md` starts it before the first review of a change: `/code-review` or
  `/security-review` in Claude Code, `/review` in Codex, or a review subagent.
- A person's review comments arrive.
- You choose a review level, or decide whether another round is needed.
- In Claude Code, `rules.md` starts it when superpowers' `brainstorming` has
  written a design doc, short or full, and after the self-review of
  `writing-plans`.

With superpowers installed, it replaces `requesting-code-review` and
`receiving-code-review`. In `subagent-driven-development`, the review after
each task stays as that skill sets it. In place of the final review of
`subagent-driven-development`, this skill starts after the last task.

## What you get

- **The front through craft:readme.** When the change edits the README or
  the CONTRIBUTING that GitHub shows on the repository's page,
  [`craft:readme`](../readme/README.md) checks those edits before round 1.
  This is the person's choice, from the spec
  `docs/superpowers/specs/2026-12-05-readme-skill-design.md` and #563
  (ADR 0014).
- **Worth first.** Before any round,
  [`craft:product`](../product/README.md) gives its verdict: on someone
  else's branch that changes code or behaviour, at a `whole` review (the text
  of a skill or a prompt that the product ships or sends to a model counts as
  behaviour); on yours when it adds a capability or changes what the product
  does, and has no report yet. A capability that is not worth it gets no review until you
  decide. A finding that shows the capability gives nothing comes to you too,
  not as a rebuild. On someone else's pull request, the agent first adds you
  as a reviewer, unless you are one already
  ([`craft:github`](../github/README.md)).
- **A code or a whole review of someone else's work.** On someone else's
  branch or pull request that changes code or behaviour, but for a dependency
  bump or a move that a script or a test proves unchanged, the agent asks you once
  which review you want, with a recommendation and its reason, unless your
  request already says it: `whole` gives the worth report and the review of
  the architecture at any level, `code` gives no worth report before round 1, the review of
  the architecture only where its level or its range calls for it, and the
  rest of the loop. One question covers a request with several pull requests, and
  recommends `whole` only for those that add a capability for your users or
  change what the product does for them, unless your request says that you
  decided to take them. "Do not weigh it" asks for `code`; the worth or the
  architect asks for `whole`. With nobody to answer and no depth in your request, the review is `code`,
  and the summary says what did not run. This is the person's choice, from
  #604 and the spec `docs/superpowers/specs/2026-12-16-review-depth-design.md`
  (ADR 0014, PDR 0024).
- **Less code first.** When the
  [ponytail](https://github.com/DietrichGebert/ponytail) plugin is installed,
  its `ponytail-review` runs once before the first round, and its cuts are one
  commit. Without ponytail the step is skipped, and the summary says so.
- **A walk by eye.** For a change to a screen, before the first round, the
  agent starts the app, walks the flow of the task, and looks at a
  screenshot of each screen: what moved, what overlaps, what is cut, and
  what did not load. It reads the console errors and the failed requests
  too, and looks again with long data and with nothing to show. It fixes
  what it finds while the app runs, looks again, and makes the fixes one
  commit, so the first round reads them. Without a tool that can show the
  app, or when the app does not start, the step is skipped, and the summary
  says why: see *The browser step* below.
- **A level with a reason.** `low` to `xhigh` by the weight of the change, and
  one sentence that says why. A change to
  documents only, the text of a skill or a prompt included, gets one review
  subagent in place of the code review. Its prompt only sends it to
  `docs-lens.md`, with no limit on its report: it reads the text against the
  code and the rules that it cites, follows each flow across the files, and
  tries the commands and patterns that the change adds or changes on a small
  sample, in a temporary folder, except a command that writes outside it or
  runs the project's code.
  When a skill's or a prompt's text comes with
  code, the code review takes the level of the code, and the subagent reviews
  the text.
- **A reader with the plugin's own text.** A round is one subagent that reads
  `code-lens.md`, and the security review one that reads `security-lens.md`:
  no step runs a review command of the host, so the review is the same in
  Claude Code and in ZCode, and you can read and change each rule of it. The
  code lens reads the diff four times, each time with one question, and the
  level says which of the readings it makes. Its report ends with a count of
  its findings: `scripts/report-check.sh` takes a report with no count line,
  or one that says it read nothing, as a read that failed. A
  session in Codex reviews with `/review` until its own run (#498).
- **Rounds that read less.** The first round reads the whole branch, with the
  docs that the change made false already fixed. Each round of fixes is one
  commit, and the next round reads only that commit.
- **A stop.** The loop ends at the first round that confirms no defect. A
  round whose report is cut, or that read no file of its range, does not
  count: its reader goes once more, and after two such reads the review
  stops, and the pull request says that it is not complete. A defect is a wrong result, a
  crash or a broken contract that real use reaches, or data loss or a
  security hole on any input, also in the fixes of the loop. A test, a
  comment, a name or wording is a nit, applied without another round. A
  finding that needs a particular input is counted first in a sample of real
  data: a count of zero declines it, unless it is data loss or a security
  hole. A finding of a review subagent, `/code-review`, `/review` or Codex
  whose only proof is its guess of what a model does in a case that the
  text of a skill or a prompt does not name is declined too, until a run or
  a real session outside the review shows a wrong result there, unless it
  is data loss or a security hole. A person's review comment is judged as
  any other.
  After the third round with a defect, the rounds stop, and that
  defect stays unfixed: its fix would need a round of its own. The merge
  question then offers up to three more rounds; on a merge, the open
  defects are filed as issues.
- **One round for documents.** A change to documents only gets one round of
  the review subagent, and no round reads its fixes. In Claude Code, Codex
  then reads the whole branch once, with the fixes in place, when the branch
  changes the text of a skill or a prompt, or a superpowers spec. No last
  pass runs, and no security review. The
  fixes for your review comments are one commit, with no round. Ask for more
  rounds, a last pass or a security review, and they run, with rounds on
  their fixes. Why: on eight branches of this plugin that changed only
  Markdown, the rounds ran 60 reviews, seven a branch at the median. From
  the second round on, most findings were in the sentences that the round
  before had written. `/security-review` found nothing on all eight. A
  second read of the whole branch, after the fixes, found 1 to 5 defects on
  each of the five branches where it ran. Codex with `--docs`, run after
  round 1 on three of them, found a real defect on two, in 53 to 204
  seconds.
- **One last look at the whole branch.** When the loop needed more than one
  round, one pass reads the whole branch again after it stops, to see how the
  fixes fit the rest. It never runs twice.
- **A second model.** In Claude Code, Codex reads the whole branch once, at
  each level: beside the last pass, after round 1 when the loop
  needed only one round, or after the stop at round 3. Its findings go
  through the same checks. After that stop, its defects stay unfixed, as
  round 3's do, and the summary names them. Without the Codex CLI or its
  login, in a ZCode session, or when Codex fails or runs past 10 minutes,
  the step is skipped, and the summary says so.
- **A review of the tests.** For `high` and `xhigh` changes, and a change to
  tests only, one review subagent, or `/review` in Codex, reads the tests of
  the whole branch once:
  beside the last pass, or after round 1 when the loop needed only one round.
  It finds a test missing where a defect can hide, a test that passes with
  its code deleted, a test that the change left stale, a test that repeats
  another, and brittle or heavy tests. It runs at the end because the fixes of
  later rounds add tests too, and an older test then often repeats a newer
  one. When the rounds stop after the third round with a defect, the last
  pass and this review are both skipped. In Claude Code, it runs on Sonnet:
  on the tests of a public Hono pull request with seven seeded defects,
  Sonnet found 33 of 35 in 5 runs, Opus 33 of 35 at twice the cost, and
  Haiku 30 of 35. Opus and Sonnet also found, in 5 of 5 runs each, a gap of
  the pull request itself that Haiku missed in all 5.
- **A review of the architecture.** In a project with `docs/ARCHITECTURE.md`
  or ADRs, one Opus subagent, or `/review` in Codex, reads the branch against
  them once, beside round 1: for `high` and `xhigh` changes, at a `whole`
  review of someone else's work, and for any change to that file or an
  ADR. It runs `invariants.sh --new-since` of
  `craft:architecture` and `clones.sh` of `craft:debt`. It finds
  a second structure beside an existing one, a module used past its public
  API, a broken invariant cited as `I-n`, a decision with no ADR or against
  one, a passage of the architecture file, of an accepted ADR or of any
  `CLAUDE.md`, `AGENTS.md` or file of `.claude/rules/` that the change made
  false, also one it does not touch, an edit of an ADR at the base with no
  dated line under `## Updates` that quotes the old words, a new job in a
  file past its limit, a copy to extract, and in a TypeScript, React or Go
  change, a breach of a rule of `craft:typescript-conventions`,
  `craft:react-conventions` or `craft:go-conventions`. Its fixes join those
  of round 1. With no such
  file, the summary says once that
  `craft:architecture` can write the first one, unless the project
  keeps none.
- **Later fixes are reviewed too.** The fixes from the last pass, the Codex
  review and the review of the tests are one commit. The fixes from the
  security review are one commit, and so are those from each set of your
  review comments, also after the pull request opens. Each of these commits
  that fixes a defect has rounds of its own: at the level of the loop's round 1, or `xhigh` for a
  fix to security code. On a change to documents only, a commit gets rounds
  only when you ask for rounds, or for the step that made it.
- **Fewer questions.** The agent fixes the obvious findings and decides the
  rest by itself. It asks only about a change to business logic: a rule, a
  calculation, a state, a permission, the data the product keeps or deletes.
  It asks too when a small finding next to the task needs a choice before it
  goes into the PR, as which of two ways fixes it.
- **A security review last.** One subagent reads the final branch once, with
  `security-lens.md`. Its fixes get rounds of their own, as the later fixes above. A
  change to documents only gets no security review, unless you ask for one.
- **A summary.** First a run of the repository's check on the final branch.
  In a project with an architecture file, the check also runs
  `invariants.sh --new-since`: a fix of a later round can break an
  invariant that the review of the architecture, beside round 1, did not
  see, and a failing hit marked `new` fails the check. Then what the branch changed
  as a whole, in one to five bullets. Then the rounds, each choice of the
  task and each default it kept, with the options declined and the reasons,
  what was fixed, what was declined and why, the issues filed, and the
  findings outside the task that the github skill calls a nit
  or rules out. Last, the docs the branch changed, or why it changed none. The pull request description carries the summary
  under `## Review`. In a public repository, an example from a private source in
  that section or in a reply to a review comment keeps no names, numbers,
  titles, paths or code.
- **Then the pull request.** For an issue taken into work, or when you ask
  for a pull request, the agent opens it after the summary, in the same turn.
  In a worktree, it asks one question: merge and clean up, merge only, or do
  not merge. After a stop at round 3, more rounds is one more answer.
  Clean up removes the worktree and the local branch after the merge, when
  nothing in them would be lost. This needs a passing check and a branch
  other than the default branch. Only the merge and the open questions on
  business logic wait for you.
- **Readers of a spec and of a plan.** In Claude Code, each design doc of
  superpowers, short or full, goes to Fable and Codex in parallel, in place
  of the one builder check that superpowers sends only for a project. Without the Codex CLI or its login, in a ZCode session, or when
  Codex fails or runs past 20 minutes, Fable reads it alone, and the agent
  says so. When the
  spec records a decision that needs an ADR, the second reader of
  `craft:architecture` reads it beside them, and Fable reads again the text
  that their answers changed. After the self-review of the plan,
  one more subagent checks the plan against the spec: a requirement with no
  task, a task that contradicts the spec, or a value that differs from it.
  It runs on Sonnet: on a plan with five seeded defects, Sonnet found 24 of
  25 in 5 runs, Opus 25 of 25 at twice the cost, and Haiku 22 of 25.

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
- **No step of *The findings* says how a check that the change lost is
  counted.** A count of past inputs of such a check gives 0. In 10 of 10
  runs of `tests/review_loop_count_eval.sh` on GLM-5.4, the main session
  kept the lost check and declined no finding on the count. 4 of them gave
  the reason that *The findings* already gives: with no real source to
  sample, as the inputs of later commits, the count declines nothing. So
  the count rule has no step for it (ADR 0009, #548).

## The ponytail step

ponytail is optional. Install it for the over-engineering review:

```sh
claude plugin marketplace add DietrichGebert/ponytail
claude plugin install ponytail@ponytail
```

Codex:

```sh
codex plugin marketplace add DietrichGebert/ponytail
codex plugin add ponytail@ponytail
```

It is not a dependency of this plugin. Codex plugins cannot declare one. In
Claude Code a dependency would also turn on ponytail's always-on mode, a hook
that needs `node`, for everyone who installs `craft`.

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
