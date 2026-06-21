# Phase 1: Add types helper (T1)

> **For agentic workers:** Read this file top-to-bottom. Steps are in order. Check each `- [ ]` off in [tracking.md](./tracking.md) as you complete it. Commit after each step.

## Task 1.1: Add scripts/_smoke_types.py

**Files:**
- Create: `scripts/_smoke_types.py`

**Covers criteria:** C1

- [ ] **Step 1: Apply the change**

  - **What:** Create `scripts/_smoke_types.py` at the repo root:

    ```python
    def format_label(s: str) -> str:
        return f"smoke:{s}"
    ```

  - **Acceptance:** File exists, function importable, returns `smoke:multi` for input `"multi"`.

- [ ] **Step 2: Verify the change**

  - **Command:** `python3 -c "from scripts._smoke_types import format_label; assert format_label('multi') == 'smoke:multi'"`
  - **Expected:** exit code 0, no output

- [ ] **Step 3: Commit**

  ```bash
  git add scripts/_smoke_types.py
  git commit -m "feat(smoke): T1 — add scripts/_smoke_types.py with format_label"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` to `- [x]` in `tracking.md`. Commit.