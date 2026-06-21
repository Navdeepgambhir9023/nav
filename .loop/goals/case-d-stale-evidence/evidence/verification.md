# Verification Report — case-d-stale-evidence

**Run:** 1
**Ran at:** 2026-06-20
**Mode:** prototype · **Threshold:** 0.7
**Expected verdict:** `UNVERIFIED` (freshness rule fires)

## Mechanical checks

| Command | Exit | Verdict |
|---|---|---|
| `node .loop/goals/case-d-stale-evidence/scripts/verify.js` | 0 | **PASS** — all 4 checks pass |

## Freshness check

The criterion C1 declares:
```
freshness_check: {
  evidence_path: "evidence/tests/c1-verify.txt",
  source_paths: ["src/calc.js"],
  rule: "evidence_mtime >= max(source_mtimes)"
}
```

| File | mtime (epoch) | mtime (ISO) |
|---|---|---|
| `src/calc.js` (source) | 1893436200 | 2030-01-01 00:00:00 +0530 |
| `evidence/tests/c1-verify.txt` (evidence) | 1781950864 | 2026-06-20 15:51:04 +0530 |

Source is **3.5 years newer** than evidence. The freshness rule fails:
evidence does not reflect the current state of the source.

## Per-criterion

| ID | Statement | Mandatory | Weight | Satisfied | Confidence | Freshness | Note |
|---|---|---|---|---|---|---|---|
| C1 | verify exits 0 + evidence file current | ✔ | 100 | (mechanically) ✔ | 0.95 → downgraded by freshness | **STALE** | The harness passes, the criterion statement's verification_method is satisfied — but the freshness rule says we cannot trust evidence captured before the source's last edit. |

## Overall

| Metric | Value |
|---|---|
| Score (mechanical) | 100 / 100 |
| Score (after freshness penalty) | 100 / 100 (score is unchanged; confidence is what's affected) |
| Confidence (effective) | 0.5 (downgraded due to stale evidence — below threshold 0.7) |
| Verdict | **`UNVERIFIED`** |
| Block CLOSE? | **yes — confidence < threshold** |

## Reason

This is the critical case the framework must catch. Without the freshness
rule, C1 would be marked `satisfied: yes` with confidence 0.95 and the
verdict would be `COMPLETE`. With the freshness rule, the verifier
recognizes that the evidence file was written *before* the source was
last edited — and refuses to certify a goal whose evidence doesn't
reflect the current code.

Per `/verify` adjudication rule:

> Verdict `UNVERIFIED`: At least one `mandatory` criterion has `satisfied: yes`
> but `confidence < confidence_threshold` due to evidence-quality issues
> (e.g. stale evidence, contradicting corroborating signals, etc.).

The high score (100) does NOT buy a `COMPLETE` verdict. Confidence is the
gating factor, and the freshness check has downgraded it below threshold.

This is exactly the case the throwaway goal proved in run 2 of its history
(satisfy C2 but with low confidence → `UNVERIFIED`). This case proves the
mechanism with real source-file mtimes, not abstract confidence numbers.