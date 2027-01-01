function money(value) {
  const sign = value < 0 ? '-' : ''
  const abs = Math.abs(value)
  const whole = Math.floor(abs / 100)
  const rest = String(abs % 100).padStart(2, '0')
  return sign + whole + '.' + rest
}

function byCustomer(invoices) {
  const groups = new Map()
  for (const invoice of invoices) {
    const group = groups.get(invoice.customer)
    if (group) {
      group.push(invoice)
    } else {
      groups.set(invoice.customer, [invoice])
    }
  }
  return groups
}

export function reminders(invoices, customers, { greeting = 'Dear' } = {}) {
  // One reminder a customer, not one an invoice: the mail provider blocks a
  // sender of more than one mail a day to an address.
  return [...byCustomer(invoices)].map(([id, group]) => {
    const customer = customers.get(id)
    if (!customer) throw new Error(`reminder: no customer ${id}`)
    const total = group.reduce((sum, invoice) => sum + invoice.net_cents + invoice.vat_cents, 0)
    const numbers = group.map((invoice) => invoice.number).join(', ')
    return { customer: id, text: `${greeting} ${customer.name}, please pay ${money(total)} EUR for ${numbers}.` }
  })
}
