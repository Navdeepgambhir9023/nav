# Phase 1: Create shared types file

> **Migrated from legacy plan.md** on 2026-06-21. The acceptance / approach / risk text below is preserved verbatim from the legacy plan. The next /plan run on this goal should re-author this file with proper TDD step shape.

## Task 1: Create shared types file

**Files:**

- Create: `.loop/goals/mini-migration-goal/src/types/component-types.ts`

**Covers criteria:** C1

- [ ] **Step 1: Apply the change**

  - **What:** Write the file with three interface exports. Mirror the spec in
  - **Acceptance:** src/types/component-types.ts exists, exports ButtonProps, FormProps, and VNode
    interfaces. No other file modified.

- [ ] **Step 2: Verify the change**

  - **What:** Confirm the acceptance criteria are met (read the file, run the test, or execute the verification command).

- [ ] **Step 3: Commit**

  ```bash
  git add <files>
  git commit -m "feat(<scope>): Create shared types file"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` → `- [x]` in `tracking.md` for task 1. Commit.

**Risk (preserved):**

  None significant. Foundational artifact; no consumers exist yet.
