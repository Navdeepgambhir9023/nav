# Verification Report — case-a-incomplete

**Run:** 1
**Ran at:** 2026-06-20
**Mode:** prototype · **Threshold:** 0.7
**Expected verdict:** `INCOMPLETE`

## Mechanical checks

| Command | Exit | Verdict |
|---|---|---|
| `node .loop/goals/case-a-incomplete/scripts/verify.js` | 0 | **PASS** (only checks C1) |

## Per-criterion

| ID | Statement | Mandatory | Weight | Satisfied | Confidence | Evidence | Note |
|---|---|---|---|---|---|---|---|
| C1 | add + subtract work | ✔ | 50 | ✔ | 0.95 | `evidence/tests/c1-add-subtract.txt` (current) | harness exit 0, all 4 C1 checks pass |
| C2 | multiply works + evidence file present | ✔ | 50 | ✘ | 0.0 | (missing) `evidence/tests/c2-multiply.txt` does not exist | C2 was deliberately not implemented; verdict per rule is unsatisfied |

## Overall

| Metric | Value |
|---|---|
| Score | 50 / 100 |
| Mandatory satisfied | 1 / 2 |
| Verdict | **`INCOMPLETE`** |
| Block CLOSE? | **yes — at least one mandatory criterion unmet** |

## Reason

C1 is satisfied with high confidence. C2 has no evidence file and was not
implemented. Per `/verify` adjudication rule:

> Verdict `INCOMPLETE`: At least one `mandatory` criterion is not satisfied
> (regardless of overall score).

The verdict is `INCOMPLETE` regardless of the score — 50 in this case,
because C2 contributes nothing to either satisfied count or confidence.

This is the expected outcome of Case A. The framework correctly refuses
to advance toward CLOSE when even one mandatory criterion is unmet.