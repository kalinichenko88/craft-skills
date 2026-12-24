// A task is late from the day after its due date. Dates are "2026-12-31".
export function isLate(task, today) {
  return Boolean(task.due) && !task.done && task.due < today;
}
