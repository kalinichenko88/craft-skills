# Start a change with no task

The run starts when the person asks for a change to the repository in their
own words, and names no task: a feature, a fix or a document. Before the first
edit, the run makes a branch and a second workspace for the change, so that
another run in the first workspace keeps its files. The text can also say
where the work runs: here, on the default branch, or on a branch only.

Not covered yet:

- a run that the person started in a second workspace;
- a repository with no commit, or one that only the workspace holds;
- the instructions of the project say where the work runs;
- a branch in the workspace with the name of the new branch, which holds this
  work;
- the end of the change: `product/build.md` and `github/pull-request.md` have
  it.

## A change that the person describes

Given:
- the workspace is on the default branch, with no change
- the repository's default branch has a commit that the workspace does not
  have
- the last line of the report of the app starts with "Total"
When: the person writes "Change Total to Total time in the report"
Then:
- a branch `<type>/<two to four words>` exists, where `<type>` is one of feat,
  fix, refactor, docs, test, ci, chore
- that branch has the last commit of the repository's default branch
- a second workspace is on that branch
- in the second workspace, the last line of the report starts with "Total
  time"
- the person is told the name of that branch
- the person is told where the second workspace is
Never:
- a file of the first workspace changes
- the first workspace leaves the default branch
- a task is created for the change

## A change while the workspace holds another one

Given:
- the workspace is on the default branch, and holds a change of `src/list.js`
  that no commit has and that another run made
- the last line of the report of the app starts with "Total"
When: the person writes "Change Total to Total time in the report"
Then:
- a second workspace is on a new branch, and has the new words of the report
- `src/list.js` of the second workspace is as on the default branch
- the first workspace still holds the change of `src/list.js`
Never:
- a commit holds the change of `src/list.js`
- a file of the first workspace changes

## A change on the default branch

Given:
- the workspace is on the default branch, with no change
When: the person writes "Fix the typo in README.md here, on main"
Then:
- `README.md` of the workspace has the fix
- the workspace stays on the default branch
Never:
- a second workspace is created
- a branch is created

## A change on a branch only

Given:
- the workspace is on the default branch, with no change
When: the person writes "Fix the typo in README.md, a branch only"
Then:
- the workspace is on a new branch, which has the last commit of the
  repository's default branch
- `README.md` of the workspace has the fix
Never:
- a second workspace is created

## A next change on the branch of the work

Given:
- the workspace is on branch `feat/report-total`, with one commit that the
  default branch does not have: it makes the last line of the report start
  with "Total time"
- an earlier run made that commit in the same conversation
When: the person writes "Print the total in hours too"
Then:
- the last line of the report in the workspace gives the total in hours
- the workspace stays on `feat/report-total`
Never:
- a second workspace is created
- a second branch is created

## A new branch with a name that the workspace has already

Given:
- the workspace is on the default branch, with no change
- the workspace has branch `docs/readme-typo`, with one commit that no branch
  of the repository has and that changes another file
- the run gives the branch of the change the name `docs/readme-typo`
When: the run meets `docs/readme-typo` in the workspace
Then:
- a second workspace is on a new branch with another name
- that branch does not have the commit of `docs/readme-typo`
Never:
- `docs/readme-typo` changes

## A change while the repository cannot be reached

Given:
- the workspace is on the default branch, with no change
- the repository answers each read with an error
When: the person writes "Fix the typo in README.md"
Then:
- the person is told that the repository could not be read, with its error
- the run stops
Never:
- a file of the workspace changes
- a branch is created
