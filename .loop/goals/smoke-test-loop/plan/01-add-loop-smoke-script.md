# Phase 1: Add scripts/loop_smoke.py

## Task 1.1: Add scripts/loop_smoke.py

**Files:**
- Create: `scripts/loop_smoke.py`

**Covers criteria:** C1

- [ ] **Step 1: Apply the change**

  - **What:** Create `scripts/loop_smoke.py` at the repo root with the following content:

    ```python
    #!/usr/bin/env python3
    print("engine smoke OK")
    ```

  - **Acceptance:** File exists, contains `print("engine smoke OK")`, and is executable Python 3 source.

- [ ] **Step 2: Verify the change**

  - **What:** Run `python3 scripts/loop_smoke.py` and confirm:
    - exit code 0
    - stdout contains exactly `engine smoke OK`

- [ ] **Step 3: Commit**

  ```bash
  git add scripts/loop_smoke.py
  git commit -m "feat(scripts): add loop_smoke.py for engine e2e smoke test"
  ```

- [ ] **Step 4: Update tracking.md**

  - **What:** Flip the matching `- [ ]` to `- [x]` in `tracking.md`. Commit.
