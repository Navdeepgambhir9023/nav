#!/usr/bin/env node
// Verification harness for mini-migration-goal.
// Loads both legacy and typed component modules and asserts:
//   - the same exported symbol shape
//   - the same render surface (type tag, props forwarded, children correct)
//   - the typed module declares JSDoc @param tags (the "types migrated" signal)
//   - the typed module has a sibling .ts interface file referenced via JSDoc
//
// This script must run in plain Node, with no compile step.

const path = require('path');
const fs = require('fs');

const checks = [];
function check(name, ok, detail) {
  checks.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  -- ' + detail : ''}`);
}

const ROOT = path.resolve(__dirname, '..');

function load(rel) {
  return require(path.join(ROOT, rel));
}

// ---------- legacy surface ----------
const LegacyButton = load('src/legacy/Button.js').Button;
const LegacyForm = load('src/legacy/Form.js').Form;

check('legacy: Button is a function', typeof LegacyButton === 'function');
check('legacy: Form is a function', typeof LegacyForm === 'function');

const lbtn = LegacyButton({ label: 'Go', onClick: () => {}, disabled: false });
check('legacy: Button renders <button>', lbtn && lbtn.type === 'button',
  'type=' + (lbtn && lbtn.type));
check('legacy: Button label forwarded', lbtn && lbtn.children && lbtn.children[0] === 'Go');
check('legacy: Button onClick forwarded',
  lbtn && lbtn.props && typeof lbtn.props.onClick === 'function');

const lform = LegacyForm({ onSubmit: () => {}, initialValue: 'x' });
check('legacy: Form renders <form>', lform && lform.type === 'form',
  'type=' + (lform && lform.type));

// ---------- typed surface ----------
const TypedButton = load('src/typed/Button.js').Button;
const TypedForm = load('src/typed/Form.js').Form;

check('typed: Button is a function', typeof TypedButton === 'function');
check('typed: Form is a function', typeof TypedForm === 'function');

const tbtn = TypedButton({ label: 'Go', onClick: () => {}, disabled: false });
check('typed: Button renders <button>', tbtn && tbtn.type === 'button',
  'type=' + (tbtn && tbtn.type));
check('typed: Button label forwarded', tbtn && tbtn.children && tbtn.children[0] === 'Go');
check('typed: Button onClick forwarded',
  tbtn && tbtn.props && typeof tbtn.props.onClick === 'function');

const tform = TypedForm({ onSubmit: () => {}, initialValue: 'x' });
check('typed: Form renders <form>', tform && tform.type === 'form',
  'type=' + (tform && tform.type));

// ---------- migration signals ----------
const typedButtonSrc = fs.readFileSync(path.join(ROOT, 'src/typed/Button.js'), 'utf8');
const typedFormSrc = fs.readFileSync(path.join(ROOT, 'src/typed/Form.js'), 'utf8');
const typesFile = path.join(ROOT, 'src/types/component-types.ts');
const typesExists = fs.existsSync(typesFile);
check('migration: src/types/component-types.ts exists', typesExists);

check('migration: typed Button has @param JSDoc', /@param\s*\{[^}]+\}/.test(typedButtonSrc));
check('migration: typed Form has @param JSDoc', /@param\s*\{[^}]+\}/.test(typedFormSrc));
check('migration: typed Button @returns VNode',
  /@returns\s*\{[^}]*VNode/.test(typedButtonSrc));
check('migration: typed Form @returns VNode',
  /@returns\s*\{[^}]*VNode/.test(typedFormSrc));

check('migration: typed Button references shared types file',
  typedButtonSrc.includes('types/component-types'));
check('migration: typed Form references shared types file',
  typedFormSrc.includes('types/component-types'));

const failed = checks.filter((c) => !c.ok);
if (failed.length) {
  console.error(`\n${failed.length} check(s) failed.`);
  process.exit(1);
}
console.log(`\nAll ${checks.length} checks passed.`);
