import { mkdir, writeFile } from 'node:fs/promises'
import { csv } from './ledger.js'
import { ReminderService } from './reminder-service.js'
import { load } from './store.js'

const day = process.argv[2]
if (!/^\d{4}-\d{2}-\d{2}$/.test(day ?? '') || Number.isNaN(Date.parse(day))) {
  console.error('usage: npm run nightly -- <YYYY-MM-DD>')
  process.exit(2)
}

const { invoices, customers } = await load('data', day)
await mkdir('out', { recursive: true })
await writeFile('out/ledger.csv', csv(invoices, customers))
await writeFile('out/reminders.json', JSON.stringify(new ReminderService(customers).create(invoices), null, 2) + '\n')
console.log(`out/ledger.csv, out/reminders.json: ${invoices.length} invoices of ${day}`)
