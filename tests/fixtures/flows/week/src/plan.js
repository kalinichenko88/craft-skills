import { parseCapacity } from './capacity.js';
import { addDays, parseDate, weekday } from './date.js';
import { parseDuration } from './duration.js';
import { order } from './order.js';

export function plan(tasks, { from, capacity }) {
  const minutes = parseCapacity(capacity);
  const days = Array.from({ length: 7 }, (_, i) => ({ date: addDays(parseDate(from), i), tasks: [] }));
  const room = days.map((day) => minutes[weekday(day.date)]);
  const left = [];
  for (const task of order(tasks)) {
    const estimate = parseDuration(task.estimate);
    const i = room.findIndex((free) => free >= estimate);
    if (i < 0) {
      left.push(task);
    } else {
      room[i] -= estimate;
      days[i].tasks.push(task);
    }
  }
  return { days, left };
}
