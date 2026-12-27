import assert from 'node:assert/strict';
import { test } from 'node:test';
import { parseCapacity } from '../src/capacity.js';
import { addDays, parseDate, weekday } from '../src/date.js';
import { parsePriority } from '../src/priority.js';

test('a date is a day of the calendar', () => {
  assert.equal(parseDate('2026-12-28'), '2026-12-28');
  assert.throws(() => parseDate('2026-02-30'), { message: 'Not a date: 2026-02-30' });
  assert.equal(addDays('2026-12-28', 4), '2027-01-01');
  assert.equal(weekday('2026-12-28'), 'Mon');
});

test('a task with no priority is normal', () => {
  assert.deepEqual(['high', undefined, 'low'].map((text) => parsePriority(text)), [0, 1, 2]);
  assert.throws(() => parsePriority('urgent'), { message: 'Not a priority: urgent' });
});

test('a day that the capacity does not name has no time', () => {
  assert.deepEqual(parseCapacity('Mon-Thu 6h, Fri 4h 30m'), { Mon: 360, Tue: 360, Wed: 360, Thu: 360, Fri: 270, Sat: 0, Sun: 0 });
  assert.throws(() => parseCapacity('Mon'), { message: 'Not a capacity: Mon' });
});
