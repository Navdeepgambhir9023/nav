# Phase 1: Author the throwaway goal's contract and plan folder

This phase creates the test fixture: a throwaway goal at `.loop/goals/loop-smoke-multi-task/` with **2 tasks** (T1: dependency-producer, T2: dependency-consumer), disjoint `scope_paths`, and a satisfied `consumes` edge. The driver built in Phase 2 will use this goal as its data.

The fixture is itself tested first (TDD step 1) so we know what "passing the smoke" looks like before we build the thing that should pass it.

---

## Task 1.1: Write `contract.json` for `loop-smoke-multi-task` goal

**Files:**
- Create: `tools/test_smoke_driver.sh` — bash assertions for the 3 invariants the driver must produce
- Create: `.loop/goals/loop-smoke-multi-task/contract.json` — the throwaway goal's machine-readable contract
- Create: `.loop/goals/loop-smoke-multi-task/contract.md` — human-readable contract sidecar

**Covers criteria:** driver must produce a journal that passes `test_smoke_driver.sh`

- [ ] **Step 1: Write the failing fixture (`tools/test_smoke_driver.sh`)**

  **What:** Create a bash script that, given the path to a captured journal, asserts the 3 invariants the multi-task smoke must prove:

  - **Invariant 1:** at least one `WAVE_ANALYZED` event with `"parallel": true` AND `"tasks"` array length ≥ 2.
  - **Invariant 2:** the matching `WAVE_DISPATCHED` event with a `"worktrees"` array of length ≥ 2.
  - **Invariant 3:** every `TASK_EXECUTED` event has a non-empty `steps_completed` array AND a non-empty `tracking_commits` array.

  **Journal shape (binding):** the engine's `journal.nav` is flat NDJSON, one event per line, with fields at the top level. Example line: `{"ts":"2026-06-21T12:30:00+05:30","event":"WAVE_ANALYZED","wave":0,"tasks":["T1","T2"],"parallel":true,"disjoint_check":"pass","topological_check":"pass"}`. There is **no** `event_type` field, **no** `payload` wrapper — the fields (`event`, `wave`, `tasks`, `parallel`, `worktrees`, `steps_completed`, `tracking_commits`, etc.) are all at the top level. The fixture must parse with `jq` line-by-line, not assume an envelope structure.

  ```bash
  #!/usr/bin/env bash
  # tools/test_smoke_driver.sh
  # Asserts the 3 invariants M-004 + P-002 say the 1-task smoke missed.
  # Usage: test_smoke_driver.sh <path-to-journal.nav>
  set -euo pipefail

  JOURNAL="${1:-.loop/goals/loop-smoke-multi-task/journal.nav}"
  [[ -f "$JOURNAL" ]] || { echo "FAIL: journal not found: $JOURNAL" >&2; exit 1; }

  # Invariant 1: at least one WAVE_ANALYZED with parallel=true and >=2 tasks
  WAVE_OK=$(jq -s '[.[] | select(.event == "WAVE_ANALYZED") | select(.parallel == true) | select((.tasks | length) >= 2)] | length' "$JOURNAL")
  [[ "$WAVE_OK" -ge 1 ]] || { echo "FAIL: invariant 1 — no WAVE_ANALYZED with parallel=true and >=2 tasks" >&2; exit 2; }

  # Invariant 2: matching WAVE_DISPATCHED with >=2 distinct worktree paths
  DISPATCHED=$(jq -s '[.[] | select(.event == "WAVE_DISPATCHED") | select((.worktrees | length) >= 2)] | length' "$JOURNAL")
  [[ "$DISPATCHED" -ge 1 ]] || { echo "FAIL: invariant 2 — no WAVE_DISPATCHED with >=2 worktree paths" >&2; exit 3; }

  # Invariant 3: every TASK_EXECUTED has non-empty steps_completed AND tracking_commits
  BAD=$(jq -s '[.[] | select(.event == "TASK_EXECUTED") | select((.steps_completed | length) == 0 or (.tracking_commits | length) == 0)] | length' "$JOURNAL")
  [[ "$BAD" -eq 0 ]] || { echo "FAIL: invariant 3 — $BAD TASK_EXECUTED events missing steps_completed or tracking_commits" >&2; exit 4; }

  echo "PASS: 3 invariants satisfied"
  ```

  The script must be executable.

- [ ] **Step 2: Run fixture to verify it fails (no driver yet)**

  - **Command:** `tools/test_smoke_driver.sh`
  - **Expected:** exits non-zero with `FAIL: journal not found: .loop/goals/loop-smoke-multi-task/journal.nav` (exit code 1). This is the TDD red step.

- [ ] **Step 3: Write `contract.json` and `contract.md` for the smoke goal**

  - **What:** Author a throwaway goal the driver will later seed. The contract is the gate: V1 produces evidence the verifier checks. Keep it trivial — the point of the smoke is the **execution shape** (worktrees, parallel dispatch, tracking.md discipline), not the work product.

  Create `.loop/goals/loop-smoke-multi-task/contract.json`:

  ```json
  {
    "goal_id": "loop-smoke-multi-task",
    "title": "Multi-task parallel smoke test fixture",
    "taxonomy": "engineering",
    "execution_mode": "standard",
    "completion_mode": "prototype",
    "confidence_threshold": 0.5,
    "business_outcome": "Drive /loop end-to-end on a 2-task goal with disjoint scope_paths and a consumes edge, in real worktrees, via real subagent dispatch. Goal is the test fixture, not the deliverable.",
    "budgets": {
      "tokens": 30000,
      "loops": 5,
      "retries_per_task": 1,
      "wall_clock_minutes": 15
    },
    "acceptance_criteria": [
      {
        "id": "C1",
        "description": "tools/loop-smoke-multi-task.sh exists, is executable, and exits 0 when run.",
        "mandatory": true,
        "verification_method": "command",
        "verification_target": "tools/test_smoke_driver.sh .loop/goals/loop-smoke-multi-task/journal.nav",
        "expected": {"exit_code": 0, "stdout_contains": "PASS: 3 invariants satisfied"}
      }
    ],
    "verification_commands": [
      {"id": "V1", "command": "tools/test_smoke_driver.sh .loop/goals/loop-smoke-multi-task/journal.nav", "captures_to": "evidence/tests/invariants.txt"}
    ]
  }
  ```

  Also create `.loop/goals/loop-smoke-multi-task/contract.md` with the same content in markdown (the engine's SKILL.md step 2 references both; the .md is for humans, the .json is for the machine).

- [ ] **Step 4: Commit contract artifacts**

  ```bash
  git add tools/test_smoke_driver.sh .loop/goals/loop-smoke-multi-task/contract.json .loop/goals/loop-smoke-multi-task/contract.md
  git commit -m "feat(smoke): add test fixture and throwaway goal contract for multi-task smoke"
  ```

- [ ] **Step 5: Update tracking.md**

  Flip task 1.1's checkboxes `- [x]` and commit.

---
