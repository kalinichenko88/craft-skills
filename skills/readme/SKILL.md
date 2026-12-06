---
name: readme
description: Use when the person calls craft:readme, sets up a new repository, asks to fix or check the README or the CONTRIBUTING of a repository's front, its description or its topics, or to add badges or pictures to its README, or when a change edits the front's README or CONTRIBUTING.
---

# Readme

A person who opens a repository sees in its first screen what it is, whom it
is for, why to use it, and how to start. Each file of the front has one job,
and a file is made only when the repository needs it now.

## The front

The front is what GitHub shows on the repository's page: the README that it
picks, from `.github/`, then the root, then `docs/`; the CONTRIBUTING that it
links, from the same three places, else from the owner's `.github`
repository; the LICENSE at the root; the description; the topics. A README in
another subfolder, as that of one package, is not the front: it has a job of
its own, and this skill does not touch it.

## The job of each file

| File | Its reader | It holds | It does not hold |
| --- | --- | --- | --- |
| README | a visitor | in the first screen: what it is, whom it is for, the problem it solves, how to start (install and one example); then links to the details | a detail that changes with each feature: it stays in its own file, and the README links it |
| CONTRIBUTING | a person who changes the code | how to set up, the check, how to send a pull request, the release | a description of each test or script: its header or the architecture file holds it |
| LICENSE | a user of the code | the licence that the person chose | |
| Description | a person in a search or a list | one sentence: what it is and for whom | |
| Topics | GitHub search | the area, the language, the kind of tool | in a private or internal repository, any of its content that is not public, as a client's name |

In a private repository, the visitor of the README is a teammate.

## When a file is needed now

Make a file only on one of these signs; the first that holds decides:

1. The person asks for it.
2. LICENSE: a public repository with no licence. A private repository gets
   no licence unless the person asks.
3. CONTRIBUTING: the repository has steps for a person who changes the code
   that a user does not run, as a check command, the tests or a release. On
   a call, the plan says whether they go to CONTRIBUTING or stay as a short
   section at the end of the README, and the person's yes decides. In the
   work cycle, they stay where they are.
4. README, description: always.
5. Topics: always.

Any other file, as a code of conduct, a security policy or an issue
template: only on sign 1.

The licence is a decision about the whole project. When the person has not
named one, run `craft:product` on it. Then take the text from
`gh repo license view <spdx-id>`, and fill in the year and the holder.

## On a call

The person calls `craft:readme`, sets up a new repository, or asks about the
front:

1. Read the repository: its tree, its manifest, its check command, the files
   of the front, and
   `gh repo view <owner/name> --json description,repositoryTopics,visibility,licenseInfo`.
   `<owner/name>` is the repository of the remote that the person pushes to:
   with no argument, `gh` can take the upstream of a fork.
2. Check each file and each field against its job: what is missing, what is
   false, what is out of its job and where it goes.
3. Show the plan: each file to make, rewrite or cut, the place of each moved
   detail, and the new description and topics. Wait for the person's yes.
4. Write the files. Each claim comes from a line of the repository or of
   what the person gave, by the rule of `craft:writing`, with its list of
   claims outside the files.
5. Set the description and the topics with `gh repo edit <owner/name>`,
   after the visibility read of *Public repositories* in `craft:github`.
   Topics are public in a private repository too ("Topic names are always
   public, even if you create the topic from within a private repository",
   GitHub Docs), so that rule holds for them as for a public repository,
   and in a private or internal repository its own content counts as a
   private source for them. The description has the visibility of the repository.
6. Report what changed, and what the person still does by hand: in a public
   repository, the social preview image, in its settings page.

A request about one part, as "fix the topics", runs these steps for that
part alone.

## In the work cycle

A change of other work edits the front's README or CONTRIBUTING:

- Run steps 2 and 4 only, for the passages that the change touches, with no
  plan and no question. The list of claims goes into the final report.
- A passage that the change touches and that is out of its file's job:
  correct it in place, and propose its move in the final report.
- A new detail that the change adds to the README goes into its own file,
  and the README links it. When the repository has no file for that detail,
  make none: put the detail into the README, and propose its own file in the
  final report.
- A new description or new topics go into the final report as a proposal:
  `gh repo edit` writes at once, before the merge.

## Badges and pictures

Both only on the person's request.

- **Badges.** Read the repository and propose a list. Each badge comes from
  a fact of the repository: a workflow, the licence, a release, a package in
  a registry. A badge of a thing that the repository does not have is a
  false claim: leave it off the list. The person picks, and the picked
  badges go under the title.
- **Pictures.** The person makes them and gives the files. Put each one into
  the folder where the repository already keeps its pictures, or into
  `docs/images/` when there is none. Link it from the README at the place
  that it shows, with an alt text that says what it shows. For the social
  preview, name the step in the repository's settings page: no `gh` command
  sets it.
