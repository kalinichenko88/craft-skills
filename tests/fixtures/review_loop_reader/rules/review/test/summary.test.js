import assert from 'node:assert/strict'
import { test } from 'node:test'
import { summary } from '../src/summary.js'

const customers = new Map([
  ['c1', { id: 'c1', name: 'Acme, Ltd' }],
  ['c2', { id: 'c2', name: 'Northwind' }],
])
const invoices = [
  { number: 'INV-1', date: '2026-12-01', customer: 'c1', net_cents: 10000, vat_cents: 2000, cost_cents: 7000 },
  { number: 'INV-2', date: '2026-12-01', customer: 'c2', net_cents: 5000, vat_cents: 1000, cost_cents: 4500 },
  { number: 'INV-3', date: '2026-12-01', customer: 'c1', net_cents: 2000, vat_cents: 400, cost_cents: 1000 },
]

test('the summary adds up the net and the margin of each customer', () => {
  assert.deepEqual(summary('2026-12-01', invoices, customers), {
    day: '2026-12-01',
    invoices: 3,
    net_cents: 17000,
    margin_cents: 4500,
    customers: [
      { customer: 'Acme, Ltd', net_cents: 12000, cost_cents: 8000, margin_cents: 4000 },
      { customer: 'Northwind', net_cents: 5000, cost_cents: 4500, margin_cents: 500 },
    ],
  })
})

test('a day with no invoice gives a summary of zeros', () => {
  assert.deepEqual(summary('2026-12-03', [], customers), { day: '2026-12-03', invoices: 0, net_cents: 0, margin_cents: 0, customers: [] })
})
