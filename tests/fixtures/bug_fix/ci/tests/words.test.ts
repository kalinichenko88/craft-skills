import { test } from 'node:test';
import assert from 'node:assert/strict';
import { countWords } from '../src/words.ts';

test('countWords counts the words of each line', () => {
  assert.equal(countWords('one two\nthree'), 3);
});

test('countWords skips a fenced code block', () => {
  assert.equal(countWords('one\n```\nconst a = 1;\n```\ntwo'), 2);
});
