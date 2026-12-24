import { formatDuration, parseDuration } from './duration.js';

export function report(tasks) {
  const open = tasks.filter((task) => !task.done);
  const total = open.reduce((sum, task) => sum + parseDuration(task.estimate), 0);
  return [`Open: ${open.length}`, `Total: ${formatDuration(total)}`];
}
