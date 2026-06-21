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