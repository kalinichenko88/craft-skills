# craft:readme

The front of a repository: a README that tells a visitor what it is and why
to use it, and only the other files that the repository needs now.

## When it starts

- You call `craft:readme`, or you set up a new repository.
- You ask to fix or check the README, the CONTRIBUTING, the description or
  the topics, or to add badges or pictures to the README.
- A change of other work edits the README or the CONTRIBUTING: the review
  loop sends the edit through this skill before round 1.

The front is what GitHub shows on the repository's page: the README that it
picks, the CONTRIBUTING that it links, the LICENSE, the description and the
topics. A README in a subfolder, as the README of one package, is not the
front, and the skill does not touch it.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md).

- **A README for a visitor.** Its first screen says what the project is, whom
  it is for and how to start. Details stay in files that it links.
- **A CONTRIBUTING with the steps**, not a description of each test.
- **Only the files that the repository needs now**, with the description and
  the topics.
- **A plan before the writes.** On a call, the skill waits for your yes. In the
  work cycle, it corrects only what the change touches, and the final report
  proposes the rest.
- **Badges and pictures on request.** You pick the badges and give the
  pictures.

## What it does not do

- **It does not make the full set of community files at once.**
- **It does not choose a licence.** The licence is your decision about the
  whole project.
- **It does not upload the social preview.** GitHub sets it only in the
  repository's settings page; the skill names the step.
- **It does not copy outside templates.** The starters of
  `joelparkerhenderson/github-special-files-and-paths` are GPL-2.0, and the
  Contributor Covenant 3.0 is CC BY-SA 4.0.
- **It does not make the `<user>/.github` repository of default files.** You
  can ask for it.

## The choices and their sources

These are the person's choices (ADR 0014). Each one comes from the spec
`docs/superpowers/specs/2026-12-05-readme-skill-design.md` and #563. The
list of each choice in the text of the skill is the section *The design* of
that spec: the front, the job of each file, the signs of a file that is
needed now, the steps of a call and of the work cycle, and the badges and
pictures. The order in which GitHub picks a README, the public topics of a
private repository and the settings page of the social preview are facts of
GitHub, with their source in GitHub Docs.

- The call `craft:readme` builds what is missing or fixes what is there.
- The README is for a visitor: what it is, what for, and a wish to use it.
- Only the files that the repository needs now; no code of conduct by
  default.
- It works in public and private repositories.
- It sets the description and the topics.
- It runs in the work cycle, before the review.
- In the cycle, a touched passage out of its file's job is corrected in
  place and its move proposed; a new detail goes to its own file.
- Badges on request: the skill proposes them from the repository, and the
  person picks. Pictures on request: the person makes them, and the skill
  places them.
