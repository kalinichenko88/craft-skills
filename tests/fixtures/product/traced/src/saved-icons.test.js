import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { savedIcons } from './saved-icons.js';

test('holds the icon of each brand whose own site has one, and no other', () => {
  const own = readFileSync(new URL('../data/brands.csv', import.meta.url), 'utf8')
    .trim().split('\n').filter((line) => line.endsWith(',yes')).map((line) => line.split(',')[0]);
  assert.deepEqual([...savedIcons.keys()].sort(), own.sort());
});
