import { readFileSync } from 'node:fs';
import { parseArgs } from 'node:util';
import { list } from './list.js';
import { report } from './report.js';
import { week } from './week.js';

try {
  const { values, positionals } = parseArgs({ allowPositionals: true, options: { from: { type: 'string' }, capacity: { type: 'string' } } });
  const screen = { list, report, week }[positionals[0]];
  if (!screen) throw new Error(`Not a screen: ${positionals[0]}`);
  const options = values.from && values.capacity ? values : undefined;
  console.log(screen(JSON.parse(readFileSync(positionals[1], 'utf8')), options).join('\n'));
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
