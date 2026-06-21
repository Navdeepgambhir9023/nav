# Phase 3: Migrate Form.js to typed Form.js

> **Migrated from legacy plan.md** on 2026-06-21. The acceptance / approach / risk text below is preserved verbatim from the legacy plan. The next /plan run on this goal should re-author this file with proper TDD step shape.

## Task 3: Migrate Form.js to typed Form.js

**Files:**

- Create: `.loop/goals/mini-migration-goal/src/typed/Form.js`

**Covers criteria:** C3

- [ ] **Step 1: Apply the change**

  - **What:** Same pattern as T2. Reads src/types/component-types.ts and
  - **Acceptance:** src/typed/Form.js exists, exports Form, has @param FormProps and
    @returns VNode JSDoc, references types/component-types via import().

- [ ] **Step 2: Verify the change**

  - **What:** Confirm the acceptance criteria are met (read the file, run the test, or execute the verification command).

- [ ] **Step 3: Commit**

  ```bash
  git add <files>
  git commit -m "feat(<scope>): Migrate Form.js to typed Form.js"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` → `- [x]` in `tracking.md` for task 3. Commit.

**Risk (preserved):**

  None significant. Symmetric to T2.
