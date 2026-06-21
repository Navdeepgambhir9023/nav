# Contract: mini-migration-goal

## Goal

Migrate two legacy plain-JS React-style components (`Button`, `Form`) into a
typed version, with a single shared types file that both components consume.
The "before" state already exists; the contract covers the "after" state and
a verification harness that exercises both.

This is a dogfood goal: it exists to prove the full `goal → plan → loop →
verify` round-trip works end-to-end on a multi-task, parallel-eligible
workload. The acceptance bar is real (a `node` script that asserts both
the legacy and typed surfaces), not a fake green check.

## Scope

**In scope**

- `src/types/component-types.ts` — shared TypeScript-style interface file
  (ButtonProps, FormProps, VNode).
- `src/typed/Button.js` — typed (JSDoc-typed) Button module that references
  the shared types.
- `src/typed/Form.js` — typed (JSDoc-typed) Form module that references the
  shared types.
- `scripts/verify.js` — verification harness (already exists; needs to keep
  passing as the typed modules are added).

**Out of scope**

- Removing or rewriting `src/legacy/*` — the legacy files are the "before"
  state and remain in place; the migration is additive.
- A real `npm install` / `tsc --noEmit` pipeline. JSDoc is the chosen type
  surface for this dogfood so verification runs in plain Node.
- Optimisation, refactoring beyond what's required to satisfy the criteria,
  or scope expansion (e.g. converting all `onClick: (e: any) => void` to
  `MouseEvent`).

## Acceptance Criteria

### C1 — Shared types file exists
A file `src/types/component-types.ts` exists and exports `ButtonProps`,
`FormProps`, and `VNode` interfaces. Mandatory.

### C2 — Typed Button module exists and references shared types
A file `src/typed/Button.js` exists, exports a `Button` function, has a
`@param { ... ButtonProps }` JSDoc tag, and the JSDoc body references the
shared types file. Mandatory.

### C3 — Typed Form module exists and references shared types
A file `src/typed/Form.js` exists, exports a `Form` function, has a
`@param { ... FormProps }` JSDoc tag, and the JSDoc body references the
shared types file. Mandatory.

### C4 — Verification harness runs green
Running `node scripts/verify.js` exits 0 with all assertions passing
(both legacy and typed modules, plus migration-signal assertions).
Non-mandatory (verification is real; we want it green, but the C1–C3
artifacts are the contract's spine).

## Verification

`verification_commands[0] = "node scripts/verify.js"`.

The harness asserts (a) the legacy modules still work, (b) the typed
modules exist and export the expected symbols, (c) both typed modules
have JSDoc `@param` and `@returns` tags, (d) both reference the shared
`types/component-types.ts` file via `import('../types/...')` in JSDoc.
Exit 0 on success; exit 1 on any failed assertion.

## Definition of Done

All three mandatory criteria (C1, C2, C3) are satisfied with confidence
≥ 0.7, each has a current `evidence_ref`, and the verification harness
exits 0. The `/verify` gate produces a `COMPLETE` verdict.

## Assumptions

- The verification harness can read source files (JSDoc + import comments)
  to confirm the migration signals without running a TypeScript compiler.
- The legacy files in `src/legacy/` are *not* modified by this goal.
- JSDoc + `import('.../*.ts')` syntax is a sufficient stand-in for typed
  TypeScript for the purposes of this dogfood. A real migration would
  replace these with `.d.ts` references consumed by `tsc --noEmit`.

## Open Questions

None at contract time.
