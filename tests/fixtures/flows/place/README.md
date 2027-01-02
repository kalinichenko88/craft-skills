# tasks

A small library that prints a list of tasks and a report on them.

- `list(tasks)` in `src/list.js`: one line for each task, with its estimate.
- `report(tasks)` in `src/report.js`: the count of the open tasks and the total of the estimates.
- `readTasks(path)` in `src/store/tasks.js`: the tasks of a JSON file.

An estimate is a text, as `1h 30m`, `45m`, `2h` or `1.5h`.
