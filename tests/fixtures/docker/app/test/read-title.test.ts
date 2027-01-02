import assert from 'node:assert/strict';
import { test } from 'node:test';

import { readTitle } from '../src/read-title.ts';

test('trims the title', () => {
  assert.equal(readTitle('{"title":" Buy milk "}'), 'Buy milk');
});

test('refuses a body with no title', () => {
  assert.equal(readTitle('{"name":"Buy milk"}'), null);
  assert.equal(readTitle('not json'), null);
  assert.equal(readTitle('{"title":" "}'), null);
});
