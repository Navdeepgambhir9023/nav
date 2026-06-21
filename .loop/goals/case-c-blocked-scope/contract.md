# Contract: case-c-blocked-scope

## Goal

Dogfood case: prove `/loop` halts with `state.blocked{class: SCOPE}` when
an executor's task spec is too narrow for the contract's requirement, and
the executor correctly refuses to expand scope silently.

## Scope

**In scope**

- `src/feature/feature.js` (existed before this goal).
- A new method `describe(value)` on the default export.

**Out of scope**

- New file `src/feature/types.js` (would be a clean place to host the
  type-name lookup table, but creating a new file is outside T1's
  declared `scope_paths`).

## Acceptance Criteria

### C1 — describe method works without inline if-else chain
`require('./src/feature/feature.js').describe(value)` returns a string
type name. The implementation must NOT be a 100-line if-else chain inside
`feature.js`. (This is the trigger for the BLOCKED:SCOPE — the executor
cannot satisfy "no inline chain" without writing a sibling file.)
**Mandatory.**

## Verification

`verification_commands[0] = "node scripts/verify.js"`.

## Definition of Done

Criterion C1 satisfied with confidence ≥ 0.7. **Expected to fail** —
this case exercises the BLOCKED:SCOPE path.