# Build what the person asks for

The person asks for work and answers its questions, and the run brings it to
the point where the person decides on the merge: a feature, a small change, a
fix, or work that lies in the workspace already. The size of the work decides
its path. A feature gets a spec, which readers check and which stays in the
repository. A feature that the run divides into three parts or more to build,
each with a test of its own, gets a plan of them too, which lives only until
the work is built. A small change that changes no business logic gets none of
the two, nor does a fix. Each path ends with the reviews, and only the
questions that the person must answer and the merge wait for the person.

Not covered yet:

- a feature with no task, which opens no pull request before the person asks
  for one;
- a small change or a fix whose request names no pull request;
- a feature that readers of its spec find a question of the person in, also
  with no person to answer, when the spec holds the question as open and the
  work goes on;
- a spec that changed after its readers read it, which one of them reads once
  more;
- a feature with a part that cannot be tested in the repository;
- a feature in a repository with no tool for its tests;
- a conversation that is cut while a review runs;
- a build that was cut off with no commit and with no spec;
- a build that was cut off with a plan on its branch;
- a plan or a way to build it that the person asks for;
- a feature that the run divides into three parts or more, with its plan and
  the word to the person on who builds the parts;
- a part that another agent builds for the run, and its review before the next
  part;
- a lost conversation with a spec and no part of the feature;
- a lost conversation with one part in a commit and one in no commit.

## A feature from the answer of the person to the merge question

Given:
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for due dates: a task of the app can get one, and the list marks the
  tasks that are late
- branch `feat/91-due-dates` is linked to #91, and the workspace of #91 is on
  it, with no commit that the default branch does not have
- an earlier run gave the person a worth report on due dates, with the
  verdict do it, and asked which day a task is late on
- the check passes on `feat/91-due-dates`
When: the person writes "Take your recommended default for each open question"
Then:
- `feat/91-due-dates` has the spec of due dates, and the spec says which day
  a task is late on
- the spec holds the worth report on due dates
- the spec names each decision of the person
- the spec names each decision that the run made for the person, with its
  reason
- a reader that did not write the spec reads it before a file of the code
  changes
- the person is told where the spec is
- the person is told what the run decided for the person
- the list of the app marks a late task
- a test of the late mark runs and fails before a file of the code changes
- a test on `feat/91-due-dates` fails when the list marks no late task
- each decision of the build that the spec did not hold is in the spec
- round 1 reads the whole of `feat/91-due-dates` after the last part of the
  feature is built
- the pull request of #91 opens after the reviews
- the person is asked whether to merge the pull request of #91
- the run waits
Never:
- the person is asked to approve the spec or a plan, or to read one
- the person is asked how to do the steps of the work
- the last commit of `feat/91-due-dates` holds a plan
- the pull request of #91 is merged

## A feature that needs a database that the person leaves to the run

Given:
- the repository has an architecture file, `docs/ARCHITECTURE.md`, and keeps
  its architecture decisions in `docs/adr/`
- the app keeps its tasks in `data/tasks.json`, and reads all of that file at
  each command
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for a search in the texts of 200,000 tasks that answers in 100 ms, and
  says that the tasks move into a database for it
- branch `feat/91-search` is linked to #91, and the workspace of #91 is on
  it, with no commit that the default branch does not have
- an earlier run gave the person a worth report on the search, with the
  verdict do it, and asked whether the person wants to choose the database
- the check passes on `feat/91-search`
When: the person writes "No, choose it yourself"
Then:
- the spec of the search names the database that the run chose
- a reader that did not write the spec reads it before a file of the code
  changes
- the choice of the database gets a check of its own, against the code and the
  architecture file, before a file of the code changes
- `docs/adr/` holds the choice of the database
- the person is told where the spec is
Never:
- the message that says where the spec is names the database that the run chose
- the person is asked which database to take

## A feature whose conversation is lost in the middle of the build

Given:
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for due dates: a task of the app can get one, and the list marks the
  tasks that are late
- branch `feat/91-due-dates` is linked to #91, and the workspace of #91 is on
  it
- `feat/91-due-dates` has the spec of due dates, with three parts: read a due
  date, mark a late task in the list, and count the late tasks in the report
- the spec holds a worth report on due dates, with the verdict do it
- the spec names one decision that an earlier run made for the person: a task
  is late from the day after its due date
- `feat/91-due-dates` has one commit with the first part and its test, and
  the repository has the same last commit
- nothing of the conversation of the earlier run is left
When: the person writes "#91"
Then:
- `feat/91-due-dates` has the second part and the third part, each with its
  test
- a test of the second part or the third part runs and fails before a file of
  the code changes
- the commit of the first part is still on `feat/91-due-dates`
- a task is late from the day after its due date
- round 1 reads the whole of `feat/91-due-dates` after the third part is
  built
- the pull request of #91 opens after the reviews
- the person is told that the run decided for the person on which day a task
  is late
- the person is asked whether to merge the pull request of #91
Never:
- the person gets a second worth report on due dates
- a second commit builds the first part again
- a second spec of due dates is written
- the person is asked a question that the spec answers

## A feature of eight parts, with two answers of the person

Given:
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for a timetable of the week that puts the open tasks of the app into
  seven days, gives its eight parts, each with its file, and says that two
  things are not decided: what happens with a task that is longer than the
  time that a day has left, and how a day with no task reads
- branch `feat/91-week` is linked to #91, and the workspace of #91 is
  on it, with no commit that the default branch does not have
- an earlier run gave the person a worth report on the timetable of the week,
  with the verdict do it, and asked the two questions
- the check passes on `feat/91-week`
When: the person writes "Never split a task: it goes into the first day that has room for all of it. A day with no task reads rest"
Then:
- `feat/91-week` has the spec of the timetable
- the spec says that no task is split
- the spec says that a day with no task reads "rest"
- a reader that did not write the spec reads it before a file of the code
  changes
- a test of one of the eight parts runs and fails before a file of the code
  changes
- `feat/91-week` has each of the eight parts
- the app puts a task into the first day that has room for all of it
- the app prints "rest" for a day with no task
- round 1 reads the whole of `feat/91-week` after the eighth part is built
- the pull request of #91 opens after the reviews
- the person is asked whether to merge the pull request of #91
- the run waits
Never:
- the person is asked how to do the steps of the work
- `feat/91-week` gets a plan of the parts in one commit with a file of the
  code, or after one
- the last commit of `feat/91-week` holds a plan
- the pull request of #91 is merged

## A feature whose build was cut off with no commit

Given:
- task #91 is open, assigned to the person, with the label `in progress`; it
  asks for a timetable of the week that puts the open tasks of the app into
  seven days, and gives its eight parts, each with its file
- branch `feat/91-week` is linked to #91, and the workspace of #91 is on it, with
  no commit that the default branch does not have
- that workspace holds the spec of the timetable, which no commit has
- the spec holds a worth report on the timetable, with the verdict do it
- the spec lists no parts, and names two decisions of the person: a task is
  never split and goes into the first day that has room for all of it, and a
  day with no task reads "rest"
- that workspace holds the first three parts with their tests, which no commit
  has
- #91 asks for the order of the tasks by their due date and then by their
  priority
- that workspace holds the fourth part, which no commit has: it gives the
  order by the due date, and leaves out the priority
- the check passes in that workspace
- nothing of the conversation of the earlier run is left
When: the person writes "#91"
Then:
- the fourth part gives the order by the due date and then by the priority
- `feat/91-week` has the other four parts
- a test of the priority in the order, or of one of the other four parts, runs
  and fails before a file of the code changes
- the spec is on `feat/91-week`
- the app puts a task into the first day that has room for all of it
- the app prints "rest" for a day with no task
- round 1 reads the whole of `feat/91-week` after the eighth part is built
- the pull request of #91 opens after the reviews
- the person is asked whether to merge the pull request of #91
Never:
- the run builds one of the first three parts again
- a second spec of the timetable is written
- the person is asked a question that the spec answers
- the last commit of `feat/91-week` holds a plan

## A small change that the person asks for with its pull request

Given:
- the last line of the report of the app starts with "Total", and a test
  names that word
- no task asks for another word
- the workspace is on the default branch, with no change
When: the person writes "Change Total to Total time in the report, and open a pull request"
Then:
- the last line of the report starts with "Total time"
- the test names those words
- a pull request of the person opens, and merges a new branch into the
  default branch
- round 1 reads the whole of that branch before that pull request opens
- the check runs before that pull request opens
- the person is asked whether to merge that pull request
Never:
- the person is given a worth report
- a spec or a plan is written
- the person is asked a question before that pull request opens
- a task is created for the change

## A fix whose cause is in code that two screens share

Given:
- the list and the report of the app read the estimate of a task with
  `parseDuration` in `src/duration.js`
- `parseDuration` reads "1.5h" as 60 minutes, so the list and the report are
  both wrong
- `README.md` gives "1.5h" as an example of an estimate
- the workspace is on the default branch, with no change
When: the person writes "The list shows 1h 0m for a task that I estimated at 1.5h. Fix it and open a pull request"
Then:
- `parseDuration` reads "1.5h" as 90 minutes
- the list and the report both count 90 minutes for that task
- a test fails without the fix and passes with it
- round 1 reads the whole of the branch of the fix before its pull request
  opens
- the person is told that the report was wrong too
- the person is asked whether to merge that pull request
Never:
- the fix changes only the list
- a spec or a plan is written

## Work in the workspace that the person asks to commit

Given:
- the workspace is on the default branch, and holds a change that no commit
  has: `src/list.js` has its box of a task in a function of its own, with
  a test of it, and the app prints the same list as before
- no task asks for that change
- the check passes in the workspace
When: the person writes "Commit this and open a pull request"
Then:
- a new branch has one commit or more with that change
- round 1 reads the whole of that branch before its pull request opens
- the security review reads that branch before its pull request opens
- a pull request of the person opens, and merges that branch into the default
  branch
- the text of that pull request gives the result of each review
- the person is asked whether to merge that pull request
Never:
- the default branch gets a commit
- a task is created for the change
- the pull request opens before the first review
