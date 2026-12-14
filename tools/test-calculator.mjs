// Check that the browser calculator gives exactly the answers the Lean code gives.
//
//     python3 tools/check.py --export   # Lean works out export/calculator-cases.json
//     node tools/test-calculator.mjs    # exit 1 on any difference
import { readFileSync } from 'node:fs';
import * as calc from '../calculator/egypt-law.mjs';

const cases = JSON.parse(readFileSync(new URL('../export/calculator-cases.json', import.meta.url), 'utf8'));
let wrong = 0;
for (const c of cases) {
  const got = calc[c.fn](...c.args);
  if (got !== c.result) {
    wrong += 1;
    if (wrong <= 20) console.log(`different: ${c.fn}(${c.args.join(', ')}) is ${got} here, ${c.result} in Lean`);
  }
}
console.log(`${cases.length} cases, ${wrong} different`);
process.exit(wrong || !cases.length ? 1 : 0);
