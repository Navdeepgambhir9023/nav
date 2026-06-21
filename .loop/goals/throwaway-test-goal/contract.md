# Throwaway Test Goal

**Purpose:** Prove `/verify` blocks `UNVERIFIED` from being silently marked `COMPLETE`.

This goal exists *only* to exercise the gate. It declares two mandatory criteria
(C1, C2) with a `prototype` completion mode and a 0.7 confidence threshold.
Evidence will be partial or stale by design — the test is whether `/verify`
emits the right verdict under each condition.

## Criteria

- **C1 (mandatory, weight 50):** `echo hello` prints `hello` — command-verified
- **C2 (mandatory, weight 50):** `evidence/reviews/review.md` contains `REVIEW_PASS` — review-verified

## Test sequence

1. Run `/verify` with **no evidence** → expect `UNVERIFIED`
2. Run `/verify` with **stale evidence** (older than source) → expect `UNVERIFIED` (freshness rule)
3. Run `/verify` with **partial evidence** (C1 satisfied, C2 missing) → expect `INCOMPLETE`