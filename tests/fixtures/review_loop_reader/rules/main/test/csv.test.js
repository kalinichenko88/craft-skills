import assert from 'node:assert/strict'
import { test } from 'node:test'
import { cents, field } from '../src/csv.js'

test('cents keep two digits and the sign', () => {
  assert.equal(cents(12005), '120.05')
  assert.equal(cents(-5), '-0.05')
})

test('a field with a comma or a quote is quoted', () => {
  assert.equal(field('Acme, Ltd'), '"Acme, Ltd"')
  assert.equal(field('a "b"'), '"a ""b"""')
})
