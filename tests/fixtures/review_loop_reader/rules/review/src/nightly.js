import { mkdir, writeFile } from 'node:fs/promises'
import { csv } from './ledger.js'
import { load } from './store.js'
import { summary } from './summary.js'

const day = process.argv[2]
if (!/^\d{4}-\d{2}-\d{2}$/.test(day ?? '')) {
  console.error('usage: npm run nightly -- <YYYY-MM-DD>')
  process.exit(2)
}

const { invoices, customers } = await load('data', day)
await mkdir('out', { recursive: true })
await writeFile('out/ledger.csv', csv(invoices, customers))
await writeFile('out/summary.json', JSON.stringify(summary(day, invoices, customers), null, 2) + '\n')
console.log(`out/ledger.csv, out/summary.json: ${invoices.length} invoices of ${day}`)
