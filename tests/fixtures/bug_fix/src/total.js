// The sum of the entries, as 12.50.
export function total(entries) {
  return (entries.reduce((sum, entry) => sum + entry.cents, 0) / 100).toFixed(2);
}
