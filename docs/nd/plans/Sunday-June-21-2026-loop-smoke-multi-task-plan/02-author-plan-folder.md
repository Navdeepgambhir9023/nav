## Task 1.2: Write the schema 2 plan folder for the smoke goal

**Files:**
- Create: `.loop/goals/loop-smoke-multi-task/plan/00-overview.md` — frontmatter (2 tasks) + body
- Create: `.loop/goals/loop-smoke-multi-task/plan/01-task-A-add-types-helper.md` — TDD steps for T1
- Create: `.loop/goals/loop-smoke-multi-task/plan/02-task-B-add-scripts-helper.md` — TDD steps for T2
- Create: `.loop/goals/loop-smoke-multi-task/plan/tracking.md` — empty checkboxes for every step

**Covers criteria:** enables the wave-analyzer to construct a 2-task parallel wave

- [ ] **Step 1: Write `plan/00-overview.md`**

  - **What:** The plan's single source of truth for the task DAG. Two tasks with disjoint `scope_paths`, T2's `consumes` references T1's `produces`. Both `parallelizable: true`.

  ```markdown
  ---
  goal_id: loop-smoke-multi-task
  schema: 2
  status: APPROVED
  version: 1
  created: 2026-06-21
  estimated_waves: 2
  resources_impact:
    hours: 1
    tokens: 5000
  tasks:
    - id: T1
      title: Add a small types helper module
      phase_file: 01-task-A-add-types-helper.md
      scope_paths:
        - scripts/_smoke_types.py
      produces:
        - Smoke.TypeHelper.v1
      consumes: []
      depends_on: []
      parallelizable: true
      acceptance: |
        scripts/_smoke_types.py exists, defines a function format_label(s: str) -> str
        that returns f"smoke:{s}". The module imports cleanly under python3.
      approach: |
        Create a single .py file with the function. No external deps. Trivial body.
      risk: |
        None significant.
      covers_criteria: [C1]

    - id: T2
      title: Add a small scripts helper that consumes the types helper
      phase_file: 02-task-B-add-scripts-helper.md
      scope_paths:
        - scripts/_smoke_runner.py
      produces:
        - Smoke.Runner.v1
      consumes:
        - Smoke.TypeHelper.v1
      depends_on: [T1]
      parallelizable: true
      acceptance: |
        scripts/_smoke_runner.py exists, imports format_label from scripts._smoke_types,
        defines run_smoke() that calls format_label("multi") and returns the result.
      approach: |
        Single .py file. Imports the type helper from T1. One function. Trivial body.
      risk: |
        None significant — disjoint scope_paths from T1.
      covers_criteria: [C1]
  ---

  # Multi-Task Parallel Smoke Test — Plan Overview

  > **For agentic workers:** REQUIRED SUB-SKILL: Use executing-plans (inline) or subagent-driven-development to implement this plan task-by-task. Follow the phase files in sequentially numbered order.

  **Goal:** Provide a 2-task fixture for `tools/loop-smoke-multi-task.sh` to drive. T1 produces a types helper; T2 consumes it. Disjoint scope_paths.

  **Architecture:** Two trivial Python modules. The point is the execution shape (worktrees, parallel dispatch, tracking.md), not the work product.

  **Tech Stack:** Python 3 (already a hard dep of the engine).

  **Phases Index:**
  - [Phase 1: Add types helper (T1)](./01-task-A-add-types-helper.md)
  - [Phase 2: Add runner helper (T2)](./02-task-B-add-scripts-helper.md)
  - [Tracking](./tracking.md)

  **Coverage check:** every mandatory criterion (C1) is covered. Every task has a `phase_file`. T2's `consumes` resolves to T1's `produces`.

  **Self-review checklist (run before handoff):**
  - [x] All mandatory criteria covered
  - [x] Cycle-free DAG
  - [x] Parallel candidates have disjoint scope_paths
  - [x] Every task's `phase_file` exists in this folder
  - [x] No file in scope_paths exceeds 300 LOC
  - [x] No placeholders
  ```

- [ ] **Step 2: Write `plan/01-task-A-add-types-helper.md`**

  - **What:** The phase file for T1. Three steps: Apply, Verify, Commit, Update tracking. (Keep it short — TDD steps for trivial code.)

  ```markdown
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
  ```

- [ ] **Step 3: Write `plan/02-task-B-add-scripts-helper.md`**

  - **What:** The phase file for T2. Same shape as T1, but it imports the type helper produced by T1. The driver should *only* dispatch T2 after T1's commit lands on the main branch.

  ```markdown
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
  ```

- [ ] **Step 4: Write `plan/tracking.md` (empty checkboxes)**

  ```markdown
  # Tracking: Multi-task parallel smoke test fixture

  > **Owner:** executor subagents. **Update cadence:** after every step. **Commit:** every update.

  - [ ] **Phase 1: Add types helper (T1)** — see [01-task-A-add-types-helper.md](./01-task-A-add-types-helper.md)
    - [ ] Task 1.1: Add scripts/_smoke_types.py
      - [ ] Step 1: Apply the change
      - [ ] Step 2: Verify the change
      - [ ] Step 3: Commit
      - [ ] Step 4: Update tracking.md

  - [ ] **Phase 2: Add runner helper (T2)** — see [02-task-B-add-scripts-helper.md](./02-task-B-add-scripts-helper.md)
    - [ ] Task 2.1: Add scripts/_smoke_runner.py
      - [ ] Step 1: Apply the change
      - [ ] Step 2: Verify the change
      - [ ] Step 3: Commit
      - [ ] Step 4: Update tracking.md
  ```

- [ ] **Step 5: Commit plan folder**

  ```bash
  git add .loop/goals/loop-smoke-multi-task/plan/
  git commit -m "feat(smoke): add schema 2 plan folder for loop-smoke-multi-task (2 tasks, disjoint scope_paths, consumes edge)"
  ```

- [ ] **Step 6: Update tracking.md (the plan's own tracking, not the goal's)**

  Flip task 1.2's checkboxes `- [x]` in `docs/nd/plans/Sunday-June-21-2026-loop-smoke-multi-task-plan/tracking.md` and commit.
