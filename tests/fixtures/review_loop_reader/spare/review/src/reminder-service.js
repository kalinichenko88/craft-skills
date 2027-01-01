import { reminders } from './reminders.js'

export class ReminderService {
  constructor(customers) {
    this.customers = customers
  }

  create(invoices) {
    return reminders(invoices, this.customers)
  }
}
