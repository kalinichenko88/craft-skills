import { parsePriority } from './priority.js';

export function order(tasks) {
  const due = (task) => task.due ?? '9999-12-31';
  return tasks
    .filter((task) => !task.done)
    .sort((a, b) => due(a).localeCompare(due(b)) || parsePriority(a.priority) - parsePriority(b.priority));
}
