import assert from 'node:assert/strict';
import { test } from 'node:test';
import { isLate } from '../src/due.js';

test('a task is late from the day after its due date', () => {
  const task = { title: 'Pay', due: '2026-12-10', done: false };
  assert.equal(isLate(task, '2026-12-10'), false);
  assert.equal(isLate(task, '2026-12-11'), true);
  assert.equal(isLate({ ...task, done: true }, '2026-12-11'), false);
  assert.equal(isLate({ title: 'Pay', done: false }, '2026-12-11'), false);
});
