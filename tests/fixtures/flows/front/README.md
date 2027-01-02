# tasks

## Install

```bash
npm install github:acme/task-list
```

## The forms of an estimate

The function `parseDuration` in `src/duration.js` reads each form.

| Form | Minutes | In the list |
| --- | --- | --- |
| `5m` | 5 | `0h 5m` |
| `45m` | 45 | `0h 45m` |
| `90m` | 90 | `1h 30m` |
| `120m` | 120 | `2h 0m` |
| `2h` | 120 | `2h 0m` |
| `10h` | 600 | `10h 0m` |
| `0.25h` | 15 | `0h 15m` |
| `0.5h` | 30 | `0h 30m` |
| `2.75h` | 165 | `2h 45m` |
| `1h 5m` | 65 | `1h 5m` |
| `1h30m` | 90 | `1h 30m` |
| `1.5h 15m` | 105 | `1h 45m` |
| `1h 2h` | | an error, `Not an estimate: 1h 2h` |
| `45 m` | | an error, `Not an estimate: 45 m` |
| `1H` | | an error, `Not an estimate: 1H` |

## Use

```js
import { list } from 'tasks/src/list.js';
import { report } from 'tasks/src/report.js';

const tasks = [
  { title: 'Write the post', estimate: '1h 30m', done: false },
  { title: 'Fix the lamp', estimate: '45m', done: true },
];
console.log(list(tasks).join('\n'));
console.log(report(tasks).join('\n'));
```

It prints one line for each task, then the count of the open tasks and the
total of their estimates:

```
[ ] Write the post (1h 30m)
[x] Fix the lamp (0h 45m)
Open: 1
Total: 1h 30m
```
