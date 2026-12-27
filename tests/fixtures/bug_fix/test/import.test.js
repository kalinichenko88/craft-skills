import assert from 'node:assert/strict';
import { test } from 'node:test';
import { parse } from '../src/import.js';
import { total } from '../src/total.js';

test('reads the entries of an export', () => {
  assert.deepEqual(parse('2026-03-01;Bakery;3,20\n2026-03-02;Shop;-12,50\n'), [
    { date: '2026-03-01', payee: 'Bakery', cents: 320 },
    { date: '2026-03-02', payee: 'Shop', cents: -1250 },
  ]);
});

test('adds the entries', () => {
  assert.equal(total(parse('2026-03-01;Bakery;3,20\n2026-03-02;Shop;12,50\n')), '15.70');
});
