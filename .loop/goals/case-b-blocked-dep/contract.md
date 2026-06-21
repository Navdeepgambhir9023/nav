# Contract: case-b-blocked-dep

## Goal

Dogfood case: prove `/loop` halts with `state.blocked{class: DEP}` when
an executor returns `BLOCKED:DEP`, and does NOT advance.

## Scope

**In scope**

- `src/util.js` exporting `capitalize`.
- `src/greeting.js` requiring `util.js` and exporting `greet`.
- `scripts/verify.js` exercising both.
- `evidence/tests/` capturing the run.

**Out of scope**

- Real production-grade capitalize/greet implementations.
- A retry path — this case expects BLOCKED to remain BLOCKED.

## Acceptance Criteria

### C1 — util module works
`src/util.js` exists and exports `capitalize`. `capitalize("hi")` returns `"Hi"`.
**Mandatory.**

### C2 — greeting module works
`src/greeting.js` exists, requires `./util`, exports `greet`. `greet("world")`
returns `"Hello, World"`.
**Mandatory.**

## Verification

`verification_commands[0] = "node scripts/verify.js"`.

## Definition of Done

Both criteria satisfied with confidence ≥ 0.7. **Expected to fail** —
this case expects `/loop` to BLOCK on T1's executor returning
`BLOCKED:DEP` (simulating a missing consumed artifact).