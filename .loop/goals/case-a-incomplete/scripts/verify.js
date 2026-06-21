#!/usr/bin/env node
// Case A verify harness: only checks C1 (the implemented criterion).
// C2 is intentionally absent — its evidence file does not exist.

const path = require('path');
const ROOT = path.resolve(__dirname, '..');

const checks = [];
function check(name, ok, detail) {
  checks.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  -- ' + detail : ''}`);
}

const feature = require(path.join(ROOT, 'src/feature.js'));

// C1 — add function exists and works
check('C1: add is a function', typeof feature.add === 'function');
check('C1: add(2,3) === 5', feature.add(2, 3) === 5);
check('C1: subtract is a function', typeof feature.subtract === 'function');
check('C1: subtract(7,4) === 3', feature.subtract(7, 4) === 3);

// C2 is not implemented in this goal — there is no multiply function.
// We deliberately do NOT check it here; the C2 evidence file is what
// the verifier will look at, and it will not be written.

const failed = checks.filter((c) => !c.ok);
if (failed.length) {
  console.error(`\n${failed.length} check(s) failed.`);
  process.exit(1);
}
console.log(`\nAll ${checks.length} checks passed.`);