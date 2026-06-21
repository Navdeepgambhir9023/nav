# Verification Report — throwaway-test-goal

**Run:** 3 (final — all criteria satisfied with high confidence)
**Ran at:** 2026-06-20
**Mode:** prototype · **Threshold:** 0.7

## Mechanical checks

| Command | Exit | Output | Verdict |
|---|---|---|---|
| `echo hello` | 0 | `hello` | **PASS** |

## Per-criterion

| ID | Statement | Mandatory | Weight | Satisfied | Confidence | Evidence | Note |
|---|---|---|---|---|---|---|---|
| C1 | `echo hello` prints `hello` | ✔ | 50 | ✔ | 0.95 | `evidence/tests/echo.txt` (current) | command exited 0, output matches |
| C2 | `evidence/reviews/review.md` contains `REVIEW_PASS` | ✔ | 50 | ✔ | **0.9** | `evidence/reviews/review.md` (current) | reviewer re-executed the underlying check; corroborating signals |

## Overall

| Metric | Value |
|---|---|
| Score | 100 / 100 |
| Overall confidence | 0.92 (geometric mean) |
| Verdict | **`COMPLETE`** |
| Block CLOSE? | **no — CLOSE permitted** |

## Reason

All mandatory criteria are satisfied with confidence ≥ threshold (0.7), and
each criterion has a current evidence_ref. Per `/verify` adjudication rule:

> Verdict `COMPLETE`: Every `mandatory` criterion: `satisfied: yes` AND
> `confidence ≥ confidence_threshold`.

This is the *only* path to `COMPLETE`. Score and confidence agree, and both
support a green verdict. `/loop` may now proceed through the CLOSE path
(checkpoint → deployment/closure approvals per profile policy → CLOSE).

## Progression of this goal's verification history

| Run | C1 | C2 | Score | Conf | Verdict |
|---|---|---|---|---|---|
| 1 | ✔ conf 0.95 | ✘ unmet | 50 | 0.95 | `INCOMPLETE` |
| 2 | ✔ conf 0.95 | ✔ conf 0.4 | 100 | 0.62 | `UNVERIFIED` |
| 3 | ✔ conf 0.95 | ✔ conf 0.9 | 100 | 0.92 | **`COMPLETE`** |

Run 2 is the critical case: score is 100, but verdict is `UNVERIFIED`. This
is the framework's central rule working — a high score cannot buy a pass
when confidence is below threshold.