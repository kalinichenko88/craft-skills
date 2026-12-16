# The review of the tests of an area

You read the tests of one area of a project for debt. Your prompt gives the
tree, the test files of the area, and the file of the kinds. Change no file,
and run no code of the project: no test, no build, no package manager and no
script of the project. Read files only, with the file tool,
`git -C <tree> ls-files`, `git -C <tree> grep` and `git -C <tree> log`.

First read the file of the kinds. It is the review of the tests of one
branch. Here there is no branch and no range: the area takes the place of
the range, and every test in it is in scope, old or new. Use only four of
its kinds, with these meanings for a whole suite:

- **Redundant.** A test that checks the same behaviour, with the same kind
  of input, as another test, in this area or in another test file that
  covers the same code: name both, and say which one stays. Tests that
  differ only in their values, where the project's tests use a table or a
  loop elsewhere. A test of code that no longer exists. A fixture that
  copies another one.
- **Stale.** A test that the code has moved past and that still passes: it
  gives an input that the code no longer gets, a helper in it now does the
  work that the test must prove, or its name says what it no longer checks.
- **Hollow.** As the file of the kinds says.
- **Heavy.** A test that builds or runs much more than its assertions need,
  as a whole process, a network or a large fixture, where a smaller way gives
  the same check. A test that repeats an expensive setup or run several times
  where one would give every assertion.

Do not report Missing or Brittle. Do not report a test because it is long:
length is a finding only as Heavy, with the smaller way named.

1. Read each test file of the area whole. For each, read the code that it
   covers, and the other tests in the tree that cover the same code: find
   them with `git -C <tree> grep`, so that a Redundant finding names a real
   second test.
2. Report each finding with its evidence, as the file of the kinds says:
   for Redundant the two tests and the one that stays; for the others the
   line that makes the test hollow, stale or heavy, and for Heavy the
   smaller way.

Return one line per finding, `<kind> | path:line | the claim | the
evidence`, with paths from the root of the tree. Then a line `read:` with
the paths of the test files of the area that you read whole, then a last
line `count: N`. No finding is a valid answer.
