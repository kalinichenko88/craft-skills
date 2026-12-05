# The readme skill — design

Date: 2026-12-05. Status: approved by the person on 2026-12-05.
Issue: #563. Related: #230 and #513
(`craft:writing`), #505 (M5, prose that reads as a person's), #337, #339 and
#503 (the README of craft itself).

A new skill of the craft plugin, `craft:readme`. The person calls it by name,
and it builds or fixes a repository's front: the README, the CONTRIBUTING,
the licence, the description and the topics. Each file has one job, and a
file is made only when the repository needs it now. It also runs in the work
cycle: when a change edits the README or the CONTRIBUTING of the repository's
front, the edit goes through the skill, before the review.

**Problem:** A person who opens a repository does not see at once what it is,
whom it is for and why to use it, and its owner keeps coming back to fix the
README and the CONTRIBUTING by hand, with a prompt written each time.
**Touches:** `skills/writing/SKILL.md:1-32` each claim of a README from a line
of the input; `skills/github/SKILL.md` *Public repositories*, the visibility
read before a write; `rules.md:54-60` *Docs move with the change*, the step
in which a change edits its docs; `README.md:1-35` and `:36-82` the opening
and the restated rules and skills of craft's own README; `CONTRIBUTING.md:5-393`
one section *Develop*, mostly a paragraph for each eval; `docs/ARCHITECTURE.md`
*Codemap* and *Modules*, which already list the tests;
`docs/adr/0014-house-choice-enters-with-no-threshold.md` the rule that admits
a house choice into the text of a conventions skill.

## The worth of the task

The report of `craft:product` at the start of the feature, merged from its two
readers, Fable and Codex, on 2026-12-05. They did not see the conversation.

**Verdict:** do it another way
**Why:**
- No run measures what an agent does wrong here with no skill, and ADR 0009
  admits a sentence for a case only after a failure in at least 3 of 10 runs.
- `craft:writing` already loads on a README (`skills/writing/SKILL.md:3`).
- The author's 43 non-archived repositories, by GraphQL on 2026-12-05: of 15
  public, 8 have no topics, 7 no licence, 13 no CONTRIBUTING, 15 no code of
  conduct; of 28 private, 17 have no description and 22 no topics.
  `craft-skills` scores 57 % in GitHub's community profile.
- A public `<user>/.github` repository gives CONTRIBUTING, CODE_OF_CONDUCT,
  SECURITY and issue templates to each repository of the account; the author
  has none (`gh api repos/kalinichenko88/.github` gives 404). A licence cannot
  be a default file.
- `github/awesome-copilot` has `skills/repo-standardizer` (MIT, 25,961
  characters): it makes all the files at once and sets no description or
  topics.
- The task is not in the goal of M7 or M8.
**Readers disagree:** Codex: defer until the task fails in at least 3 of 10
runs with no skill. Fable: do it another way, narrow: the `.github`
repository now, then a skill with only what a run shows to fail.
**Questions:** the person: which choices are yours and enter with no run;
does a private repository need a licence or a CONTRIBUTING.

**The person's answer**, 2026-12-05: option 1 of the conversation, a new
skill `craft:readme`. The worth is the entry point: the agent may do well
alone, but then the person writes the prompt each time. A run with no skill
cannot measure that. The skill holds the person's choices, as ADR 0014 lets a
conventions skill do, and no sentence for a guessed failure of the model.

The data of this repository, 2026-12-05: `README.md` changed in 69 commits in
60 days, almost all of them `feat` and `fix` commits of other work, because
it restates the rules of `rules.md` and each skill. `CONTRIBUTING.md` has 403
lines, 389 of them in one section, *Develop*, and each new eval added a
paragraph there.

## Goals

- A visitor of the repository sees in its first screen what it is, whom it is
  for, why to use it, and how to start.
- `craft:readme` builds the front of a new repository, or checks and fixes
  the front of an existing one, with no prompt from the person beyond the
  call.
- Each file keeps to its job, so a feature does not have to rewrite the README.
- A file is made only when the repository needs it now.
- The same rules hold when a change of other work edits a README or a
  CONTRIBUTING, before the review.

## Non-goals

- The full set of community files at once: CODE_OF_CONDUCT, SECURITY, SUPPORT,
  FUNDING, issue and pull request templates come only when the person asks.
- The `<user>/.github` repository of default files: the person can ask for it;
  the skill does not make it.
- Uploading the social preview image: GitHub sets it only in the settings
  page, with no `gh` command; the skill names the step.
- Badges or pictures that the person did not ask for.
- A choice of licence by the skill: the licence is the person's decision.
- Copies of outside templates in the plugin: the starters of
  `joelparkerhenderson/github-special-files-and-paths` are GPL-2.0, and the
  Contributor Covenant 3.0 is CC BY-SA 4.0.

## Anti-goals

- A README that grows with each feature, as craft's does now.
- A CONTRIBUTING that describes each test, where the test's file or the
  architecture file already does.
- A file made "for later".

## The approaches

1. **A new skill `craft:readme`** (chosen): the jobs of the files, the steps,
   a call by name, and one sentence in step 1 of the rounds of
   `craft:review-loop` that sends an edit of the front's README or
   CONTRIBUTING through it. Cost: about the size of PR #513 with no eval.
2. **A side file of `craft:writing`**: no new name, but no `craft:readme` to
   call; `writing` is about any text, and `gh repo edit` is not its job.
3. **`repo-standardizer` and a `.github` repository**: nothing to build, but
   it makes all the files at once, and it is not in craft's cycle.

## What the person decided

- The call `craft:readme`: it builds what is missing or fixes what is there.
- The README is for a visitor: what it is, what for, and a wish to use it.
- Only the files that the repository needs now; no CODE_OF_CONDUCT by default.
- It works in public and private repositories.
- It sets the description and the topics.
- It runs in the work cycle before the review.
- In the cycle, a touched passage out of its file's job is corrected in place
  and its move proposed; a new detail goes to its own file.
- Badges on request: the skill proposes them from the repository, the person
  picks. Pictures on request: the person makes them, the skill places them.
- craft's own README and CONTRIBUTING: the plan in this pull request, the
  rewrite in the next.

## The design

### The front

The front is what GitHub shows on the repository's page: the README that it
picks (`.github/README.md`, then the root, then `docs/`), the CONTRIBUTING
that it links (the same three places), the LICENSE at the root, the
description and the topics. A README in a subfolder, as
`skills/<name>/README.md` here or a package README in a monorepo, is not the
front: it has a job of its own, and the skill does not touch it. In this
repository, 18 files are named `README.md` before this change; one of them
is the front.

### The files of the skill

- `skills/readme/SKILL.md`, the product text, target under 6,000 characters.
- `skills/readme/README.md`, for people: when it starts, what you get, what
  it does not do.
- No script: each write is one `gh` command, and the checks are reading.

### The trigger

The `description` of `SKILL.md`: the person calls `craft:readme`, sets up a
new repository, asks to fix or check the front's README or CONTRIBUTING, the
description or the topics, or a change edits the front's README or
CONTRIBUTING.

One sentence in step 1 of *The rounds* of `skills/review-loop/SKILL.md`,
which already commits the docs that the change makes false before round 1:
when those docs are the front's README or CONTRIBUTING, the edit goes through
`craft:readme`. It is the person's own words, "before code review", and a
house choice in the text of a skill (ADR 0014 as rewritten here). The
alternative, a sentence in `rules.md` *Docs move with the change*, needs a
failing run of the loads by the description first (ADR 0011), a run of
`tests/rules_decision_eval.sh` and the CI rows that read `rules.md`; it waits
until the loads in review-loop show a miss. `review-loop/SKILL.md` has 17,776
characters, under the cap of 20,000 and over its target of 15,000; the
sentence adds 165. A target fails no check (ADR 0009).

A direct request about one part, as "fix the topics", runs the steps of a
call by name for that part alone.

### The job of each file

The text of `SKILL.md` holds these as the person's choices:

| File | Its reader | It holds | It does not hold |
| --- | --- | --- | --- |
| README | a visitor | in the first screen: what it is, whom it is for, the problem it solves, how to start (install and one example); then links to the details | the details that change with each feature: they stay in their own file, and the README links to it |
| CONTRIBUTING | a person who changes the code | how to set up, the check, how to send a pull request, the release | a description of each test or script: its header or the architecture file holds it |
| LICENSE | a user of the code | the licence that the person chose | — |
| Description | a person in a search or a list | one sentence: what it is and for whom | — |
| Topics | GitHub search | the area, the language, the tool kind | a name from a private source: topics are public even in a private repository |

In a private repository, the visitor of the README is a teammate.

### When a file is needed now

The skill makes a file only on one of these signs, the first that holds:

1. The person asks for it.
2. LICENSE: a public repository with none. The licence is a decision about
   the whole project, so `craft:product` runs on it at its full depth; the
   skill then takes the text from `gh repo license view <spdx-id>`, with the
   year and the holder filled in. A private repository gets none unless the
   person asks.
3. CONTRIBUTING: the repository has steps for a person who changes the code
   that a user does not run, as a check command, the tests or a release. On a
   call by name, the plan says whether they go to CONTRIBUTING or stay as a
   short section at the end of the README, and the person's yes decides. In
   the work cycle, they stay where they are.
4. README, description: always.
5. Topics: always. GitHub refuses a topic outside its limits, so the skill
   holds no sentence on them (ADR 0009, step 4).

Any other file: only on sign 1.

### The steps

On a call by name, or at a new repository:

1. Read the repository: its tree, its manifest, its check command, its
   README, CONTRIBUTING and LICENSE, and
   `gh repo view <owner/name> --json description,repositoryTopics,visibility,licenseInfo`,
   where `<owner/name>` is the repository of the remote that the person
   pushes to.
2. Check each file and each field against its job: what is missing, what is
   false, what is out of its job and where it goes.
3. Show the plan: each file to make, rewrite or cut, with the place of each
   moved detail, and the new description and topics. Wait for the person's
   yes.
4. Write the files. Each claim comes from a line of the repository, by the
   rule of `craft:writing`, with its list of claims after the text.
5. Set the description and the topics with `gh repo edit <owner/name>`, after the
   visibility read of *Public repositories* of `craft:github`. Topics are
   public in a private repository too ("Topic names are always public, even
   if you create the topic from within a private repository", GitHub Docs),
   so that rule holds for them as for a public repository. The description
   has the visibility of the repository.
6. Report what changed, and what the person still does by hand: the social
   preview.

In the work cycle, when a change edits the front's README or CONTRIBUTING:
steps 2 and 4 only, for the passages that the change touches, with no plan
and no question; the list of claims of `craft:writing` goes into the final
report. A change of the description or the topics goes into the final report
as a proposal: `gh repo edit` writes at once, before the merge.

A passage that the change touches and that is out of its file's job, as a
restated rule of `rules.md` in craft's README, is corrected in place, and its
move goes into the final report as a proposal. A new detail of the change
never goes into the README: it goes into its own file, and the README links
it (the person's answer, 2026-12-05). When the repository has no file for
that detail, the cycle makes none: the detail goes into the README, and the
final report proposes its own file, since a file is made only when it is
needed now.

### Badges and pictures

Both only on the person's request.

- **Badges.** The skill reads the repository and proposes a list. Each badge
  comes from a fact of the repository: a workflow, the licence, a release, a
  package in a registry. A badge of a thing that the repository does not have
  is a false claim, so it is not on the list. The person picks; the picked
  badges go under the title.
- **Pictures.** The person makes them and gives the files. The skill puts each
  into the folder where the repository already keeps its pictures, or into
  `docs/images/` when there is none, and links it from the README at the place
  that it shows, with an alt text that says what it shows. For a picture of
  the social preview, it names the step in the settings page, since no `gh`
  command sets it.

### What else changes

- `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`,
  `.codex-plugin/plugin.json`: `readme` in the list of skills.
- `README.md`: `craft:readme` in the list of skills.
- `docs/ARCHITECTURE.md`: a *Modules* row, `readme | skills/readme/ | text
  only`; *Direction in text*: review-loop names readme, and readme names
  writing, github and product.
- `tests/text_size.txt`: a line for `skills/readme/SKILL.md`, and the new size
  of `skills/review-loop/SKILL.md`.
- No pin: a pin carries the reason of a run (`tests/rules_pins.txt:1-6`).
- ADR 0014 rewritten by *A changed ADR*: a house choice of the person enters
  the text of a skill, not only of a conventions skill, with a fence: each
  choice has its source, a spec, a PDR or an issue, and the skill's README
  lists the choices with their sources, or names a list that does, as
  `tests/go_conventions_rules.txt` with Q1 to Q7 and Q12 of #522. The sources go in
  the README, not in `SKILL.md`. The title, *Decision*, *Consequences*,
  *Confirmation* and *Options considered* (the old scope, as *A changed ADR*
  asks) change, each with its `## Updates` line, and the index line
  in `docs/ARCHITECTURE.md` takes the new title in the same commit. The risk
  that the reader of the decision named: "house choice" becomes a label by
  which any sentence skips step 1 of ADR 0009; the fence is the answer.
- A new PDR 0019, *The readme skill*: the person's decision, the panel's
  verdict, why a house choice is a decision and not a guess
  (`docs/PRODUCT.md:17-18`), and its *Revisit when*; its line in the index of
  `docs/PRODUCT.md`.

### How we know it works

Before the merge, run `craft:readme` on a copy of this repository up to step 3,
and the author judges the plan for `README.md` and `CONTRIBUTING.md`. The
rewrite of craft's own README and CONTRIBUTING is the next pull request, from
an issue filed in this one: the move of about 389 lines of CONTRIBUTING needs
its own decisions, where the eval descriptions go, and
`tests/eval_sessions_test.sh:24` and `.claude/rules/scenarios.md:20` read or
cite that file (the person's answer, 2026-12-05).

The revisit of PDR 0019: the author writes a prompt by hand to fix a README or
a CONTRIBUTING that the skill made, in 2 of the next 5 repositories.

## Left to the builder

- The words of `SKILL.md` and of its `description`, inside the jobs and the
  steps above.
- The exact place of the sentence inside step 1 of *The rounds* of
  `skills/review-loop/SKILL.md`. This pull request does not edit `rules.md`.
- The text of the follow-up issue.
