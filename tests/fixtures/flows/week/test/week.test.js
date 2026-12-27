import assert from 'node:assert/strict';
import { test } from 'node:test';
import { week } from '../src/week.js';

test('a task that a day has no room for goes to the next day whole', () => {
  const tasks = [{ title: 'a', estimate: '4h' }, { title: 'b', estimate: '3h' }];
  assert.deepEqual(week(tasks, { from: '2026-12-28', capacity: 'Mon-Tue 6h' }).slice(0, 3), [
    'Mon 2026-12-28: a (4h 0m)',
    'Tue 2026-12-29: b (3h 0m)',
    'Wed 2026-12-30: rest',
  ]);
});
