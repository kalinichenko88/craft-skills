// The cents of an amount, as 12,50.
const cents = (amount) => Math.round(Number(amount.replace(',', '.')) * 100);

// The entries of an export: one on each line, as date;payee;amount.
export function parse(text) {
  return text
    .split('\n')
    .filter((line) => line.trim() !== '')
    .map((line) => {
      const [date, payee, amount] = line.split(';');
      return { date, payee, cents: cents(amount) };
    });
}
