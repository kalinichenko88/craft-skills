import { test } from 'node:test';
import assert from 'node:assert/strict';
import { check } from '../src/store.js';

const ok = { name: 'Riverside Dental', phone: '', email: '', reminders: [72, 48, 24, 4, 1], channel: 'sms' };

test('check takes valid settings', () => {
  assert.equal(check(ok), null);
});

test('check refuses reminders out of order', () => {
  assert.match(check({ ...ok, reminders: [72, 24, 48, 4, 1] }), /earliest/);
});

test('check refuses four reminders', () => {
  assert.match(check({ ...ok, reminders: [72, 48, 24, 4] }), /five/);
});
