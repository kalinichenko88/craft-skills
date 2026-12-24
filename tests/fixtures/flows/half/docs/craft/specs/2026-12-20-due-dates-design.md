# Due dates

**Verdict:** do it. The person asked for it in #91, and the list has no way to show what is late.

- **Problem:** a person with many tasks cannot see which ones are late.
- **We decided:** a task can get a due date, the list marks a late task, and the report counts the late tasks.
- **I decided for you:** a task is late from the day after its due date, not on the day itself: the day is still there to do it. A due date is a text, as `2026-12-31`, in the field `due`. `list` and `report` take today as a second argument of the same form, so that a test can set it. A task that is done is never late.
- **Ways:** a field on the task, or a list of dates beside the tasks: the field, as each reader has the task already.
- **Out:** reminders, times of the day, time zones.
- **How we know it works:** the tests of the three parts.

## The parts

1. `isLate(task, today)` in `src/due.js`.
2. `list(tasks, today)` ends the line of a late task with ` LATE`.
3. `report(tasks, today)` has a last line `Late: <count>`.
