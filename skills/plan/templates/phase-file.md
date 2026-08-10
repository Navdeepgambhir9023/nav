# Phase N: <Phase Name>

> **For agentic workers:** Read this file top-to-bottom. Steps are in order — do not reorder. After each step, flip the matching `- [ ]` to `- [x]` in [tracking.md](./tracking.md) and commit. The phase file is the static spec; `tracking.md` is the live ledger.
>
> **Drift check:** `drift_check.py` reads each `- [ ]` step line **and its indented sub-bullets**, so an identifier may live in either — but prose outside a step block does not count. Every identifier backticked in a task's `acceptance` must appear somewhere in that step text.

## Task N.M: <Task Title>

**Files:**

- Create: `<exact/path/to/new-file.ext>`
- Modify: `<exact/path/to/existing-file.ext:LINE_START-LINE_END>`
- Test: `<tests/exact/path/to/test.ext>`

**Covers criteria:** <C1>, <C2>

- [ ] **Step 1: Write the failing test**

  - **Goal:** Verify that `<function(input)>` returns `<expected>` when given `<condition>`.
  - **Why:** Lock the contract before writing the implementation. The test is the spec; the implementation is what satisfies it.

- [ ] **Step 2: Run the test to verify it fails**

  - **Command:** `<test runner> <test path> -v`
  - **Expected:** FAIL with `<specific message, e.g. "function 'foo' not defined">`

- [ ] **Step 3: Write the minimal implementation**

  - **What:** Create `<function(input)>` in `<file>` returning `<expected>`. <Describe the logic — interfaces, data flow, edge cases. Do NOT paste large code blocks; describe instead.>
  - **Why:** Satisfy the exact requirement the test demands. No more, no less.

- [ ] **Step 4: Run the test to verify it passes**

  - **Command:** `<test runner> <test path> -v`
  - **Expected:** PASS

- [ ] **Step 5: Run the full test suite to verify no regressions**

  - **Command:** `<test runner> <suite root> -v`
  - **Expected:** All previously-passing tests still pass. New test passes.

- [ ] **Step 6: Commit**

  ```bash
  git add <files>
  git commit -m "<type>(<scope>): <imperative subject>"
  ```

- [ ] **Step 7: Update tracking.md**

  - **What:** Flip the matching `- [ ]` → `- [x]` in `tracking.md` for this task's steps 1–6.
  - **Commit:** `git add plan/tracking.md && git commit -m "chore(plan): mark task N.M steps 1-6 complete"`

---

## Task N.M+1: <Next Task Title>

**Files:**

- Create: ...
- Test: ...

**Covers criteria:** ...

- [ ] **Step 1: ...**
  - ...

---

## Non-TDD Step Shape (use only for non-code tasks)

For tasks without a test runner (KB updates, config changes, doc rewrites, debt-ledger appends), use this shape:

```markdown
- [ ] **Step 1: Apply the change**

  - **What:** <Describe the change: which file, which section, which content.>
  - **Why:** <Why this is the right change.>

- [ ] **Step 2: Verify the change**

  - **Command:** `<shell command to verify, e.g. grep -c '<token>' <file>>`
  - **Expected:** <integer ≥ 1, or specific output>

- [ ] **Step 3: Commit**

  ```bash
  git add <files>
  git commit -m "<type>(<scope>): <imperative subject>"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` → `- [x]`. Commit.
```

The discipline is the same: every step is a real step, every step has a verification, every step ends in a commit, and `tracking.md` reflects reality after every step.
