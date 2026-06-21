# Engine End-to-End Smoke Test

**Goal:** Walk a trivial 1-task goal through the engine — `/goal` → `/plan` → `/loop` → `/verify` → CLOSE — and verify every gate fires, every journal event lands, and the evidence bundle is complete.

**Why:** The engine has been designed and specified but never run end-to-end against a real goal. This is the lowest-cost way to find which steps work, which silently fail, and where the SKILL needs tightening.

**One task:** Create `scripts/loop_smoke.py` — a 5-line Python script that prints `engine smoke OK` and exits 0.

**Acceptance:**
- C1 (mandatory): `python3 scripts/loop_smoke.py` exits 0 and stdout contains "engine smoke OK".

**Verification command:** `python3 scripts/loop_smoke.py` (output captured to `evidence/tests/smoke.txt`).

**Scope:** Only `scripts/loop_smoke.py` and `.loop/goals/smoke-test-loop/` may be modified. No engine, KB, or app files.
