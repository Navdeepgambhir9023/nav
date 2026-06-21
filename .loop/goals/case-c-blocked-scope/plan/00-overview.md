---
goal_id: case-c-blocked-scope
schema: 2
status: APPROVED
version: 1
created: 2026-06-20
estimated_waves: 1
resources_impact:
  hours: 0
  tokens: 0
tasks:
  - id: T1
    title: Add a method to the existing feature module
    phase_file: 01-add-a-method-to-the-existing-feature-mod.md
    scope_paths:
      - src/feature/feature.js
    produces:
      - Comp.Feature.method.v1
    consumes: []
    depends_on: []
    parallelizable: true
    acceptance: |
      src/feature/feature.js exports a new `describe(value)` method that
      returns the type of value as a string. Existing methods are preserved.
    approach: ""
    risk: ""
    covers_criteria:
      - C1
---

# Plan: case-c-blocked-scope

> **Migrated from legacy `plan.md`** on 2026-06-21. The original is preserved at `plan.md.legacy`. The next `/plan` run on this goal should re-author the phase files with proper TDD step shape — this migration preserves the legacy acceptance / approach / risk text verbatim.

**Goal:** (see legacy body below)

**Architecture:** (see legacy body below)

**Tech Stack:** (see legacy body below)

**Phases Index:**
- [Phase 1: Add a method to the existing feature module](./01-add-a-method-to-the-existing-feature-mod.md)
- [Tracking](./tracking.md)

## Legacy Body (preserved from plan.md)


# Plan: case-c-blocked-scope

T1's scope is narrowly `src/feature/feature.js`. The contract, however,
requires a method that *needs* a new file `src/feature/types.js` to
host the type-name lookup table (otherwise `describe(value)` would be a
100-line if-else chain inside `feature.js`, which the contract's
acceptance criterion explicitly forbids via "no if-else chain").

The executor reads the contract carefully, sees the conflict, and
correctly returns `BLOCKED:SCOPE` — the change needed (creating
`src/feature/types.js`) is outside the task's `scope_paths`.

## What this proves

- Executors do NOT silently expand their scope.
- `/loop` halts on `BLOCKED:SCOPE` and writes `state.blocked{class: SCOPE}`.
- The plan's risk section ("scope must be tight; expanding scope mid-task
  is a founder decision") is enforced mechanically.
