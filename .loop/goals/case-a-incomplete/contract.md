# Contract: case-a-incomplete

## Goal

Dogfood case: prove `/verify` correctly returns `INCOMPLETE` when one
mandatory criterion is satisfied but another is unmet (no evidence file
exists for it).

## Scope

**In scope**

- `src/feature.js` exporting `add` and `subtract`.
- `scripts/verify.js` exercising the add/subtract surface.
- `evidence/tests/c1-add-subtract.txt` capturing the verify run.

**Out of scope**

- A `multiply` function (C2 is intentionally not implemented in this goal).

## Acceptance Criteria

### C1 — add and subtract work
`src/feature.js` exports `add` and `subtract` functions. The verify
harness returns exit 0 with all four C1 assertions passing.
**Mandatory.**

### C2 — multiply works
`src/feature.js` exports a `multiply` function. The verify harness
exercises `multiply(3, 4) === 12` and writes the output to
`evidence/tests/c2-multiply.txt`.
**Mandatory.**

## Verification

`verification_commands[0] = "node scripts/verify.js"`. The harness checks
C1 only; C2 is verified by the existence of its evidence file
(`evidence/tests/c2-multiply.txt`), which is not produced in this goal.

## Definition of Done

All mandatory criteria satisfied with confidence ≥ 0.7. **Expected to
fail** in this dogfood — Case A exercises the `INCOMPLETE` path.

## Assumptions

- C2's evidence file will not be written, so the verifier will mark
  `satisfied: no` for C2 and return `INCOMPLETE`.