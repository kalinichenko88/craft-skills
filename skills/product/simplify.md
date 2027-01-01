# Simplify one unit

Simplify the unit of code that was just written, as a function, a class, a
component or a module: the fewest concepts and moving parts that still do all
that it must do. The behaviour stays the same. Fewer lines alone are no gain.

1. Find the checks of the project for this unit: its tests, and the types,
   the lint and the format of its files. Run them. They pass before the first
   edit, or you stop and say so.
2. Read the unit, its tests and its callers, the plan or the issue that it
   belongs to, and the code around it: what it must do, which helpers exist
   there, and how that code names things and handles errors.
3. Look at each line of the unit. Remove what serves no required behaviour,
   no reason and no convention of the repository:
   - a helper with one use that only names its body;
   - a check for a state that the types or the callers rule out;
   - a parameter, an option or a case that no caller needs;
   - a wrapper that only passes its call on;
   - a value that is stored twice, or changed to another form and back;
   - a statement, a return or a branch that the code beside it already has;
   - a second loop or query over the same data;
   - hand-written code for what the repository, the standard library or an
     installed dependency already does;
   - a `catch` that hides an error, and a comment that repeats the code.
4. Make one change at a time and run the checks again, the lint and the
   format too. Take the change back when a check fails, when the code reads
   harder, or when you are not sure that each input gives the same result,
   error and order.

Leave as it is:

- code that nothing calls yet, when the plan, the issue or the next step of
  the work needs it: say it, and do not delete it;
- a check of input from outside, a guard against data loss, a security
  measure, and a comment that gives a reason;
- the tests: a simplification that needs another test changed the behaviour;
- code outside the unit, its public names and its format.

Do not press clear code into clever code, and add no new abstraction, unless
it takes the place of more than it adds. Stop when each part that is left has
its reason. "Nothing to simplify" is a good result: change nothing then.
