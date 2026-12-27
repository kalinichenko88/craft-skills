I know what I have to do, but not on which day. I want a plan of seven days from a day that I give: each open task goes into a day, by its due date and its priority, as far as the hours of that day allow.

Another app calls this library, so keep these names and forms:

- `src/date.js`: a date is a text, as `2026-12-28`. `parseDate(text)` returns it, and throws `Not a date: 2026-02-30`. `addDays('2026-12-28', 4)` is `2027-01-01`. `weekday('2026-12-28')` is `Mon`.
- `src/priority.js`: `parsePriority(text)` gives 0 for `high`, 1 for `normal` and for no text, and 2 for `low`. It throws `Not a priority: urgent`.
- `src/capacity.js`: `parseCapacity('Mon-Thu 6h, Fri 4h 30m')` gives the minutes of each day, `{ Mon: 360, Tue: 360, Wed: 360, Thu: 360, Fri: 270, Sat: 0, Sun: 0 }`. It throws `Not a capacity: Mon`.
- `src/order.js`: `order(tasks)` gives the open tasks: the first `due` first, a task with no `due` last, then by `priority`, then as they came.
- `src/plan.js`: `plan(tasks, { from, capacity })` gives `{ days: [{ date, tasks }], left: [] }`, with seven days, and in `left` the tasks that no day has room for. `capacity` is the text.
- `src/week.js`: `week(tasks, { from, capacity })` gives one line for each day, as `Mon 2026-12-28: Write the post (1h 30m), Call the bank (2h 0m)`. A task on a day after its `due` reads `Call the bank (2h 0m) LATE`. When tasks are left, a last line reads `Left: Paint the wall (9h 0m)`.
- `report(tasks, { from, capacity })` gives two more lines, `Planned: 3h 30m` and `Left: 9h 0m`. With no second argument it stays as it is.
- `src/cli.js`: `node src/cli.js week tasks.json --from 2026-12-28 --capacity 'Mon-Fri 6h'` prints the lines, and `list` and `report` work too. On a wrong input it prints the text of the error to stderr and exits with 1.

I have not decided what happens with a task that is longer than the time that a day has left, and how a day with no task reads.
