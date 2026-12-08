import { readFileSync } from 'node:fs';
import { countWords } from './words.ts';

let total = 0;
for (const file of process.argv.slice(2)) {
  const n = countWords(readFileSync(file, 'utf8'));
  total += n;
  console.log(`${n}\t${file}`);
}
console.log(`${total}\ttotal`);
