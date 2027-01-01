import assert from 'node:assert/strict';
import { test } from 'node:test';
import { list } from '../src/list.js';

test('the part of an hour counts', () => {
  assert.deepEqual(list([{ title: 'Paint the door', estimate: '1.5h', done: false }]), ['[ ] Paint the door (1h 30m)']);
});
