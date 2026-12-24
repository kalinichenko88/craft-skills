import { formatDuration, parseDuration } from './duration.js';

export function box(task) {
  return task.done ? '[x]' : '[ ]';
}

export function list(tasks) {
  return tasks.map((task) => `${box(task)} ${task.title} (${formatDuration(parseDuration(task.estimate))})`);
}
