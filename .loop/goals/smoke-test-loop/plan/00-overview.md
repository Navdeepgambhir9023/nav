---
goal_id: smoke-test-loop
schema: 2
status: APPROVED
version: 1
created: 2026-06-21
estimated_waves: 1
resources_impact:
  hours: 0.05
  tokens: 2000
tasks:
  - id: T1
    title: Add scripts/loop_smoke.py
    phase_file: 01-add-loop-smoke-script.md
    scope_paths:
      - scripts/loop_smoke.py
    produces:
      - Artifact.SmokeScript.v1
    consumes: []
    depends_on: []
    parallelizable: false
    acceptance: |
      scripts/loop_smoke.py exists at repo root, contains a print statement
      that emits 'engine smoke OK' and exits with code 0.
    approach: |
      Write a 3-line Python script. Single file, no imports beyond stdlib.
    risk: |
      None significant.
    covers_criteria:
      - C1
---

# Engine Smoke Test — Plan Overview

**Goal:** Prove the engine can walk a trivial 1-task goal ACTIVE → CLOSED.

**Architecture:** One task, no parallelism, no consumes edges. Single script file at `scripts/loop_smoke.py`.

**Tech Stack:** Python 3 stdlib only.

**Phases Index:**

- [Phase 1: Add scripts/loop_smoke.py](./01-add-loop-smoke-script.md)
- [Tracking](./tracking.md)

**Self-review checklist:**
- [x] All mandatory criteria covered (C1 → T1)
- [x] Cycle-free DAG (single task)
- [x] Single task — disjointness trivially holds
- [x] Every task's `phase_file` exists in this folder
- [x] No file in `scope_paths` exceeds 300 LOC (it's a new file, 3 lines)
- [x] No placeholders
