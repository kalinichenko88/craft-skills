import { formatDuration, parseDuration } from './duration.js';

export function list(tasks) {
  return tasks.map((task) => {
    const box = task.done ? '[x]' : '[ ]';
    return `${box} ${task.title} (${formatDuration(parseDuration(task.estimate))})`;
  });
}
