export function parsePriority(text = 'normal') {
  const priority = ['high', 'normal', 'low'].indexOf(text);
  if (priority < 0) throw new Error(`Not a priority: ${text}`);
  return priority;
}
