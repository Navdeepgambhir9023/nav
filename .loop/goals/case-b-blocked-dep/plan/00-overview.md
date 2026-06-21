---
goal_id: case-b-blocked-dep
schema: 2
status: APPROVED
version: 1
created: 2026-06-20
estimated_waves: 2
resources_impact:
  hours: 0
  tokens: 0
tasks:
  - id: T1
    title: Build shared util module
    phase_file: 01-build-shared-util-module.md
    scope_paths:
      - src/util.js
    produces:
      - Util.Shared.v1
    consumes: []
    depends_on: []
    parallelizable: true
    acceptance: |
      src/util.js exists, exports capitalize(str).
    approach: ""
    risk: ""
    covers_criteria:
      - C1
  - id: T2
    title: Build consumer that depends on T1
    phase_file: 02-build-consumer-that-depends-on-t1.md
    scope_paths:
      - src/greeting.js
    produces:
      - Comp.Greeting.v1
    consumes:
      - Util.Shared.v1
    depends_on: []
    parallelizable: false
    acceptance: |
      src/greeting.js exists, requires util.js, exports greet(name).
    approach: ""
    risk: ""
    covers_criteria:
      - C2
---

# Plan: case-b-blocked-dep

> **Migrated from legacy `plan.md`** on 2026-06-21. The original is preserved at `plan.md.legacy`. The next `/plan` run on this goal should re-author the phase files with proper TDD step shape — this migration preserves the legacy acceptance / approach / risk text verbatim.

**Goal:** (see legacy body below)

**Architecture:** (see legacy body below)

**Tech Stack:** (see legacy body below)

**Phases Index:**
- [Phase 1: Build shared util module](./01-build-shared-util-module.md)
- [Phase 2: Build consumer that depends on T1](./02-build-consumer-that-depends-on-t1.md)
- [Tracking](./tracking.md)

## Legacy Body (preserved from plan.md)


# Plan: case-b-blocked-dep

This plan is *intentionally* inconsistent with execution: T1 is set up
to fail (T1 will return `BLOCKED:DEP` from its executor because the
executor reports the consumes edge is unsatisfiable in this case). T2
correctly declares `consumes: [Util.Shared.v1]` from T1.

The dogfood goal: prove `/loop` halts the wave on `BLOCKED:<class>`,
writes `state.blocked`, and does NOT advance to CLOSE.

## Wave plan (preview)

Wave 0: T1 → expect BLOCKED:DEP
Wave 1: would run T2 — but wave halts before dispatch because of Wave 0's BLOCKED.

## Why this is the test

The framework must NOT silently retry, NOT silently substitute, NOT advance
with T2 producing something that references a Util.Shared.v1 that does not
exist. The only correct response is `state.blocked{class: DEP, reason: ...}`
and a halt.
