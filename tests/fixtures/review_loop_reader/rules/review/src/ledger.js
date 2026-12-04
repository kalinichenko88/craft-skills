import { cents, line } from './csv.js'

export const HEADER = ['invoice', 'date', 'customer', 'vat_number', 'net', 'vat', 'total']

export function rows(invoices, customers) {
  return invoices.map((invoice) => {
    const customer = customers.get(invoice.customer)
    if (!customer) throw new Error(`invoice ${invoice.number}: no customer ${invoice.customer}`)
    return [
      invoice.number,
      invoice.date,
      customer.name,
      customer.vat_number ?? '',
      cents(invoice.net_cents),
      cents(invoice.vat_cents),
      cents(invoice.net_cents + invoice.vat_cents),
    ]
  })
}

export function csv(invoices, customers) {
  return [HEADER, ...rows(invoices, customers)].map(line).join('\n') + '\n'
}
