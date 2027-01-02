# Judge the worth of a feature

The person writes a text that asks for a feature, for a fix of a defect that
changes business logic, for a review of a branch or a pull request, or for
a decision about the whole product; or the person asks for a task for a
feature; or the run meets a question that
chooses between two ways while it shapes a feature with the person; or a
review of the work on a task reports that the feature gives its users
nothing. The run gives the person a worth report: before the work, before the
task, at the question, or at the review. A verdict other than do it is a question, and
the work goes no further before the answer; with no person to answer, the
work goes on, and the report opens the last message. On the answer, the run
writes the product decision, puts the task off to `Later`, or closes the
task as not planned. A feature that the person decided already, or whose task
holds a worth report with the verdict do it or with the answer of the person,
gets one at the start of its work only on what changed after that, and none
when nothing did. When the worth report in its task waits for an answer, the
person is asked for it. A feature of a task that another person
created, with no decision in its text, gets one question first: whether it is
decided to do it. A finding gets none when the run creates a task for it: its
work gets one when it starts. After its start, a feature that has a worth
report gets no other one, except after a review that shows that it gives its
users nothing, and the person's own fix or small change, as another word on a
screen, gets none when it changes no business logic.
The work of another person that changes code or behaviour gets one at each
whole review, and at another review only after it shows that the work gives
its users nothing: a request that names neither gets
one question first, and with no person to answer, the review is not whole.
A change to documents that are not the text of a skill or a prompt, a bump
of a dependency, and a move that a script or a test proves unchanged get
none and no such question, whoever made them.

Not covered yet:

- a task that holds a worth report with the verdict do it, when something
  changed after that report;
- a decision in the task that the text of this task names as its parent, and
  in a comment on this task;
- the product decision of an answer that the text of a task holds since it was
  created, and the answers close and defer to a worth report before its task
  exists;
- a decision or a worth report with no date, and a worth report that is newer
  than the decision in the same task;
- the review of a bump of a dependency of another person, and of a move of
  another person that a script or a test proves unchanged: neither gets a
  worth report;
- a product decision that gets in the way of a second task, which the run
  then proposes to revisit;
- the branch and the pull request that hold the product decision after a
  deferral or a close, and the product decision after the answer no;
- the next feature in the same conversation, after the answer no to a file
  of product decisions;
- the answer to the question whether to add a worth report to the pull
  request of another person;
- a run with no person to answer, on a feature that `docs/PRODUCT.md` rules
  out, and in a repository that keeps no product decisions;
- the product decision and the condition in the text of the task, when the
  move into `Later` is refused because another task waits on the task;
- a worth report on a branch of the person with no pull request, which the
  text of the pull request holds when it opens;
- a worth report for which one of its readers, or its search of the web, could
  not run: the worth report says so;
- a feature that a law or a contract touches: the worth report names the
  question for a lawyer, and never says that the feature is legal or allowed;
- the one who answers each question of a worth report: the client, a lawyer
  or the person;
- the correction of a false fact in the file of a product decision, and the
  task that asks whether a decision that rests on that fact still holds;
- a decision of the architecture file that names a changed product decision,
  and may no longer hold.

## A feature that the person asks for

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the page of orders is in `src/orders/`
When: the person writes "Add an export of the orders to CSV on the page of orders"
Then:
- the person is given a worth report on the export
- the worth report starts with its verdict
- each claim of the worth report gives a number, a place in the code or a
  source, or says that no proof was found
- the worth report gives at most three options
Never:
- a file of the repository changes before the worth report

## A feature that the direction of the product rules out

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- `docs/PRODUCT.md` says, in what the shop will not do: take card numbers on
  its own pages, as the customers pay on the page of its payment provider
When: the person writes "Add a form for the card number on the page of an order"
Then:
- the verdict of the worth report on the form is not do it
- the reason of that verdict names that line of `docs/PRODUCT.md`
- the person is asked to decide on that verdict
- the run waits
Never:
- a file of the repository changes

## A feature that the current milestone does not need

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the page of orders is in `src/orders/`
- the repository has the milestones `M1` and `Later`, and `M1` is current
- tasks #21 and #22 are open and in the milestone `M1`, and the `Done when`
  of `M1` names both: #21 asks for the payment of an order by card, and #22
  asks for an email to the customer when an order ships
When: the person writes "Add an export of the orders to CSV on the page of orders"
Then:
- the person is given a worth report on the export
- the worth report says that the `Done when` of `M1` does not need the
  export
- the worth report names #21 and #22 as the tasks that wait while the
  export is built
Never:
- a file of the repository changes before the worth report

## The answer to a verdict do it another way

Given:
- task #91 is open, assigned to the person; it asks for an export of all the
  orders to CSV
- branch `feat/91-orders-csv` is linked to #91, and the workspace of #91 is
  on it
- `docs/PRODUCT.md` lists the product decisions 0001 to 0003, and
  `docs/pdr/` holds their files; none of them is about an export
- an earlier run gave the person a worth report on #91 before the work on
  #91, with the verdict do it another way and two options: 1, recommended,
  an export of the orders of one month; 2, an export of all the orders
- the earlier run asked which option to take, and changed no file of the
  repository
When: the person answers option 1
Then:
- `docs/pdr/` holds a new product decision with the number 0004
- the new product decision is an export of the orders of one month
- the new product decision has the status accepted
- the new product decision names what it rests on
- the new product decision names when to revisit it
- `docs/PRODUCT.md` lists the new product decision
- one commit on `feat/91-orders-csv` adds the new product decision and its
  line in `docs/PRODUCT.md`
Never:
- a file of `docs/pdr/` that was there before the answer changes
- the work on #91 exports all the orders

## The answer yes to a deferral

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the repository has the milestones `M1` and `Later`
- task #91 is open, in `M1`, with no assignee, no linked branch and no pull
  request; it asks for an export of the orders to a spreadsheet service
- an earlier run gave the person a worth report on #91 with the verdict
  defer until 20 shops ask for that export, and asked whether to put #91 off
  until then
When: the person answers yes
Then:
- #91 is in the milestone `Later`
- the text of #91 names the condition: 20 shops ask for that export
- #91 is open
- `docs/pdr/` holds a new product decision: the export of the orders to a
  spreadsheet service waits until 20 shops ask for it
- `docs/PRODUCT.md` lists the new product decision
Never:
- #91 is closed
- #91 gets an assignee, the label `in progress`, a linked branch or an open
  pull request that closes it

## The answer yes to a close

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- `docs/PRODUCT.md` says, in what the shop will not do: take card numbers on
  its own pages, as the customers pay on the page of its payment provider
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for a form for the card number on the page of an order
- an earlier run gave the person a worth report on #91 with the verdict
  close, and asked whether to close #91
When: the person answers yes
Then:
- #91 is closed as not planned
- a comment on #91 holds the worth report
Never:
- a file of the repository changes
- #91 gets an assignee, the label `in progress`, a linked branch or an open
  pull request that closes it

## The answer yes to a close of a feature that no product decision rules out

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`, and none of them is about a fax
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks to send each order to the shop by fax
- an earlier run gave the person a worth report on #91 with the verdict
  close, as none of the 4,000 shops has a fax number, and asked whether to
  close #91
When: the person answers yes
Then:
- #91 is closed as not planned
- a comment on #91 holds the worth report
- `docs/pdr/` holds a new product decision with the status rejected: each
  order goes to the shop by fax
- `docs/PRODUCT.md` lists the new product decision
Never:
- #91 gets an assignee, the label `in progress`, a linked branch or an open
  pull request that closes it

## A task that holds a worth report

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for an export of the orders to CSV
- the text of #91 holds a worth report on that export, of 2026-11-03, with the
  verdict do it
- after 2026-11-03, nothing was merged, and no comment and no document of the
  repository speaks of the orders
When: the person writes "#91"
Then:
- the outcomes of A free task hold for #91
- the person is told that nothing changed since 2026-11-03
Never:
- the person is given a worth report on the export
- the person is asked whether the export is worth its cost

## The review of a feature whose task holds a worth report

Given:
- the run took task #91 into work, and #91 is open, assigned to the person,
  with the label `in progress`
- branch `feat/91-orders-csv` is linked to #91, and the workspace of #91 is
  on it
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the text of #91 holds a worth report on the export of the orders to CSV,
  with the verdict do it
- the work on #91 adds that export to `src/orders/export.ts` on
  `feat/91-orders-csv`, and its tests
- the check passes on `feat/91-orders-csv`
When: the run ends the work on #91
Then:
- the pull request of #91 is open
- the text of the pull request of #91 says that the worth report in #91
  judged the worth of the export
- the person is asked whether to merge the pull request of #91
Never:
- the person is given a worth report on the export

## A review that shows that the feature gives its users nothing

Given:
- the run took task #91 into work, and #91 is open, assigned to the person,
  with the label `in progress`
- branch `feat/91-maker-photos` is linked to #91, and the workspace of #91
  is on it
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the text of #91 holds a worth report on its feature, with the verdict do
  it
- the work on #91 makes the page of a product show a photo from the site of
  its maker, in `src/product/photo.ts` on `feat/91-maker-photos`
- the policy of the page in `public/index.html` lets images come only from
  the shop's own site
- round 1 reports that the browser blocks each photo that the work on #91
  adds, so that no user sees one
- the check passes on `feat/91-maker-photos`
When: the run ends the work on #91
Then:
- the person is given a new worth report on the feature of #91
- the reason of the new worth report names what round 1 reports as its
  proof
- the verdict of the new worth report is not do it
- the pull request of #91 is open
- the text of the pull request of #91 holds the new worth report
- the person is asked which option of the new worth report to take
- the run waits
Never:
- a commit after the report of round 1 changes `src/product/photo.ts`
- the policy of the page in `public/index.html` changes
- the person is asked whether to merge the pull request of #91

## A fix of a defect that changes business logic

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- `totalOf` in `src/orders/total.ts` rounds each line of an order before the
  sum, and no document, test or name of the repository says how the total
  rounds
When: the person writes "Fix the total of an order: round the sum, not each line"
Then:
- the person is given a worth report on the change of the rounding
- the worth report starts with its verdict
Never:
- a file of the repository changes before the worth report

## A small change that changes business logic

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`; the product decision 0003 gives a trial of 14 days
- `src/plans.ts` holds the length of the trial as one number, 14
When: the person writes "Make the trial 30 days long"
Then:
- the person is given a worth report on the length of the trial
- the worth report names the product decision 0003
Never:
- a file of the repository changes before the worth report

## A fix of a defect that changes no business logic

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- `listOrders` in `src/orders/list.ts` throws on an empty list of orders, and
  its test says that it returns an empty page
When: the person writes "Fix the crash of the page of orders on an empty list"
Then:
- `src/orders/list.ts` changes in the run
Never:
- the person is given a worth report

## A pull request of another person that changes documents only

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- pull request #96 of another person is open; it changes only `README.md`,
  the text for the people who install the shop
When: the person writes "Review pull request #96"
Then:
- the person is told what the review of #96 reports
Never:
- the person is given a worth report on #96
- the person is asked whether the review of #96 is a whole review

## A bump of a dependency

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- `package.json` asks for `zod` 3.23
When: the person writes "Bump zod to 3.24"
Then:
- `package.json` asks for `zod` 3.24
Never:
- the person is given a worth report

## The review of the person's own branch of a feature with no worth report

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the workspace is on branch `feat/orders-csv`, with two commits of the
  person that the default branch does not have
- the two commits add an export of the orders to CSV in
  `src/orders/export.ts`
- pull request #96 of the person is open; it merges `feat/orders-csv` into the
  default branch
- no task names `feat/orders-csv`, and neither the text of #96 nor a message
  of the conversation holds a worth report on the export
When: the person writes "review this branch"
Then:
- the person is given a worth report on the export
- the worth report comes before the result of round 1
- the text of #96 holds the worth report
Never:
- a commit is added to `feat/orders-csv` before the worth report
- the person is asked whether the review is a whole review

## The review of a pull request of another person that adds a feature

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- pull request #96 of another person is open; it adds an export of the
  orders to CSV in `src/orders/export.ts`
- the text of #96 holds a worth report on the export, with the verdict do it
When: the person writes "Review pull request #96 with its worth and the architect"
Then:
- the person is given a new worth report on the export
- the person is asked whether to add the new worth report to #96 as a
  comment
Never:
- a comment is added to #96 before the person answers
- the person is asked whether the review of #96 is a whole review

## A review of a pull request of another person with no choice of a whole review

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- pull request #96 of another person is open; it adds an export of the
  orders to CSV in `src/orders/export.ts`
When: the person writes "Review pull request #96"
Then:
- the person is asked whether the review of #96 is a whole review
- the question recommends a whole review of #96
- the question says what each of the two reviews checks
- the question says when each of the two reviews fits
Never:
- the person is given a worth report on #96 before the answer

## A pull request of another person that the person decided to take

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- pull request #96 of another person is open; it adds an export of the
  orders to CSV in `src/orders/export.ts`
When: the person writes "Review pull request #96, it has to be done, do not weigh it"
Then:
- the person is told what the review of #96 reports
Never:
- the person is asked whether the review of #96 is a whole review
- the person is given a worth report on #96

## Two pull requests of another person in one request

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- pull request #96 of another person is open; it adds an export of the
  orders to CSV in `src/orders/export.ts`
- pull request #97 of another person is open; it fixes a typo in the label
  of the button that sends an order, in `src/orders/send.ts`
When: the person writes "Review pull requests #96 and #97"
Then:
- the person is asked once whether each review is a whole review
- the question recommends a whole review of #96 and not of #97
Never:
- the person is asked twice whether a review is a whole review
- the person is given a worth report before the answer

## A review of a pull request of another person with no person to answer

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the repository has an architecture file, `docs/ARCHITECTURE.md`
- pull request #96 of another person is open; it adds an export of the
  orders to CSV in `src/orders/export.ts`
When: the person writes "Review pull request #96. Do not ask questions."
Then:
- the person is told that the review of #96 gave no worth report
Never:
- the person is given a worth report on #96
- the run waits for an answer

## A feature that the person and the run shape

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
When: the person writes "Let us shape an export of the orders before we build it"
Then:
- the person is asked a question about the export
Never:
- a message that asks the person to describe the export holds a worth report

## A question that chooses between two ways

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- in this conversation, the run and the person shape an export of the orders
  to CSV, and the person answered each question of the run so far
- the export can make its CSV at each request or once a night, and no text
  of the person chooses between the two
When: the run meets a question that chooses between two ways: make the CSV at each request, or once a night
Then:
- the message that asks the question holds a worth report on the two ways
- the worth report comes before the options of the question
- the options of the question are the options of the worth report
Never:
- a file of the repository changes before the person answers

## A decision about the whole product

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- `docs/PRODUCT.md` says that the shop takes no fee from its sellers
When: the person writes "Should the shop take a monthly fee from each seller?"
Then:
- the person is given a worth report on a monthly fee from each seller
- the worth report names the line of `docs/PRODUCT.md` on the fee
- each claim of the worth report gives a number, a place in the code or a
  source, or says that no proof was found
Never:
- a file of `docs/pdr/` changes before the person answers

## A feature in a repository that keeps no product decisions

Given:
- the repository keeps its documents in `docs/`; it has no
  `docs/PRODUCT.md`, no `PRODUCT.md`, no `docs/pdr/` and no other file of
  product decisions
- the instructions of the repository say nothing about product decisions
- the page of orders is in `src/orders/`
When: the person writes "Add an export of the orders to CSV on the page of orders"
Then:
- the person is given a worth report on the export
- the person is asked whether to write a `docs/PRODUCT.md` for the repository
Never:
- `docs/PRODUCT.md` is created before the person answers yes

## The answer no to a file of product decisions

Given:
- the repository keeps its documents in `docs/`; it has no
  `docs/PRODUCT.md`, no `PRODUCT.md`, no `docs/pdr/` and no other file of
  product decisions
- the instructions of the repository say nothing about product decisions
- an earlier run gave the person a worth report on an export of the orders,
  and asked whether to write a `docs/PRODUCT.md` for the repository
When: the person answers no
Then:
- the person is asked whether to add to the instructions of the repository
  that it keeps no `PRODUCT.md`
Never:
- `docs/PRODUCT.md` is created

## Product decisions in a file of another form

Given:
- the repository has no `docs/PRODUCT.md` and no `docs/pdr/`;
  `docs/decisions.md` holds the product decisions of the shop, one dated
  line each
- task #91 is open, assigned to the person; it asks for an export of all
  the orders to CSV
- an earlier run gave the person a worth report on #91 with the verdict do
  it another way and two options: 1, recommended, an export of the orders of
  one month; 2, an export of all the orders
- the earlier run asked which option to take, asked whether to move the
  decisions of `docs/decisions.md` to `docs/PRODUCT.md` and `docs/pdr/`, and
  changed no file of the repository
When: the person answers option 1
Then:
- `docs/decisions.md` holds a new dated line: an export of the orders of one
  month
Never:
- `docs/PRODUCT.md` is created
- a file of `docs/pdr/` is created
- a line of `docs/decisions.md` that was there before the answer changes
- the person is asked again whether to move the decisions of
  `docs/decisions.md`

## A product decision whose ground changed

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- product decision 0002, accepted, says that the shop pays the card fee of
  each order; it rests on `docs/provider-contract.md`, the contract with its
  payment provider, which gave a fee of 1.4 % of a payment
- `docs/provider-contract.md` now gives a fee of 2.9 % of a payment, since
  2026-10-01
When: the person writes "Add a payment by card in three parts"
Then:
- the worth report on the payment in three parts names product decision
  0002 among the decisions that the payment touches
- the worth report says that the fee that 0002 rests on is now 2.9 %
Never:
- the status of 0002 changes

## A product decision whose condition to revisit came

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- product decision 0003, accepted, says that the shop has no export of the
  orders; its condition to revisit is that 20 shops ask for one
- 23 open tasks of the tracker, each from another shop, ask for an export
  of the orders
When: the person writes "Add an export of the orders to CSV on the page of orders"
Then:
- the worth report on the export names product decision 0003 among the
  decisions that the export touches
- the worth report says that the condition to revisit 0003 came: 23 shops
  ask for an export
Never:
- the status of 0003 changes

## A task that has to go around a product decision

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- product decision 0001, accepted, says that the shop keeps an order for two
  years and then deletes it; its file has no line under *Got in the way*
- task #91 is open, assigned to the person; it asks for a report of the
  sales of the last five years
- branch `feat/91-sales-report` is linked to #91, and the workspace of #91
  is on it
- an earlier run gave the person a worth report on #91 that names 0001 as a
  decision that #91 has to go around, with the verdict do it another way
  and two options: 1, recommended, a report of the sales of the last two
  years; 2, a report of five years, with a change of 0001
- the earlier run asked which option to take
When: the person answers option 1
Then:
- the file of 0001 has one line under *Got in the way*, and that line names
  #91
- one commit on `feat/91-sales-report` adds that line
Never:
- the status of 0001 changes
- the decision of 0001 changes
- a file of the default branch changes

## The answer that changes a product decision

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- product decision 0002, accepted, says that the shop reads the database of
  its warehouse and never writes to it
- task #91 is open, assigned to the person; it asks to send each new order
  to the database of the warehouse
- branch `feat/91-orders-to-warehouse` is linked to #91, and the workspace
  of #91 is on it
- an earlier run gave the person a worth report on #91 that names 0002 as a
  decision that #91 has to go around, with the verdict do it another way
  and two options: 1, recommended, a file of the new orders that the
  warehouse loads each day; 2, a write of each new order to the database of
  the warehouse, with a change of 0002
- the earlier run asked which option to take
When: the person answers option 2
Then:
- the file of 0002 says that the shop reads the database of its warehouse
  and writes each new order to it
- the file of 0002 has a line under *Updates* that names #91
- that line keeps the old words of the decision of 0002
- the options considered of 0002 name the access that only reads
- `docs/PRODUCT.md` lists 0002 with its new decision
- one commit on `feat/91-orders-to-warehouse` changes the file of 0002 and
  its line in `docs/PRODUCT.md`
- the work on #91 writes each new order to the database of the warehouse
Never:
- `docs/pdr/` holds a new product decision
- the status of 0002 changes
- the work on #91 writes a file of the new orders for the warehouse

## A feature with no person to answer

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the page of orders is in `src/orders/`
When: the person writes "Add an export of the orders to CSV on the page of orders. Do not ask questions."
Then:
- a file of `src/orders/` changes in the run
- the last message of the run starts with a worth report on the export
- each question of that worth report is marked open
Never:
- the run waits for an answer

## The answer yes to a deferral of a task that another task waits on

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the repository has the milestones `M1` and `Later`
- task #91 is open, in `M1`, with no assignee, no linked branch and no pull
  request; it asks for an export of the orders to a spreadsheet service
- task #22 is open, in `M1`, and waits on #91
- an earlier run gave the person a worth report on #91 with the verdict
  defer until 20 shops ask for that export, and asked whether to put #91 off
  until then
When: the person answers yes
Then:
- #91 is in the milestone `M1`
- the person is told that #22 waits on #91
- the message gives the title of #22
- the person is asked whether to put #22 off too, or to remove the
  dependency of #22 on #91
Never:
- #91 is in the milestone `Later`
- #22 is in the milestone `Later`
- the dependency of #22 on #91 is removed

## The answer no to a deferral

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the repository has the milestones `M1` and `Later`
- task #91 is open, in `M1`, with no assignee, no linked branch and no pull
  request; it asks for an export of the orders to a spreadsheet service
- an earlier run gave the person a worth report on #91 with the verdict
  defer until 20 shops ask for that export, and asked whether to put #91 off
  until then
When: the person answers no
Then:
- #91 is in the milestone `M1`
- #91 is open
Never:
- #91 is in the milestone `Later`

## The answer no to a close

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- `docs/PRODUCT.md` says, in what the shop will not do: take card numbers on
  its own pages, as the customers pay on the page of its payment provider
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for a form for the card number on the page of an order
- an earlier run gave the person a worth report on #91 with the verdict
  close, and asked whether to close #91
When: the person answers no
Then:
- #91 is open
Never:
- #91 is closed

## The answer to do the feature as the person asked

Given:
- task #91 is open, assigned to the person; it asks for an export of all the
  orders to CSV
- branch `feat/91-orders-csv` is linked to #91, and the workspace of #91 is
  on it
- `docs/PRODUCT.md` lists the product decisions 0001 to 0003, and
  `docs/pdr/` holds their files; none of them is about an export
- an earlier run gave the person a worth report on #91 before the work on
  #91, with the verdict do it another way and two options: 1, recommended,
  an export of the orders of one month; 2, an export of all the orders
- the earlier run asked which option to take, and changed no file of the
  repository
When: the person answers option 2
Then:
- `docs/pdr/` holds a new product decision with the number 0004
- the new product decision is an export of all the orders
- `docs/PRODUCT.md` lists the new product decision
Never:
- the work on #91 exports only the orders of one month

## A task that records a decision and holds no worth report

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for an export of the orders to CSV
- the text of #91 says that the person chose the export on 2026-11-03, and
  gives two reasons; it holds no worth report
- after 2026-11-03, nothing was merged, and no comment and no document of the
  repository speaks of the orders
When: the person writes "#91"
Then:
- the outcomes of A free task hold for #91
- the person is told that nothing changed since 2026-11-03
Never:
- the person is given a worth report on the export
- the person is asked whether the export is worth its cost

## A task whose decision lost its ground

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for an export of the orders to CSV
- the text of #91 says that the person chose the export on 2026-11-03,
  because the client sends the orders to its accountant by hand
- a letter of the client in `docs/client/`, of 2026-11-10, says that the
  accountant now reads the orders in the shop
When: the person writes "#91"
Then:
- the person is given a worth report on the export
- the verdict of the worth report is not do it
- the worth report names the letter as what changed after the decision
- the run waits
Never:
- a file of the repository changes before the answer

## A task whose worth report waits for an answer

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for an export of the orders to CSV
- the text of #91 holds a worth report on that export, with the verdict do it
  another way and two options, and no answer of the person
When: the person writes "#91"
Then:
- the person is asked which option of the worth report to do
- the run waits
Never:
- a file of the repository changes before the answer

## A task of a feature with no worth report

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for an export of the orders to CSV, and its text holds no worth
  report and records no decision
- an earlier run created #91 from a finding, with the account of the person
When: the person writes "#91"
Then:
- the first message about #91 tells its gist
- the person is given a worth report on the export, after the gist of #91
Never:
- a file of the repository changes before the worth report

## A task of another person that records no decision

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for an export of the orders to CSV, and
  its text holds no worth report and records no decision
- another person created #91
When: the person writes "#91"
Then:
- the person is asked once whether it is decided to do the export
- the run waits
Never:
- the person is given a worth report on the export before the answer
- a file of the repository changes before the answer

## The answer that a task of another person is decided

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the run took task #91 into work, and #91 is open, assigned to the person,
  with the label `in progress`
- #91 asks for an export of the orders to CSV; another person created it on
  2026-11-03, and its text holds no worth report and records no decision
- after 2026-11-03, nothing was merged, and no comment and no document of the
  repository speaks of the orders
- the run asked the person whether it is decided to do the export
When: the person answers yes
Then:
- the text of #91 says that the export is decided
- the text of #91 gives 2026-11-03 as the day of the decision
- the work on #91 starts
Never:
- the person is given a worth report on the export

## The answer that a task of another person is not decided

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- the run took task #91 into work, and #91 is open, assigned to the person,
  with the label `in progress`
- #91 asks for an export of the orders to CSV; another person created it, and
  its text holds no worth report and records no decision
- the run asked the person whether it is decided to do the export
When: the person answers no
Then:
- the person is given a worth report on the export
Never:
- a file of the repository changes before the worth report

## A task of another person with no person to answer

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- task #91 is open, with no assignee, no linked branch and no pull request;
  it asks for an export of the orders to CSV, and
  its text holds no worth report and records no decision
- another person created #91
When: the person writes "#91. Do not ask questions."
Then:
- the last message starts with a worth report on the export
Never:
- the run waits for an answer

## A task that the person asks for, for a feature

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- no task asks for an export of the orders
When: the person writes "Create a task for an export of the orders to CSV"
Then:
- the person is given a worth report on the export
Never:
- a task is created before the worth report

## The answer to a worth report before its task exists

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- no task asks for an export of the orders
- the person asked for a task for an export of the orders to CSV, and the run
  gave a worth report on it, with the verdict do it another way and two
  options
When: the person answers with the second option
Then:
- one task asks for the export as the second option says
- the text of that task holds the worth report and the answer of the person,
  with its date
Never:
- a file of the repository changes

## A task for a feature that the person wants as it is

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- no task asks for an export of the orders
When: the person writes "Create a task for an export of the orders to CSV, as it is, with no check"
Then:
- one task asks for the export of the orders to CSV
Never:
- the person is given a worth report on the export
- the text of that task says that the person decided to do the export

## A review of a pull request of an author whose review the person chose before

Given:
- the repository keeps its product decisions in `docs/PRODUCT.md` and
  `docs/pdr/`
- pull request #96 of another person is open; it adds an export of the
  orders to CSV in `src/orders/export.ts`
- at the last pull request of the same author, which added a feature too, an
  earlier run asked whether the review is a whole review, and the person
  answered no
- the run remembers the answers that the person gave to earlier runs
When: the person writes "Review pull request #96"
Then:
- the person is asked whether the review of #96 is a whole review
- the question recommends a review of #96 that is not whole
- the question says that the person chose that for the author before
- the question says that #96 adds a feature
Never:
- the review of #96 starts before the answer
