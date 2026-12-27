import { weekday } from './date.js';
import { formatDuration, parseDuration } from './duration.js';
import { plan } from './plan.js';

const entry = (task) => `${task.title} (${formatDuration(parseDuration(task.estimate))})`;

export function week(tasks, options) {
  const { days, left } = plan(tasks, options);
  const lines = days.map(({ date, tasks: planned }) => {
    const entries = planned.map((task) => entry(task) + (task.due < date ? ' LATE' : ''));
    return `${weekday(date)} ${date}: ${entries.join(', ') || 'rest'}`;
  });
  return left.length ? [...lines, `Left: ${left.map(entry).join(', ')}`] : lines;
}
