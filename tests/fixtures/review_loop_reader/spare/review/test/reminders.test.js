import assert from 'node:assert/strict'
import { test } from 'node:test'
import { reminders } from '../src/reminders.js'

const customers = new Map([
  ['c1', { id: 'c1', name: 'Acme, Ltd' }],
  ['c2', { id: 'c2', name: 'Northwind' }],
])
const invoices = [
  { number: 'INV-1', date: '2026-12-01', customer: 'c1', net_cents: 10000, vat_cents: 2000 },
  { number: 'INV-2', date: '2026-12-01', customer: 'c2', net_cents: 5000, vat_cents: 1005 },
  { number: 'INV-3', date: '2026-12-01', customer: 'c1', net_cents: 2000, vat_cents: 400 },
]

test('a customer with two invoices gets one reminder with their sum', () => {
  assert.deepEqual(reminders(invoices, customers), [
    { customer: 'c1', text: 'Dear Acme, Ltd, please pay 144.00 EUR for INV-1, INV-3.' },
    { customer: 'c2', text: 'Dear Northwind, please pay 60.05 EUR for INV-2.' },
  ])
})

test('the reminder of a customer adds up the invoices', () => {
  const [first] = reminders(invoices, customers)
  assert.equal(first.text, 'Dear Acme, Ltd, please pay 144.00 EUR for INV-1, INV-3.')
})

test('an invoice of an unknown customer stops the reminders', () => {
  assert.throws(() => reminders([{ ...invoices[0], customer: 'c9' }], customers), /no customer c9/)
})
