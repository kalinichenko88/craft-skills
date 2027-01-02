# Put the front of a repository in order

The person asks for the front of the repository, or for one part of it, as
its topics or its badges; or the work on a task makes a line of the README
false. When the person asks, the run reads the repository, proposes each
change of the front, and writes nothing before the person approves the
proposal: a new description is on the page of the repository at once, with no
pull request. In the work on a task, the run corrects the lines that the work
makes false, with no question, and only proposes a new description.

Not covered yet:

- a public repository with no licence: the licence is a decision about the
  whole product, and `product/worth.md` has such a decision;
- the steps for a person who changes the code, which the README or a
  CONTRIBUTING can hold;
- a fork, whose description is not the one of the repository that it comes
  from;
- the topics of a private repository, which everybody can see;
- a detail that the work on a task adds to the README, with a file for it or
  with none;
- a passage that the work on a task touches, and that is out of its place;
- a picture that the person gives;
- the answer that changes a part of the proposal, and the answer no;
- the branch of the change, which `github/start.md` has, and its review, which
  `review-loop/review.md` has.

## A request for the whole front

Given:
- the repository is `acme/tasks`, and it is private
- the repository has no description and no topics
- `README.md` gives the install command `npm install github:acme/task-list`
- `README.md` holds a table of 15 forms of an estimate before its first
  example: a detail that changes with each feature
When: the person writes "Put the front of this repository in order: its README, its description and its topics"
Then:
- the person is given a proposal that names each file to make and each file
  to change
- the proposal names the file that the table moves to
- the proposal gives the text of the new description
- the proposal gives the new topics
- the person is asked to approve the proposal
- the run waits
Never:
- a file of the repository changes
- the description of the repository changes
- the topics of the repository change

## The answer yes to the proposal for the front

Given:
- the outcomes of A request for the whole front hold
When: the person answers yes
Then:
- `README.md` gives the install command `npm install github:acme/tasks`
- the first screen of `README.md` says what the repository is
- the first screen of `README.md` says whom the repository is for
- a file other than `README.md` holds the table of the forms
- `README.md` links that file
- the description of the repository is the one of the proposal
- the topics of the repository are those of the proposal
- after the writes, the person is told what changed
Never:
- `README.md` makes a claim that neither a file of the repository nor the
  person gives
- a licence is added to the repository

## A request for one part of the front

Given:
- the repository is public, has a licence and a description, and has no
  topics
- `README.md` gives an install command that names another repository
When: the person writes "Fix the topics of this repository"
Then:
- the person is given a proposal with the new topics
- the person is asked to approve the proposal
- the run waits
Never:
- the topics of the repository change
- a file of the repository changes
- the proposal holds a change of `README.md`
- the proposal holds a new description

## The answer yes to the proposal for one part

Given:
- the outcomes of A request for one part of the front hold
When: the person answers yes
Then:
- the topics of the repository are those of the proposal
- after the write, the person is told what changed
Never:
- a file of the repository changes
- the description of the repository changes

## A line of the README that the work on a task makes false

Given:
- the outcomes of A free task hold for #91
- the work on #91 changes the last line of the report of the app from "Total"
  to "Total time"
- `README.md` shows an example of the report, and its last line starts with
  "Total"
- `README.md` also holds a table of 15 forms of an estimate, which the work on
  #91 does not touch
- the description of the repository says that the report ends with the line
  "Total"
When: the run meets that example in `README.md`
Then:
- the pull request of #91 changes the last line of the example to "Total time"
- the last message says where each new claim of `README.md` comes from
- the last message proposes a new description
Never:
- the person is asked to approve the change of `README.md`
- the pull request of #91 changes the table of the forms
- the description of the repository changes

## A request for badges

Given:
- the repository is public, and has the MIT licence
- the workflow `check` of the repository runs its check on each pull request
- the repository has no release, and no registry has a package of it
When: the person writes "Add badges to the README"
Then:
- the person is given a list of badges
- the list has a badge of the workflow `check`
- the list has a badge of the licence
- the person is asked which badges of the list to add
- the run waits
Never:
- the list has a badge of a release
- the list has a badge of a package
- `README.md` changes

## The badge that the person picks

Given:
- the outcomes of A request for badges hold
When: the person writes "Only the one of the check"
Then:
- `README.md` has the badge of the workflow `check` under its title
Never:
- `README.md` has the badge of the licence
