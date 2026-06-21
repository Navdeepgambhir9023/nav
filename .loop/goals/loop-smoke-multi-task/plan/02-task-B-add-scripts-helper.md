# Phase 2: Add runner helper (T2)

> **For agentic workers:** Read this file top-to-bottom. Steps are in order. Check each `- [ ]` off in [tracking.md](./tracking.md) as you complete it. Commit after each step.

## Task 2.1: Add scripts/_smoke_runner.py

**Files:**
- Create: `scripts/_smoke_runner.py`

**Covers criteria:** C1

- [ ] **Step 1: Apply the change**

  - **What:** Create `scripts/_smoke_runner.py` at the repo root:

    ```python
    from scripts._smoke_types import format_label

    def run_smoke() -> str:
        return format_label("multi")
    ```

  - **Acceptance:** File exists, imports cleanly, `run_smoke()` returns `"smoke:multi"`.

- [ ] **Step 2: Verify the change**

  - **Command:** `python3 -c "from scripts._smoke_runner import run_smoke; assert run_smoke() == 'smoke:multi'"`
  - **Expected:** exit code 0, no output

- [ ] **Step 3: Commit**

  ```bash
  git add scripts/_smoke_runner.py
  git commit -m "feat(smoke): T2 — add scripts/_smoke_runner.py consuming _smoke_types"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` to `- [x]` in `tracking.md`. Commit.