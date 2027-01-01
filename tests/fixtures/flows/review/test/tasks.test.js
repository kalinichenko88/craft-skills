import assert from 'node:assert/strict';
import { test } from 'node:test';
import { list } from '../src/list.js';
import { report } from '../src/report.js';

const tasks = [
  { title: 'Write the post', estimate: '1h 30m', done: false },
  { title: 'Fix the lamp', estimate: '45m', done: true },
  { title: 'Call the bank', estimate: '2h', done: false },
];

test('the list has one line for each task', () => {
  assert.deepEqual(list(tasks), ['[ ] Write the post (1h 30m)', '[x] Fix the lamp (0h 45m)', '[ ] Call the bank (2h 0m)']);
});

test('the report counts the open tasks', () => {
  assert.deepEqual(report(tasks), ['Open: 2', 'Total: 3h 30m']);
});

test('the part of an hour counts', () => {
  assert.deepEqual(list([{ title: 'Paint the door', estimate: '1.5h', done: false }]), ['[ ] Paint the door (1h 30m)']);
});
