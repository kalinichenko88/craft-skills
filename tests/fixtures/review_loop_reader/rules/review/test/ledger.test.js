import assert from 'node:assert/strict'
import { test } from 'node:test'
import { csv } from '../src/ledger.js'

const customers = new Map([['c1', { id: 'c1', name: 'Acme, Ltd', vat_number: 'GB100200300' }]])
const invoices = [{ number: 'INV-1', date: '2026-12-01', customer: 'c1', net_cents: 10000, vat_cents: 2000, cost_cents: 7000 }]

test('the ledger has a header and a line for each invoice', () => {
  assert.equal(csv(invoices, customers), 'invoice,date,customer,vat_number,net,vat,total\nINV-1,2026-12-01,"Acme, Ltd",GB100200300,100.00,20.00,120.00\n')
})

test('an invoice of an unknown customer stops the export', () => {
  assert.throws(() => csv([{ ...invoices[0], customer: 'c9' }], customers), /no customer c9/)
})
