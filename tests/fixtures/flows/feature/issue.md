I lose track of what is late. A task should be able to get a due date. The list then marks the tasks that are late, and the report counts them.

## Worth

**Verdict:** do it
**Why:** I open the list each morning, and 4 of my last 30 tasks went past their date with no sign of it. The list and the report read each task already, so the change stays in `src/list.js` and `src/report.js`.
**Options:**
1. (recommended) an optional due date on a task, a mark in the list and a count in the report: two files and their tests
2. a calendar file that another app reads: a new format to keep, and the list still says nothing
**Rests on:** a person types the date when they add the task. Cheapest test: one week with the mark on my own list
