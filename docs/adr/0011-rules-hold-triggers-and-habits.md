# 0011 rules.md holds the triggers of the skills and the habits of each turn

- Status: accepted
- Date: 2026-11-15

## Updates

- 2026-11-15 #414: Context. Was: "and on SubagentStart (ADR 0004)".
- 2026-12-04 #286: Consequences, Good. Was: "`rules.md` has 5,894 characters, under the 6,000 of ADR 0009".
- 2026-12-27 #639: Decision. Was: "The steps of a procedure whose moment has no skill, as the subagent that counts before a bug fix, stay as one sentence, and so do the steps that a skill already cites in the global prompt, as the subagent that finds the docs that a change makes false."
- 2026-12-27 #639: Context. Was: "They hold for the rules that stay:".
- 2026-12-30 #688: Decision. Was: "A new skill is worth it only when the rules and its description together get shorter (#639)."
- 2026-12-30 #688: Decision. Was: "A new sentence needs a failing run first (ADR 0009)."
- 2026-12-30 #664: Context, Options considered, Decision, Consequences, Confirmation. Cut, with no sentence corrected and no change of the decision. The cut text, with the list of the parts that left `rules.md` with no new place, is at `94e3e25`.
- 2026-12-30 #687: Decision. Was: "A new sentence needs a failing run first (ADR 0009), except the trigger of a skill that enters by a decision of the person (PDR 0025)."

## Context

`hooks/rules.sh` gives all of `rules.md` on SessionStart and on SubagentStart
(ADR 0004), but not to an `Explore` subagent of Claude Code (PDR 0012). At
the 11,672 characters of 2026-11-15 in each of the 2,980 transcripts of the
14 days before, that is about 35 M characters: an estimate, with no
compaction counted. About a third of the text was neither the trigger of a
skill nor a habit for each turn (#413).

`rules.md` does not go away. One sentence in it moved #253 from 0 of 7 runs
to 5 of 5. A skill that only its description calls was not invoked in 56 %
of the eval cases of Vercel
(https://vercel.com/blog/agents-md-outperforms-skills-in-our-agent-evals).

These are the reasons and the stories that left the text. They hold for the
rules that stay, and the first two for `craft:bug-fix`:

- **The count before a bug fix.** Red-then-green proves that the test runs
  the code, not that the case exists. A bug was filed from a hand-written
  `<li>a</li><li>b</li>`, tested green and shipped. The sources never gave
  that shape, 0 of 100 bodies, and the fix put a blank line inside 6 of 10
  real lists.
- **A guard on each surface.** A fix of only the surface that the report
  named is how the bug comes back under a new name.
- **The platform first.** Runtimes ship faster than training data, so the
  check reads the current docs.
- **Code speaks English.** Mixed-language symbols are ungreppable, and
  `git log` is read long after the team that wrote it.
- **An issue by its title.** A bare number sends the person to GitHub.
- **The Boy Scout Rule** is the campground rule of *Clean Code*: each
  check-in leaves the module a little better than the check-out found it.

## Options considered

- Give each sentence one label, and keep only the triggers and the habits:
  the text got about half its size.
- Shorten in place, as PR #163 did: it frees a few hundred characters, and
  the next rules fill them.
- Move the general habits into skills: a habit that must hold in each turn
  then fires only when a description matches.
- Keep a procedure whose moment has no skill in `rules.md`, as one sentence:
  the choice of 2026-11-15. Dropped on 2026-12-27 (#639): the bug fix kept
  188 of the 1,088 words, and each session and subagent read them with no bug
  to fix.
- A new skill only when the rules and its description together get shorter:
  the choice of 2026-12-27 (#639). Dropped as the only condition on
  2026-12-30 (#688): the trigger of `craft:skill-text` makes `rules.md` 155
  characters longer, but with its description alone, the skill of superpowers
  for the same work loaded in 8 of 24 sessions that edited a `SKILL.md`.
- A short part for an `Explore` or `Plan` subagent only (#414): it cuts the
  cost of one kind of subagent, and needs a trimmed text first.
- A machine check in place of the trailer rule: Claude Code's setting for the
  trailer is the person's, not the plugin's, and a hook that refuses such a
  commit is a change of its own.

## Decision

We will give each sentence of `rules.md` one label, and keep two of them:

- a trigger of a skill: at moment X, invoke skill Y;
- a habit for each turn, in a few sentences: when X, do Y, which gives Z.

The other labels leave the text:

- A procedure of one moment goes into the skill of that moment. A
  procedure whose moment has no skill gets a skill, and does not stay in
  `rules.md`: the test and the count of a bug fix went to `craft:bug-fix`.
  The subagent that finds the docs that a change makes false went to the
  first round of `craft:review-loop`. A new skill is worth it only when the
  rules and its description together get shorter (#639), or when the person
  decides on it, as on `craft:skill-text` and its trigger (#688, PDR 0025).
- A story or a reason goes into an ADR: this one, for the text of
  2026-11-15.
- A repeat of a skill is removed, and the trigger sends the agent to read
  it: the conditions of the Boy Scout Rule, in `filing.md`. A repeat stays
  when the agent can act with no skill loaded: the trailer rule, though
  *Commits* of `skills/github/SKILL.md` holds it too. In 14 days of
  transcripts on one computer, 44 of 78 subagents that ran `git commit` in
  other projects loaded no github skill.
- A rule for one repository goes into that repository's instruction file:
  the clause for a checkout of `craft-skills` went to `.claude/CLAUDE.md` and
  `AGENTS.md`.

A sentence that `tests/rules_test.sh` pins stays word for word. A new
sentence needs a failing run first (ADR 0009), except a trigger that enters by
a decision of the person: the trigger of a skill (PDR 0025), or of a step that
is a house choice (ADR 0014).

## Consequences

Good: after the cut of 2026-11-15, `rules.md` had 5,894 characters, about
half of what each session and each subagent got before. The rules that stay
are the ones that a session needs before a skill loads.

Bad: a habit has fewer words and no examples, so its behaviour can change in
runs that no eval covers, as the title next to an issue's number. The
reasons are out of the text that a run reads. A skill that took a rule must
keep it: when the skill drops it, the rule is gone from the plugin.

## Invariants

None: no `Check:` line sees a `.md` file.

## Confirmation

Review only for the labels. `tests/rules_test.sh` holds the sentences that it
pins.
