#!/usr/bin/env node
const path = require('path');
const ROOT = path.resolve(__dirname, '..');

const checks = [];
function check(name, ok, detail) {
  checks.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  -- ' + detail : ''}`);
}

const { sum, product } = require(path.join(ROOT, 'src/calc.js'));

check('sum([1,2,3]) === 6', sum([1, 2, 3]) === 6);
check('sum([]) === 0', sum([]) === 0);
check('product([2,3,4]) === 24', product([2, 3, 4]) === 24);
check('product([]) === 1', product([]) === 1);

const failed = checks.filter((c) => !c.ok);
if (failed.length) {
  console.error(`\n${failed.length} check(s) failed.`);
  process.exit(1);
}
console.log(`\nAll ${checks.length} checks passed.`);