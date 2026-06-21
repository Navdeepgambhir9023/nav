---
goal_id: loop-smoke-multi-task
schema: 2
status: APPROVED
version: 1
created: 2026-06-21
estimated_waves: 2
resources_impact:
  hours: 1
  tokens: 5000
tasks:
  - id: T1
    title: Add a small types helper module
    phase_file: 01-task-A-add-types-helper.md
    scope_paths:
      - scripts/_smoke_types.py
    produces:
      - Smoke.TypeHelper.v1
    consumes: []
    depends_on: []
    parallelizable: true
    acceptance: |
      scripts/_smoke_types.py exists, defines a function format_label(s: str) -> str
      that returns f"smoke:{s}". The module imports cleanly under python3.
    approach: |
      Create a single .py file with the function. No external deps. Trivial body.
    risk: |
      None significant.
    covers_criteria: [C1]

  - id: T2
    title: Add a small scripts helper that consumes the types helper
    phase_file: 02-task-B-add-scripts-helper.md
    scope_paths:
      - scripts/_smoke_runner.py
    produces:
      - Smoke.Runner.v1
    consumes:
      - Smoke.TypeHelper.v1
    depends_on: [T1]
    parallelizable: true
    acceptance: |
      scripts/_smoke_runner.py exists, imports format_label from scripts._smoke_types,
      defines run_smoke() that calls format_label("multi") and returns the result.
    approach: |
      Single .py file. Imports the type helper from T1. One function. Trivial body.
    risk: |
      None significant — disjoint scope_paths from T1.
    covers_criteria: [C1]
---

# Multi-Task Parallel Smoke Test — Plan Overview

> **For agentic workers:** REQUIRED SUB-SKILL: Use executing-plans (inline) or subagent-driven-development to implement this plan task-by-task. Follow the phase files in sequentially numbered order.

**Goal:** Provide a 2-task fixture for `tools/loop-smoke-multi-task.sh` to drive. T1 produces a types helper; T2 consumes it. Disjoint scope_paths.

**Architecture:** Two trivial Python modules. The point is the execution shape (worktrees, parallel dispatch, tracking.md), not the work product.

**Tech Stack:** Python 3 (already a hard dep of the engine).

**Phases Index:**
- [Phase 1: Add types helper (T1)](./01-task-A-add-types-helper.md)
- [Phase 2: Add runner helper (T2)](./02-task-B-add-scripts-helper.md)
- [Tracking](./tracking.md)

**Coverage check:** every mandatory criterion (C1) is covered. Every task has a `phase_file`. T2's `consumes` resolves to T1's `produces`.

**Self-review checklist (run before handoff):**
- [x] All mandatory criteria covered
- [x] Cycle-free DAG
- [x] Parallel candidates have disjoint scope_paths
- [x] Every task's `phase_file` exists in this folder
- [x] No file in scope_paths exceeds 300 LOC
- [x] No placeholders