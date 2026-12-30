# 0003 The flows are specified as host-neutral scenarios in scenarios/

- Status: accepted
- Date: 2026-11-03

## Updates

- 2026-12-30 #664: Status. Was: "superseded by 0008". The decision never stopped: ADR 0008 repeated it, and adds only how a check reads a run. The person chose `accepted`.
- 2026-12-30 #664: Context. Cut, with no sentence corrected; the text until then is at `94e3e25`.
- 2026-12-30 #664: Decision. Was: "`tests/scenarios_eval.sh` checks craft against three of them". That eval left on 2026-12-29 (PR #673).
- 2026-12-30 #664: Decision. Cut the paragraph on the probe of 2026-11-03, which is at `94e3e25`. It ended: "In that case the log cannot show what it told: the two checks of the gist of the free task gave no verdict." ADR 0008 holds what a check reads now.
- 2026-12-30 #664: Consequences, Good. Was: "The probe checks what the script tests cannot: the model's writes, their order, and the messages that end a run."
- 2026-12-30 #664: Consequences, Bad. Was: "only the review ties them", "A message before a tool call cannot be checked from a Claude Code log", "The shape fits a flow that a message of the person starts; a flow that the run starts itself, as the filing of a finding, needs a When of another kind" (`scenarios/README.md` has a When of the run now) and "The first file covers only the take-in of the github skill".
- 2026-12-30 #664: Confirmation. Was: "`tests/scenarios_checks_test.sh` checks that each scenario that the eval names is a heading of `scenarios/github/take-in.md`. The rest is review only. A grep in the `lint` target of the `Makefile` is the place for the rule that a scenario names no agent host" and "The person chose no check of the words of a scenario for now (#231): it comes with the check of the shape".
- 2026-12-30 #666: Consequences, Bad. Was: "the text eval in CI ties them in one direction only (ADR 0007)".

## Context

The flow skills (github, roadmap, review-loop, product) said what they do
only as instructions to an agent in Claude Code or Codex: send a subagent,
run `gh`, run `/code-review`. Nothing said what a flow does apart from how
one host does it (#231). The evals mixed the two: `tests/review_loop_eval.sh`
checked "at most three rounds" and "/security-review in a subagent" side by
side.

The person intends a second implementation of the flows: an agent loop on a
server, with no shell, which keeps its own tasks and reaches GitHub through a
connector.

## Options considered

- Scenarios in a folder of their own, `scenarios/`, beside `skills/`: one
  Markdown file for each flow, four labels (Given, When, Then, Never) for
  each scenario, and the terms in `scenarios/TERMS.md`.
- The same files under `docs/scenarios/`: as cheap, but `docs/` holds the
  documents about craft, and a scenario is the text that craft is checked
  against.
- A "Scenarios" section in each `SKILL.md`: one place to edit, but another
  implementation then reads the text of the skills, and a host word sits a
  line away from the scenario.
- The cases of an eval, in the header and the task strings of a
  `tests/*_eval.sh`, as the other evals keep them: no new folder, but the
  cases then name the fake and the host of that eval, and another
  implementation cannot use them.
- Gherkin `.feature` files: a known form, but its tooling gives nothing to
  another implementation, and gherkin-lint had its last release, 4.2.4, in
  2023.
- Scenarios in a repository of their own: each implementation pins it, but
  a change of a flow then needs two pull requests. Of the last 30 commits
  that change `skills/` or `rules.md`, about 15 change what the person sees.

## Decision

We will keep the scenarios in `scenarios/`, one file for each flow, at
`scenarios/<skill>/<flow>.md`, in the shape that `scenarios/README.md` gives.
A scenario takes the words for a thing that an implementation keeps in its
own way from `scenarios/TERMS.md`, and names no agent host, no command and
no subagent. craft is one implementation of them. Where the README of a skill
or a picture differs from a scenario, the scenario holds. The conventions
skills get no scenarios: their text depends on no host already.

## Consequences

Good: a pull request that changes what a flow does can change its skill, its
scenario and its test together. Another implementation has a text to follow
that names nothing of craft. A move into a repository of its own stays cheap,
with `git subtree split`.

Bad: a change of a flow edits two texts, and the text eval in CI fails only
when the skill drops an item of its scenario. An item that no text gives is a
line in its log (ADR 0007). `TERMS.md` repeats some meanings that a skill
holds too, as *busy* in `skills/github/tracker.md`: another implementation
reads only `scenarios/`. The word "scenario" also names the picture sections
of the READMEs. The folder installs with the plugin.

## Invariants

None. `scenarios/` holds Markdown, which the checks read as data.

## Confirmation

The `scenarios` target of the `Makefile` checks the shape and the host words
of each scenario file. The text eval in CI fails when a change of a skill
drops an item of its scenario (ADR 0007). The rest is review only.
