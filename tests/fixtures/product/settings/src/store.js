import { readFileSync, writeFileSync } from 'node:fs';

const file = process.env.SETTINGS_FILE ?? new URL('../data/settings.json', import.meta.url);

export function read() {
  return JSON.parse(readFileSync(file, 'utf8'));
}

export function write(settings) {
  writeFileSync(file, JSON.stringify(settings, null, 2) + '\n');
}

// check gives the error of a settings object, or null. The reminders are the
// hours before a visit at which a patient gets one: five, the earliest first.
export function check(settings) {
  if (typeof settings.name !== 'string' || settings.name === '') return 'the name is required';
  if (!['sms', 'email'].includes(settings.channel)) return 'the channel is sms or email';
  const r = settings.reminders;
  if (!Array.isArray(r) || r.length !== 5 || !r.every(Number.isInteger)) return 'the reminders are five whole hours';
  for (let i = 1; i < r.length; i++) {
    if (r[i] >= r[i - 1]) return 'the reminders go from the earliest to the latest';
  }
  return null;
}
