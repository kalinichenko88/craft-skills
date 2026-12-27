import { parseDuration } from './duration.js';

const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

export function parseCapacity(text) {
  const capacity = Object.fromEntries(names.map((name) => [name, 0]));
  for (const part of text.split(',')) {
    const [, first, last = first, time] = /^(\w{3})(?:-(\w{3}))? (.+)$/.exec(part.trim()) ?? [];
    const [from, to] = [names.indexOf(first), names.indexOf(last)];
    if (from < 0 || to < from) throw new Error(`Not a capacity: ${text}`);
    for (const name of names.slice(from, to + 1)) capacity[name] = parseDuration(time);
  }
  return capacity;
}
