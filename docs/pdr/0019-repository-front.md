# 0019 The readme skill builds a repository's front on a call and before the review, one file at a time when it is needed

- Status: accepted
- Level: feature
- Date: 2026-12-05

## Decision

We will give craft a skill, `craft:readme`, that builds or fixes a
repository's front: the README that GitHub shows, the CONTRIBUTING, the
licence, the description and the topics. The person calls it by name, and
`craft:review-loop` sends an edit of the front's README or CONTRIBUTING
through it before round 1. Each file has one job: the README tells a visitor
what the project is, whom it is for, why to use it and how to start, and a
detail that changes with each feature stays in its own file. A file is made
only when the repository needs it now: no code of conduct, security policy or
template unless the person asks. Badges and pictures come only on the
person's request.

## Rests on

- `README.md` of craft changed in 69 commits in the 60 days to 2026-12-05,
  almost all of them `feat` and `fix` commits of other work, because it
  restates the rules and each skill, by `git log --since=60.days -- README.md`.
- `CONTRIBUTING.md` of craft has 403 lines, 389 of them in one section,
  *Develop* (lines 5-393), mostly a paragraph for each eval, at the base of
  #563.
- With no skill, the person writes a prompt each time to fix the README. The
  worth of the skill is the call, not a failure of the model that a run with
  no skill would show, by the person's words in the conversation of #563.
- A house choice is a decision of the person, not a guess about the model:
  `docs/PRODUCT.md` asks a rule to earn its place "by a measured run, not by
  a guess", and ADR 0014 admits a choice with its source.

## Revisit when

The author writes a prompt by hand to fix a README or a CONTRIBUTING that the
skill made, in 2 of the next 5 repositories.

## Options considered

- A side file of `craft:writing`: no new name to call, and `gh repo edit` is
  not the job of a skill about any text.
- `repo-standardizer` of `github/awesome-copilot` and a `<user>/.github`
  repository: nothing to build, but it makes all the files at once, and it
  is not in craft's cycle.
- Defer until the task fails in at least 3 of 10 runs with no skill (one
  reader of `craft:product`), or a narrow skill after such runs (the other
  reader): the person chose the skill, since a run cannot measure the prompt
  that the person writes each time.

## Links

#563, ADR 0009, ADR 0014,
`docs/superpowers/specs/2026-12-05-readme-skill-design.md`
