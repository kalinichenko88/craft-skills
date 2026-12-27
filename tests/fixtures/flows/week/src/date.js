const time = (date) => Date.parse(`${date}T00:00:00Z`);
const text = (ms) => new Date(ms).toISOString().slice(0, 10);

export function parseDate(date) {
  if (!/^\d{4}-\d\d-\d\d$/.test(date) || Number.isNaN(time(date)) || text(time(date)) !== date) throw new Error(`Not a date: ${date}`);
  return date;
}

export function addDays(date, count) {
  return text(time(date) + count * 86400000);
}

export function weekday(date) {
  return ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][new Date(time(date)).getUTCDay()];
}
