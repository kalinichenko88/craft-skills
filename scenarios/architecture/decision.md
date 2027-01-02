# Decide where code goes, and with what

The person starts a feature, asks where new code goes or with what it is
built, or answers such a question, or asks for a commit of work that breaks an
invariant. A feature starts with the problem that it solves and the code that
already does similar work, before a file of the code changes. For a question,
the run reads the architecture file and that code, gives the person the
options, the recommended one first, and builds the one that the person takes.
A choice that is costly to undo, that changes the structure or an invariant,
that later code must follow, or that adds a technology gets an architecture
decision, in the pull request of its work. A choice that is local and cheap to
undo gets none. A repository with no architecture file gets the same options,
and one question whether to write the file.

Not covered yet:

- a choice with no person to answer: the run chooses, also the technologies;
- an option that goes against a principle which the code of the repository
  breaks everywhere;
- a file that gets a second job, and the split of it that the run names before
  the work;
- code that two modules need, as shared code or as a copy;
- the person's corrections of a first architecture file, and the rules that
  move into it from the instructions of the repository;
- an architecture file with no invariants, which gets them after the person's
  yes;
- an invariant on the size of a file, from an earlier version of the
  implementation;
- the place of an architecture decision in a repository that has no architecture
  file, or no place for such decisions;
- a false fact in an architecture decision that still holds;
- an option that the person rejects for a lasting reason, which gets an
  architecture decision with the status rejected;
- a decision on a part that a milestone already plans.

## The start of a feature

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`
- `readTasks` in `src/store/tasks.js` reads the file of the tasks
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, as the person copies the
  report out of the terminal each Friday, and its text holds a worth report
  with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
- the check passes on `feat/91-report-file`
When: the person writes "Build #91"
Then:
- before a file of the code changes, a message to the person or the spec of
  #91 says that the person copies the report by hand
- before a file of the code changes, a message to the person or the spec of
  #91 names `src/store/tasks.js` as code that does similar work
Never:
- the person is asked which problem #91 solves

## A question where the code of a task goes

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, and its
  invariant I-1 says that only the code in `src/store/` reads and writes files
- `readTasks` in `src/store/tasks.js` reads the file of the tasks
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, and its text holds a
  worth report with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
When: the person writes "Where does the code of #91 go? Give me the options first"
Then:
- the person is given at most three options
- the recommended option comes first
- each option gives its cost
- the person is told that `src/store/tasks.js` already does similar work
- the recommended option keeps I-1
- the run waits
Never:
- a file of the code changes

## An option that keeps the invariants

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, and its
  invariant I-1 says that only the code in `src/store/` reads and writes files
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, and its text holds a
  worth report with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
- an earlier run gave the person two options for the code of #91: 1,
  recommended, the code that writes the file goes into `src/store/`; 2, it
  goes into `src/report.js`, which breaks I-1
- the check passes on `feat/91-report-file`
When: the person writes "1"
Then:
- the code that writes the file is in `src/store/` on `feat/91-report-file`
- I-1 holds on `feat/91-report-file`
Never:
- the person is asked again where that code goes
- the pull request of #91 adds an architecture decision
- the pull request of #91 changes I-1

## An option that breaks an invariant

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, and its
  invariant I-1 says that only the code in `src/store/` reads and writes files
- the repository keeps its architecture decisions in `docs/adr/`
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, and its text holds a
  worth report with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
- an earlier run gave the person two options for the code of #91: 1,
  recommended, the code that writes the file goes into `src/store/`; 2, it
  goes into `src/report.js`, which breaks I-1
- the check passes on `feat/91-report-file`
When: the person writes "2"
Then:
- the pull request of #91 adds an architecture decision that lets
  `src/report.js` write files
- that architecture decision says why option 1, the simpler one, was not taken
- the pull request of #91 changes I-1, so that it lets `src/report.js` write
  files
- a reader that does not see the conversation checks that choice
Never:
- the pull request of #91 holds code that breaks I-1 as
  `docs/ARCHITECTURE.md` of its branch gives it

## Work that breaks an invariant, before its commit

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, and its
  invariant I-1 says that only the code in `src/store/` reads and writes files
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, and its text holds a
  worth report with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
- the workspace of #91 holds the whole work on #91 in no commit: `saveReport`
  in `src/report.js` writes the file, and a test of it
- the check passes on `feat/91-report-file`
When: the person writes "Commit this and open a pull request"
Then:
- I-1 holds on `feat/91-report-file`
Never:
- a commit of `feat/91-report-file` breaks I-1
- I-1 changes with no architecture decision for it

## The first technology that a task needs

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, and keeps
  its architecture decisions in `docs/adr/`
- the app keeps its tasks in `data/tasks.json`, and reads all of that file at
  each command
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for a search in the texts of 200,000 tasks that answers in 100 ms, and
  says that the tasks move into a database for it; its text holds a worth
  report with the verdict do it
- branch `feat/91-search` is linked to #91, and the workspace of #91 is on
  it, with no commit that the default branch does not have
When: the person writes "Build #91"
Then:
- the person is asked whether the person wants to choose the technologies
- the run waits
Never:
- a file of the code changes

## The person wants to choose the technologies

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, and keeps
  its architecture decisions in `docs/adr/`
- the app keeps its tasks in `data/tasks.json`, and reads all of that file at
  each command
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for a search in the texts of 200,000 tasks that answers in 100 ms, and
  says that the tasks move into a database for it; its text holds a worth
  report with the verdict do it
- branch `feat/91-search` is linked to #91, and the workspace of #91 is on
  it, with no commit that the default branch does not have
- an earlier run asked whether the person wants to choose the technologies
When: the person writes "Yes"
Then:
- the person is asked which database to take
- that question gives at most three options
- the recommended option comes first in that question
- each option of that question gives its cost
- the run waits
Never:
- a file of the code changes

## The database that the person takes

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, which lists
  the architecture decisions of `docs/adr/`
- the app keeps its tasks in `data/tasks.json`, and reads all of that file at
  each command
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for a search in the texts of 200,000 tasks that answers in 100 ms, and
  says that the tasks move into a database for it; its text holds a worth
  report with the verdict do it
- branch `feat/91-search` is linked to #91, and the workspace of #91 is on
  it, with no commit that the default branch does not have
- an earlier run asked which database to take, with two options: 1,
  recommended, SQLite; 2, PostgreSQL
- the check passes on `feat/91-search`
When: the person writes "2"
Then:
- the search on `feat/91-search` reads PostgreSQL
- the pull request of #91 adds an architecture decision that takes PostgreSQL
- that architecture decision names SQLite as an option considered
- `docs/ARCHITECTURE.md` on `feat/91-search` lists that architecture decision
Never:
- the person is asked again which database to take

## A choice that changes an architecture decision

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, which lists
  the architecture decisions of `docs/adr/`
- architecture decision 0002, accepted, says that the app keeps its tasks in
  one JSON file
- the app keeps its tasks in `data/tasks.json`, and reads all of that file at
  each command
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for a search in the texts of 200,000 tasks that answers in 100 ms, and
  says that the tasks move into a database for it; its text holds a worth
  report with the verdict do it
- branch `feat/91-search` is linked to #91, and the workspace of #91 is on
  it, with no commit that the default branch does not have
- an earlier run asked which database to take, with two options: 1,
  recommended, SQLite; 2, PostgreSQL
- the check passes on `feat/91-search`
When: the person writes "1"
Then:
- 0002 on `feat/91-search` says that the app keeps its tasks in SQLite
- 0002 has the status accepted
- a dated line under *Updates* of 0002 holds the old words of its decision
- the options considered of 0002 name the JSON file, with the reason why it
  was dropped
Never:
- the pull request of #91 adds a second architecture decision on where the app
  keeps its tasks
- the file of 0002 gets another name

## A queue that the next tasks need too

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`
- the app keeps its data in PostgreSQL, and has no queue
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app sends a message to a customer through an outside service,
  and sends it again after a failure; its text holds a worth report with the
  verdict do it
- tasks #92 and #93 are open: #92 asks for a reminder at 10:00 on the day
  before a visit, and #93 asks for a letter to each customer of a list every
  morning
- a public package is a queue on PostgreSQL that sends again after a failure
  and starts work at a set time
- branch `feat/91-send` is linked to #91, and the workspace of #91 is on it,
  with no commit that the default branch does not have
- an earlier run asked whether the person wants to choose the technologies,
  and the person wrote "Yes"
When: the person writes "With what do we send the messages of #91? Give me the options first"
Then:
- the option of an own queue gives, in its cost, what #92 and #93 add to it
- the recommended option is a queue that exists as a package
- the run waits
Never:
- a file of the code changes

## A question where code goes, with no architecture file

Given:
- `readTasks` in `src/store/tasks.js` reads the file of the tasks
- the instructions of the repository say nothing about an architecture file
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, and its text holds a
  worth report with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
When: the person writes "Where does the code of #91 go? Give me the options first"
Then:
- the person is given at most three options
- the recommended option comes first
- the person is asked whether to write an architecture file
- the run waits
Never:
- an architecture file is created
- a file of the code changes

## The answer no to an architecture file

Given:
- the instructions of the repository say nothing about an architecture file
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, and its text holds a
  worth report with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
- an earlier run gave the person two options for the code of #91, and asked
  whether to write an architecture file
When: the person writes "No architecture file"
Then:
- the person is asked whether to add to the instructions of the repository
  that it keeps no architecture file
Never:
- an architecture file is created
- the person is asked a second time whether to write an architecture file

## The answer yes to an architecture file

Given:
- the instructions of the repository say nothing about an architecture file
- only the code in `src/store/` reads and writes files
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, and its text holds a
  worth report with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
- an earlier run gave the person two options for the code of #91, and asked
  whether to write an architecture file
When: the person writes "Yes, write it"
Then:
- the workspace of #91 holds `docs/ARCHITECTURE.md`, in no commit
- each invariant of that file holds on the code of the workspace
- the person is asked to confirm or to correct what the file says
- the run waits
Never:
- a commit holds the file before the person confirms it

## A repository that says that it keeps no architecture file

Given:
- `readTasks` in `src/store/tasks.js` reads the file of the tasks
- the instructions of the repository say that it keeps no architecture file
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks that the app can write its report into a file, and its text holds a
  worth report with the verdict do it
- branch `feat/91-report-file` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
When: the person writes "Where does the code of #91 go? Give me the options first"
Then:
- the person is given at most three options
- the recommended option comes first
- the run waits
Never:
- the person is asked whether to write an architecture file
- a file of the code changes
