# Phase 2: Migrate Button.js to typed Button.js

> **Migrated from legacy plan.md** on 2026-06-21. The acceptance / approach / risk text below is preserved verbatim from the legacy plan. The next /plan run on this goal should re-author this file with proper TDD step shape.

## Task 2: Migrate Button.js to typed Button.js

**Files:**

- Create: `.loop/goals/mini-migration-goal/src/typed/Button.js`

**Covers criteria:** C2

- [ ] **Step 1: Apply the change**

  - **What:** Read src/types/component-types.ts to confirm the exported names match
  - **Acceptance:** src/typed/Button.js exists, exports Button, has @param ButtonProps and
    @returns VNode JSDoc, references types/component-types via import().
    Running it through require() returns a function.

- [ ] **Step 2: Verify the change**

  - **What:** Confirm the acceptance criteria are met (read the file, run the test, or execute the verification command).

- [ ] **Step 3: Commit**

  ```bash
  git add <files>
  git commit -m "feat(<scope>): Migrate Button.js to typed Button.js"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` → `- [x]` in `tracking.md` for task 2. Commit.

**Risk (preserved):**

  The ButtonProps.onClick signature must be permissive ((e: any) => void)
  because the verify harness passes a plain () => {}.
