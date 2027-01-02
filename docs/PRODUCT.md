# Product

The product decisions of `craft`: what its users see, pay or get, and what
the project owes by law or licence. The code's decisions are ADRs, in
[`ARCHITECTURE.md`](ARCHITECTURE.md).

## What it is, and for whom

`craft` is a plugin for three supported hosts: Claude Code, Codex and ZCode
(PDR 0020). It gives the agent working
rules and skills, so that it works on a project as a careful engineer does.

It is for a solo developer or a small team that keeps its work on GitHub.
The first user is the author.

## Direction

- The rules and the skills are text that a model reads. A rule earns its
  place by a measured run or by a decision of the person with its source (ADR
  0014), not by a guess.
- The plugin grows past development: skills for content and against AI slop
  (ADR 0002, #214). One plugin, one namespace `craft:`.
- **Current goal:** M8 · craft works without Superpowers. A person does a
  feature with craft alone, with the discipline that superpowers gives
  today. craft takes over the skills of superpowers that the sessions of its
  author use and craft lacks, each as a short text of its own, and a step
  goes into `main` with its trigger. craft does not support a person who
  keeps superpowers (PDR 0025).
  The `Done when` of the milestone names the issues that the goal needs.

## What it will not do

- Reach a forge or a tracker other than GitHub, until another person asks
  for one: a skill outside craft does the steps of the github skill for a
  project on another host (#185, PDR 0001).
- Add a config format of its own: the project's instruction file holds the
  settings. A setting of one person that a script reads, as the number of lanes
  (PDR 0009), is in `git config`.
- Drop its command hooks or its scripts to enter a catalog: they set craft
  apart, so the Claude plugin directory waits (PDR 0021).

## Constraints

- **Law and licence:** MIT. Recorded payloads in `tests/fixtures/` come only
  from public repositories, or from a fake tracker that a test builds. A text
  that takes from another project names it in `THIRD-PARTY-NOTICES.md`, with
  its licence.
- **The hosts:** Claude Code caps the context of one hook at 10,000
  characters, and `rules.md` loads through one hook for each event (ADR
  0004). An `Explore` subagent of Claude Code gets none (PDR 0012). After a
  compaction, Claude Code keeps only the first 20,000 characters of each
  skill (ADR 0006). Codex runs plugin hooks only after the
  person trusts them. ZCode has no hook at the start of a subagent, so a
  hook sends each subagent but `Explore` to read `rules.md` (ADR 0012); it
  shows no line with the number and the title of an issue (PDR 0014); and a
  ZCode session runs no Codex. On GLM-5.4, no gap of ZCode is open.
- **Money:** the plugin is free and earns nothing. Its cost is the user's
  tokens: the panel, the second reviewer, the walk of a screen and the evals
  call models.
- **The client:** none. No contract binds the project.

## Open questions

None.

## Decisions

- [0001 GitHub only, until another person asks for another host](pdr/0001-github-only.md) — accepted; revisit when: an issue or a comment from another person asks for the plugin on a forge or a tracker other than GitHub
- [0002 A correction of a plugin step goes to the tracker at Finishing, with no tool of its own](pdr/0002-corrections-at-finishing.md) — accepted; revisit when: a session reaches Finishing with a correction and shows no draft, or a host lets a plugin tool's description always load
- [0003 A change to a screen is walked by eye once, before round 1](pdr/0003-ui-walk-by-eye.md) — accepted; revisit when: the first 5 reviews with the walk show 0 findings from it in total
- [0004 Filing puts a low finding straight into Later](pdr/0004-later-at-filing.md) — rejected; revisit when: a tracker that uses craft holds more open low findings with no milestone than one triage approval can take
- [0005 The architecture skill stays whole](pdr/0005-architecture-skill-stays.md) — accepted; revisit when: a run of `tests/architecture_eval.sh` gives an arm with no skill the same count as the arms with the skill on each task
- [0006 The agent asks once whether the person chooses the technologies](pdr/0006-ask-who-chooses-technologies.md) — accepted; revisit when: a person who answered no stops the agent over a technology that it chose, or one who answered yes calls a question too small to ask
- [0007 An assignee says who may take an issue, and the label in progress says that its work runs](pdr/0007-in-progress-by-label.md) — accepted; revisit when: two sessions take one issue because one did not put the label on, or the person asks for a step that takes the label off stopped work
- [0008 An accepted ADR or PDR says what holds now: a fact or a decision that changed is corrected in its own file, with a dated line that keeps the old words](pdr/0008-adr-fact-corrected-in-place.md) — accepted; revisit when: a review lens or a reader takes a changed decision for a fact, or a fact for a changed decision, twice; or a run shows that an agent takes the old words of an `## Updates` line as the current fact; or a later decision needs a reason that a rewrite took out of a record, twice
- [0009 The next task and the parallel work come from the goal of the nearest milestone, in as many lanes as the person runs](pdr/0009-next-task-from-the-goal.md) — accepted; revisit when: a lane 1 on a real tracker leaves out a task that the goal needs twice, or the person declines the re-plan that a note offers twice, or sets `max` or raises the number of lanes right after a warning twice
- [0010 A failure that a check or a default in the code keeps its input from is not filed](pdr/0010-ruled-out-failure-not-filed.md) — accepted; revisit when: a finding that the trace ruled out turns out to be a defect that real use reaches, or a tracker that uses craft closes two issues in a month because their input never reaches the code
- [0011 A finding in the task's module that needs only a choice goes to the person as a question](pdr/0011-choice-in-the-module-asked.md) — accepted; revisit when: of the first 5 real questions by this rule, the person calls 2 not worth a question, or answers 2 of them with "file it"
- [0012 An Explore subagent of Claude Code gets no rules](pdr/0012-explore-subagent-gets-no-rules.md) — accepted; revisit when: a transcript of an `Explore` subagent shows a write of `gh`, a commit or a push that its prompt did not ask for, or 10 of 100 subagents in 14 days are `Plan`
- [0013 A review agent's guess about a case that the text of a skill does not name is declined until a run shows the failure](pdr/0013-unseen-case-declined.md) — accepted; revisit when: a gap that the loop declined fails in at least 3 of 10 runs later, twice, or a person asks twice in a month for a declined case to be run and added
- [0014 The hook shows the number and the title of an issue that a prompt names alone](pdr/0014-hook-shows-issue-title.md) — accepted; revisit when: Claude Code stops giving a message before a tool call as a narration, or a take-in from a prompt that is not the issue alone shows a narration with no title, twice
- [0015 An install of craft follows the branch `release`, which only a release moves](pdr/0015-update-at-a-release.md) — accepted; revisit when: a fix waits on `main` for more than 7 days with no release, twice, or a person asks for the update of each push in Claude Code
- [0016 The first data store of its kind gets an ADR for that alone](pdr/0016-adr-for-a-first-store.md) — rejected; revisit when: the `store` task gets no ADR in at least 3 of 10 runs with the skill; or a real project has to migrate a first store that got no ADR, twice
- [0017 The plugin reviews with its own texts, in every host](pdr/0017-own-review-texts.md) — accepted; revisit when: the lens names fewer confirmed defects than the review command of a host on three new cases, or a text of the plugin cannot be kept at the level of a host's command for its cost
- [0018 The Go skill sets one stack: go-flags, lgr, routegroup, rest, tollbooth, sqlx, errgroup, testify, moq and GoReleaser](pdr/0018-go-stack.md) — accepted; revisit when: a Go release that a library of the stack does not build with, a licence file in repeater, or a security advisory against a library of the stack with no fixed release in 30 days
- [0019 The readme skill builds a repository's front on a call and before the review, one file at a time when it is needed](pdr/0019-repository-front.md) — accepted; revisit when: the author writes a prompt by hand to fix a README or a CONTRIBUTING that the skill made, in 2 of the next 5 repositories
- [0020 craft supports three hosts: Claude Code, Codex and ZCode](pdr/0020-hosts.md) — accepted; revisit when: a whole task in ZCode merges a known defect that the same task in Claude Code fixes, twice after #548, #549 and #550 close; or a release of ZCode stops reading `.claude-plugin/` or the hooks of a Claude Code plugin
- [0021 A new user learns craft from a page and a post on the author's blog, not from a site of its own](pdr/0021-where-users-learn-craft.md) — accepted; revisit when: in the 14 days after the post, kalinichenko.dev brings at least 20 unique visitors to the repository by its traffic referrers, or people other than the author open 5 issues; for the Claude plugin directory and the name `craft`: the organization is Verified, or a new run of Validate on `main` gives no blocking finding
- [0022 A file does one job, and nothing in craft limits its size](pdr/0022-size-limit-gate-or-signal.md) — accepted; revisit when: a file takes a second job in a change that the review does not flag, twice; or real sessions show, twice, that a file grows with no reason and no word of it
- [0023 The debt map reads the tests of its hotspots, with one Opus reader per area](pdr/0023-tests-in-the-debt-map.md) — accepted; revisit when: the person closes the tests issue of a debt map as not planned, or Sonnet, on the areas of a real suite where Opus names hollow tests, names at least two thirds of them
- [0024 The person chooses a code or a whole review of another person's pull request](pdr/0024-the-depth-of-a-review-of-another-persons-pull-request.md) — accepted; revisit when: the person declines the remembered depth of one author twice in a row, or asks for a depth with no question
- [0025 craft works without superpowers, takes over the skills of it that its author uses and craft lacks, and does not support a person who keeps it](pdr/0025-craft-and-superpowers.md) — accepted; revisit when: a person other than the author asks, in an issue of craft, to use craft beside superpowers, twice; or #478 shows craft alone below both plugins on the last release before the switch; or a real build with craft alone loses a part or a decision after a compaction
- [0026 The plugin finds code that is not necessary with its own text, and simplifies each part that it builds](pdr/0026-who-finds-code-that-is-not-necessary.md) — accepted; revisit when: on five branches in a row the review gives no cut that the branch takes, or on ten parts in a row the simplification changes nothing, or a smaller model names as many of the cuts that hold as Opus does
- [0027 The worth check of a feature goes as deep as its decision is open](pdr/0027-the-depth-of-the-worth-check-of-a-feature.md) — accepted; revisit when: the light check stops decided work twice and the person answers both times that nothing changed, or work on a decided issue builds what a later input took back with no word of it
