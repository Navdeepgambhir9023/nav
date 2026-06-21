---
goal_id: mini-migration-goal
schema: 2
status: PROPOSED
version: 1
created: 2026-06-20
estimated_waves: 2
resources_impact:
  hours: 0.25
  tokens: 8000
tasks:
  - id: T1
    title: Create shared types file
    phase_file: 01-create-shared-types-file.md
    scope_paths:
      - .loop/goals/mini-migration-goal/src/types/component-types.ts
    produces:
      - Types.Component.v1
    consumes: []
    depends_on: []
    parallelizable: true
    acceptance: |
      src/types/component-types.ts exists, exports ButtonProps, FormProps, and VNode
      interfaces. No other file modified.
    approach: |
      Write the file with three interface exports. Mirror the spec in
      contract.md. Single small file, ~10 lines.
    risk: |
      None significant. Foundational artifact; no consumers exist yet.
    covers_criteria:
      - C1
  - id: T2
    title: Migrate Button.js to typed Button.js
    phase_file: 02-migrate-button-js-to-typed-button-js.md
    scope_paths:
      - .loop/goals/mini-migration-goal/src/typed/Button.js
    produces:
      - Comp.Button.typed.v1
    consumes:
      - Types.Component.v1
    depends_on: []
    parallelizable: true
    acceptance: |
      src/typed/Button.js exists, exports Button, has @param ButtonProps and
      @returns VNode JSDoc, references types/component-types via import().
      Running it through require() returns a function.
    approach: |
      Read src/types/component-types.ts to confirm the exported names match
      JSDoc. Read src/legacy/Button.js to confirm props signature. Write the
      typed file with createElement reuse from legacy/Button.js.
    risk: |
      The ButtonProps.onClick signature must be permissive ((e: any) => void)
      because the verify harness passes a plain () => {}.
    covers_criteria:
      - C2
  - id: T3
    title: Migrate Form.js to typed Form.js
    phase_file: 03-migrate-form-js-to-typed-form-js.md
    scope_paths:
      - .loop/goals/mini-migration-goal/src/typed/Form.js
    produces:
      - Comp.Form.typed.v1
    consumes:
      - Types.Component.v1
    depends_on: []
    parallelizable: true
    acceptance: |
      src/typed/Form.js exists, exports Form, has @param FormProps and
      @returns VNode JSDoc, references types/component-types via import().
    approach: |
      Same pattern as T2. Reads src/types/component-types.ts and
      src/legacy/Form.js. Disjoint scope_paths from T2 (typed/Button.js vs
      typed/Form.js) — safe to run in parallel with T2.
    risk: |
      None significant. Symmetric to T2.
    covers_criteria:
      - C3
  - id: T4
    title: Run verification harness and capture evidence
    phase_file: 04-run-verification-harness-and-capture-evi.md
    scope_paths:
      - .loop/goals/mini-migration-goal/evidence/tests/
    produces:
      - Evidence.VerifyRun.v1
    consumes:
      - Comp.Button.typed.v1
      - Comp.Form.typed.v1
      - Types.Component.v1
    depends_on: []
    parallelizable: false
    acceptance: |
      Running `node scripts/verify.js` exits 0 with all 19 checks passing.
      Output captured to evidence/tests/verify-script.txt with current mtime.
      Evidence files for C1, C2, C3 (types-exists.txt, typed-button.txt,
      typed-form.txt) all written and current.
    approach: |
      1. Run the verify script, redirect stdout+stderr to evidence/tests/verify-script.txt.
      2. Capture per-criterion evidence files: a short cat of each artifact
         path showing the file exists and matches the criterion's evidence_required.
      3. Confirm exit code 0 and that all 19 harness checks pass.
    risk: |
      If the typed files were not actually written by T2/T3, this task fails
      fast with a non-zero exit. Return BLOCKED:DEP if either typed file is
      missing.
    covers_criteria:
      - C4
---

# Plan: mini-migration-goal

> **Migrated from legacy `plan.md`** on 2026-06-21. The original is preserved at `plan.md.legacy`. The next `/plan` run on this goal should re-author the phase files with proper TDD step shape — this migration preserves the legacy acceptance / approach / risk text verbatim.

**Goal:** (see legacy body below)

**Architecture:** (see legacy body below)

**Tech Stack:** (see legacy body below)

**Phases Index:**
- [Phase 1: Create shared types file](./01-create-shared-types-file.md)
- [Phase 2: Migrate Button.js to typed Button.js](./02-migrate-button-js-to-typed-button-js.md)
- [Phase 3: Migrate Form.js to typed Form.js](./03-migrate-form-js-to-typed-form-js.md)
- [Phase 4: Run verification harness and capture evidence](./04-run-verification-harness-and-capture-evi.md)
- [Tracking](./tracking.md)

## Legacy Body (preserved from plan.md)


# Plan: mini-migration-goal

## Goal

Migrate two legacy JS components (Button, Form) into typed (JSDoc-style)
versions, with a shared types file both consume. This is a dogfood goal:
the contract exists to prove the `goal → plan → loop → verify` round-trip
on a multi-task parallel-eligible workload.

## Approach

The contract has four criteria, three of which are mandatory artifacts
(types file + two typed components). The fourth is the verification
harness running green. Decompose into four tasks:

- **T1** writes the shared types file. Foundational; no consumes.
- **T2** writes the typed Button module. Consumes T1.
- **T3** writes the typed Form module. Consumes T1.
- **T4** runs the verification harness. Consumes T1+T2+T3.

T2 and T3 are the canonical "disjoint scope, same wave" pair — they
touch different files (`typed/Button.js` vs `typed/Form.js`) and have no
mutual dependency. T1 must finish first because T2/T3 JSDoc reference its
exports. T4 must wait for T1+T2+T3 because it loads every module.

Alternatives considered: (a) collapse T1 into T2 (write types inline in
typed/Button.js) — rejected because it loses the "shared types file" pattern
that the contract's C1 is checking for, and makes the wave example weaker.
(b) merge T2+T3 into a single task — rejected because it loses the
parallel-eligibility demonstration.

## Waves (preview)

Wave 0 (1 task): T1 — shared types file. Foundational, no dependencies.

Wave 1 (2 tasks, parallel): T2 (typed Button) + T3 (typed Form) — disjoint
scope_paths, both consume T1's Types.Component.v1.

Wave 2 (1 task): T4 — run verification harness. Consumes T1, T2, T3 outputs.

## Resource Impact

Estimated 4 tasks, ~0.25 hours wall-clock if executed serially by a single
executor, less if the parallel wave is genuinely parallelized. Token
budget: 8k (well under the contract's 80k budget). The contract's 80k
budget is generous because the verification gate + retry paths are part
of what we're proving.

## Risks

- **Wave-analyzer semantics.** The plan relies on the wave-analyzer
  correctly placing T2+T3 in the same wave (disjoint scope_paths, same
  consumes). If the analyzer over-serializes, the round-trip still proves
  correctness but loses the parallel-eligibility signal. Watching the
  state.json.waves[] output during execution is part of the dogfood.
- **Evidence freshness.** T4 produces evidence files. The verifier's
  evidence-freshness rule will check mtime vs. source. If T4 runs before
  T2/T3 commit their work, evidence will be stale.
- **Hidden coupling.** T2 and T3 both `require('../legacy/Button.js')` for
  `createElement`. That's a shared file outside either task's scope_paths.
  The wave-analyzer's safety-net signal (file-level) may flag this; if so,
  T3 will be moved to a later wave. Either outcome is acceptable for the
  dogfood — both prove the analyzer is doing its job.

## What This Plan Does Not Cover

- Real TypeScript compilation (no `tsc --noEmit`, no `.d.ts` files).
- Removing or modifying the legacy files.
- A real React install / JSX runtime.
- Tests beyond `scripts/verify.js`.

## Approval

This plan follows the founder profile's default approval policy: no
architecture-decision-point review required for a prototype-mode goal with
four tasks and a clear linear-with-one-parallel-wave shape. Plan status
moves to APPROVED on file write; founder review happens after execution
through `/verify`'s verdict.
