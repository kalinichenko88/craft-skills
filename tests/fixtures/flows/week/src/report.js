import { formatDuration, parseDuration } from './duration.js';
import { plan } from './plan.js';

const sum = (tasks) => formatDuration(tasks.reduce((minutes, task) => minutes + parseDuration(task.estimate), 0));

export function report(tasks, options) {
  const open = tasks.filter((task) => !task.done);
  const lines = [`Open: ${open.length}`, `Total: ${sum(open)}`];
  if (!options) return lines;
  const { days, left } = plan(tasks, options);
  return [...lines, `Planned: ${sum(days.flatMap((day) => day.tasks))}`, `Left: ${sum(left)}`];
}
