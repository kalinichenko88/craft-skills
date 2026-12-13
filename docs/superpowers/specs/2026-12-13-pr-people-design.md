# The reviewer and the assignee of someone else's pull request — design

Date: 2026-12-13. Status: approved by the person on 2026-12-13.

When the agent reviews or merges a pull request that someone else opened,
GitHub shows no trace of the person on it. A script of `craft:github` puts
the person among its reviewers, and at the merge assigns its author when
nobody is assigned.

**Problem:** In a private repository of a team, the person merged 9 pull
requests of a teammate in one day: none had an assignee, and 6 of the 9 did
not show the person among the reviewers. The tracker does not say who
reviewed a pull request, or whose it is.
**Touches:** `skills/github/merge.md:19` the checks before `gh pr merge`;
`skills/github/SKILL.md:19` the *Merging* row; `skills/github/SKILL.md:73`
`--assignee @me` on a pull request that the agent opens;
`skills/review-loop/SKILL.md:82` *Worth first*, which treats someone else's
pull request apart; `skills/product/SKILL.md:52` the definition of someone
else's work: a pull request whose author is not the account that `gh` is
logged in as; `skills/github/scripts/keep-open.sh` the shape of a script
that writes to a pull request, with `DRY_RUN`; `tests/github_harness.sh` the
fake `gh` of the github tests.

## The worth of the task

The report of `craft:product`, merged from its two readers, Fable and Codex,
on 2026-12-13. They did not see the conversation.

**Verdict:** do it another way: a script, not prose in the text of a skill.
**Why:**
- The gap is real in a team repository: 9 of 9 pull requests of a teammate
  that the person merged on 2026-12-13 had no assignee; 6 of 9 had no trace
  of the person among the reviewers, 2 of 9 kept a request that the person
  never answered, and 1 of 9 had the person's approval. The person's own 52
  merged pull requests there are all assigned to the person.
- The step has one correct result and four conditions: someone else's pull
  request, an author that is a bot, no assignee, the person already among
  the reviewers. ADR 0009, step 4, sends such a step to a script.
- `skills/github/merge.md` is 9,985 characters, against its target of
  10,000.
- `gh pr edit --add-reviewer` also "re-requests" a reviewer (`gh` 2.107.0
  help): the check reads both `reviewRequests` and `latestReviews`, or a
  review that the person sent becomes a pending request again.
- A request needs write access to the repository (GitHub Docs); a refusal
  stops neither the review nor the merge.
**Rests on:** a pending request of the person counts as being among the
reviewers; the agent sends no review of its own. Cheapest test: the
scenarios below.
**Touches decisions:** `skills/github/SKILL.md:73`: `--assignee @me` holds
for a pull request that the agent opens; on someone else's pull request,
the owner is its author. ADR 0014: the steps of a call are a house choice of
the person, so this spec is their source, and the README of the github skill
names it.
**Readers disagree:** Codex: `do it`, with no condition on the form.
Fable: `do it another way`, a script with the three conditions: a bot, a
review already sent, a refusal for want of rights. Fable counted only the
person's own repositories, where 15 of 17 pull requests of other authors
are bumps of a bot; the team repository above was not in its count.
**Sources:** [Requesting a pull request review](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-work-with-pull-requests/requesting-a-pull-request-review),
[REST API: review requests](https://docs.github.com/en/rest/pulls/review-requests),
[gh pr edit](https://cli.github.com/manual/gh_pr_edit).

## Facts measured

On 2026-12-13, with `gh` 2.107.0, on a pull request of dependabot in a
sandbox repository of the person (the change was undone):

- `gh pr edit <PR> --add-reviewer <own login>` succeeds on a pull request
  that someone else opened, and `reviewRequests` then lists the login. `gh`
  takes `@me` for assignees, not for reviewers: the login comes from
  `gh api user --jq .login`.
- `gh pr edit <PR> --add-assignee 'dependabot[bot]'` fails with "GraphQL:
  Bot does not have access to the repository. (replaceActorsForAssignable)".
  `gh pr view --json author` gives `{"is_bot":true,"login":"app/dependabot"}`.

## The design

**Intent.** The tracker of a team says who reviewed someone else's pull
request and whose it is, with no step that the person has to remember.

**Goals.**

- A review of someone else's pull request puts the person among its
  reviewers, when the person is not there yet.
- Before the merge of someone else's pull request, the same; and when
  nobody is assigned, its author is assigned.

**Non-goals.** No review or approval is sent in the person's name. No issue
that the pull request closes is assigned. Nothing runs on the person's own
pull request, which `--assignee @me` already covers. No setting of the
repository, as `CODEOWNERS` or an action.

**Anti-goals.** A review that the person sent becomes a pending request
again. A refusal of GitHub stops a review or a merge.

**Approaches**, as the person chose on 2026-12-13:

1. Chosen: a script `skills/github/scripts/pr-people.sh <pr> [merge]` with
   its test on the fake `gh`, run by one line in `merge.md` and one in
   `review-loop`. The four conditions live in code that a test checks.
2. Prose only, two paragraphs with the `gh` commands in `merge.md` and
   `review-loop`: cheaper now, but the conditions become sentences about
   cases, and `merge.md` passes its target.
3. A setting of each repository, as an action that assigns the author when a
   pull request opens: no change to craft, but a decision of the team, and
   no trace of a review that the person does locally.

**The script.** `pr-people.sh <pr> [merge]`, where `<pr>` is a number or a
URL, in the shape of `keep-open.sh`:

1. Read the person's login with `gh api user --jq .login`, and the pull
   request with one `gh pr view <pr> --json author,assignees,reviewRequests,latestReviews`.
2. The author is the person: print that the pull request is the person's
   own, and stop with 0.
3. The person is in neither `reviewRequests` nor the authors of
   `latestReviews`: add `--add-reviewer <login>`.
4. With `merge`, `assignees` empty and the author no bot: add
   `--add-assignee <author>`. An author that is a bot: print that it gets
   no assignee.
5. No flag: print that nothing is to do. Else one `gh pr edit <pr>` with the
   flags, and print what it added. `DRY_RUN=1` prints the command and runs
   none. A failure of `gh` exits non-zero with its error.

**The text.**

- `merge.md`: before *The checks come first*, one line runs
  `pr-people.sh <PR> merge`; its failure stops no merge, and the person
  gets its error.
- `review-loop/SKILL.md`: where the review of someone else's pull request
  starts, one line runs `pr-people.sh <PR>`, with the same word on a
  failure.
- `skills/github/SKILL.md`: the *Merging* row names the script.
- `skills/github/README.md`: *What you get* says it, *How it works* names
  the script, and a list of the person's choices names this spec as their
  source (ADR 0014).
- `skills/review-loop/README.md`: the review of someone else's pull request
  says it.
- `tests/text_size.txt`: the new size of each changed text.

**The scenarios.** `scenarios/github/pull-request.md` gets the merge of
someone else's pull request with no assignee, and
`scenarios/review-loop/review.md` the review of someone else's pull request.
The cases of a review already sent and a refusal are inputs of the script:
they are cases of its test, with no prose (ADR 0009, step 5). The case of a
bot is one too, and it also gets a scenario: the first paragraph of
`pull-request.md` names its outcome, and `TERMS.md` gets the term bot.

**Calls made after the builder check** (Fable and Codex, 2026-12-13), for the
person to check:

- `gh pr view` gives at most 100 entries of `latestReviews`, one for each
  reviewer. The script makes no second read: a pull request with 100 other
  reviewers is not real use.
- The line in `merge.md` takes it past its target of 10,000 characters. The
  target fails no check: the new size goes into `tests/text_size.txt`, with
  no cut elsewhere in `merge.md`.
- The scenarios start from the person's words, as
  `scenarios/product/worth.md` does: "merge pull request #96" and "review
  pull request #96". Their Then and Never name only the reviewers and the
  assignee. The intro of `scenarios/github/pull-request.md` and its row in
  `scenarios/README.md` widen to a pull request of another person.

**Left to the builder.** The words of each printed line; where exactly the
line goes in `review-loop/SKILL.md`; the shape of the fixture of `gh pr
view`, from a recorded payload of a public repository.
