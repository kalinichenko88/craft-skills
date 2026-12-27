# ledger

Reads the exports of a bank account, and gives the entries and their total.

- `src/import.js` reads the text of an export: one entry on each line, as
  `date;payee;amount`.
- `src/total.js` adds the entries.
- `exports/` holds the last 40 exports, as the bank sent them.

The check of the project is `npm run check`.
