Each Friday I print the report, copy it out of the terminal and paste it into a file for my team. I want to call `saveReport(tasks, path)`, and the file then holds the report, each of its lines on a line of its own.

## Worth

**Verdict:** do it
**Why:** I did it by hand on each of the last 12 Fridays, and 2 of the files missed the last line. `report()` in `src/report.js` gives the lines already.
**Options:**
1. (recommended) `saveReport(tasks, path)`, which writes the lines of `report()`: one function and its test
2. a command that prints the report, and the person sends its output into a file: the person still has to know the shell
**Rests on:** the team reads plain text. Cheapest test: one Friday with the file that it writes
