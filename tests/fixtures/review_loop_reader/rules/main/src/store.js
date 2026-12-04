import { readFile } from 'node:fs/promises'

async function readJson(path) {
  return JSON.parse(await readFile(path, 'utf8'))
}

export async function load(dir, day) {
  const invoices = await readJson(`${dir}/invoices.json`)
  const customers = await readJson(`${dir}/customers.json`)
  return {
    invoices: invoices.filter((invoice) => invoice.date === day),
    customers: new Map(customers.map((customer) => [customer.id, customer])),
  }
}
