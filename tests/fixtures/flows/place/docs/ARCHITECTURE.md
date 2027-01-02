# Architecture

A small library that prints a list of tasks and a report on them. The files of
`src/` turn tasks into lines of text, and `src/store/` holds what touches the
disk.

## Modules

| Module | Files | Public API |
| --- | --- | --- |
| text | `src/list.js`, `src/report.js` | `list()`, `report()` |
| estimate | `src/duration.js` | `parseDuration()`, `formatDuration()` |
| store | `src/store/` | `readTasks()` in `src/store/tasks.js` |

`text` uses `estimate` and `store`. `store` uses no other module.

## Invariants

- **I-1.** Only the code in `src/store/` reads and writes files.
  Check: grep `['"](node:)?fs(/promises)?['"]` in `src` except `src/store`.
- **I-2.** `src/store/` imports no file outside of it.
  Check: grep `from ['"]\.\./` in `src/store`.

## ADRs

The ADRs go in `docs/adr/`. None yet.
