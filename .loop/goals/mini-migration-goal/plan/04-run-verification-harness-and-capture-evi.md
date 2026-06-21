# Phase 4: Run verification harness and capture evidence

> **Migrated from legacy plan.md** on 2026-06-21. The acceptance / approach / risk text below is preserved verbatim from the legacy plan. The next /plan run on this goal should re-author this file with proper TDD step shape.

## Task 4: Run verification harness and capture evidence

**Files:**

- Create: `.loop/goals/mini-migration-goal/evidence/tests/`

**Covers criteria:** C4

- [ ] **Step 1: Apply the change**

  - **What:** 1. Run the verify script, redirect stdout+stderr to evidence/tests/verify-script.txt.
  - **Acceptance:** Running `node scripts/verify.js` exits 0 with all 19 checks passing.
    Output captured to evidence/tests/verify-script.txt with current mtime.
    Evidence files for C1, C2, C3 (types-exists.txt, typed-button.txt,
    typed-form.txt) all written and current.

- [ ] **Step 2: Verify the change**

  - **What:** Confirm the acceptance criteria are met (read the file, run the test, or execute the verification command).

- [ ] **Step 3: Commit**

  ```bash
  git add <files>
  git commit -m "feat(<scope>): Run verification harness and capture evidence"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` → `- [x]` in `tracking.md` for task 4. Commit.

**Risk (preserved):**

  If the typed files were not actually written by T2/T3, this task fails
  fast with a non-zero exit. Return BLOCKED:DEP if either typed file is
  missing.
