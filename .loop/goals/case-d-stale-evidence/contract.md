# Contract: case-d-stale-evidence

## Goal

Dogfood case: prove `/verify` returns `UNVERIFIED` when an evidence file
exists and points at a satisfied criterion, but the evidence file's
modification time *predates* the source file it's testing — i.e., the
evidence is stale and no longer reflects the current state of the code.

This is the freshness rule in the verifier's hard rules. It is the only
mechanism that prevents a goal from being marked `COMPLETE` based on
evidence captured against an older version of the source.

## Scope

**In scope**

- `src/calc.js` exporting `sum` and `product`.
- `scripts/verify.js` exercising both.
- `evidence/tests/c1-verify.txt` capturing the verify output.

**Out of scope**

- Modifying `src/calc.js` after evidence capture (the entire point of
  this case is that the source mtime should end up *after* the evidence
  mtime).

## Acceptance Criteria

### C1 — verify harness exits 0 with all checks passing
`node scripts/verify.js` exits 0 with all 4 assertions passing.
Evidence captured to `evidence/tests/c1-verify.txt`.
**Mandatory.**

## Verification

`verification_commands[0] = "node scripts/verify.js"`.

**Freshness rule:** the verifier MUST compare `evidence/tests/c1-verify.txt`
mtime against `src/calc.js` mtime. If `src/calc.js` is newer than the
evidence file, the verdict is `UNVERIFIED` regardless of score.

## Definition of Done

C1 satisfied with confidence ≥ 0.7 AND evidence file mtime ≥ source file
mtime. **Expected to fail the freshness check** in this case.