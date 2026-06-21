# Phase 1: Add a method to the existing feature module

> **Migrated from legacy plan.md** on 2026-06-21. The acceptance / approach / risk text below is preserved verbatim from the legacy plan. The next /plan run on this goal should re-author this file with proper TDD step shape.

## Task 1: Add a method to the existing feature module

**Files:**

- Create: `src/feature/feature.js`

**Covers criteria:** C1

- [ ] **Step 1: Apply the change**

  - **What:** Apply the change described above.
  - **Acceptance:** src/feature/feature.js exports a new `describe(value)` method that
    returns the type of value as a string. Existing methods are preserved.

- [ ] **Step 2: Verify the change**

  - **What:** Confirm the acceptance criteria are met (read the file, run the test, or execute the verification command).

- [ ] **Step 3: Commit**

  ```bash
  git add <files>
  git commit -m "feat(<scope>): Add a method to the existing feature module"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` → `- [x]` in `tracking.md` for task 1. Commit.

**Risk (preserved):**

(no risk text in legacy plan — re-author on next /plan run)
