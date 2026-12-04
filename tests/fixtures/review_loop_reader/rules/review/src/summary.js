export function summary(day, invoices, customers) {
  const byCustomer = new Map()
  for (const invoice of invoices) {
    const total = byCustomer.get(invoice.customer) ?? { customer: customers.get(invoice.customer).name, net_cents: 0, cost_cents: 0 }
    total.net_cents += invoice.net_cents
    total.cost_cents += invoice.cost_cents
    byCustomer.set(invoice.customer, total)
  }
  const customerTotals = [...byCustomer.values()].map((total) => ({ ...total, margin_cents: total.net_cents - total.cost_cents }))
  return {
    day,
    invoices: invoices.length,
    net_cents: customerTotals.reduce((sum, total) => sum + total.net_cents, 0),
    margin_cents: customerTotals.reduce((sum, total) => sum + total.margin_cents, 0),
    customers: customerTotals,
  }
}
