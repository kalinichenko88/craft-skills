# The plan of the week

To go on with this build, read `build.md` of `craft:product`.

**Verdict:** do it. The person asked for it in #91, and no screen says on which day a task gets done.

- **Problem:** a person with many tasks knows what to do, but not on which day.
- **We decided:** a task is never split: it goes into the first day that has room for all of it. A day with no task reads `Sun 2027-01-03: rest`. The names and the forms of #91 stay as they are, because another app calls them.
- **I decided for you:** a small task can go into an earlier day than a longer one that comes before it in the order, when only the small one fits there. A task that no day has room for is left, and it is no error. A task goes into a day after its due date when no earlier day has room, and its line says `LATE`. A wrong priority or a wrong estimate stops the plan with the text of its error. Dates are counted in UTC, so that the time zone of the computer changes no day.
- **Ways:** the first day with room for the task, or the best mix of tasks for each day: the first, as the person can follow it.
- **Out:** times of the day, a week that starts by itself today, a change of the tasks file.
- **How we know it works:** the examples of #91 are tests, and the README shows the command.
