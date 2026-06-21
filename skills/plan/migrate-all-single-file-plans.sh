#!/usr/bin/env bash
# migrate-all-single-file-plans.sh — run migrate-single-file-plan.sh across
# every goal under .loop/goals/ that has a legacy plan.md.
#
# Usage: migrate-all-single-file-plans.sh
#
# Skips goals whose state.json.stage is in {CLOSED, BLOCKED, CANCELLED} —
# these are historical artifacts and the founder should explicitly opt in
# if they want them migrated. The script is idempotent: re-running after
# a partial migration picks up where it left off (already-migrated goals
# are reported as SKIP).
#
# Prints a summary: converted N, skipped M, errors K.

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
GOALS_DIR="$REPO_ROOT/.loop/goals"

if [[ ! -d "$GOALS_DIR" ]]; then
  echo "ERROR: $GOALS_DIR not found" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MIGRATE_ONE="$SCRIPT_DIR/migrate-single-file-plan.sh"

if [[ ! -x "$MIGRATE_ONE" ]]; then
  chmod +x "$MIGRATE_ONE"
fi

converted=0
skipped=0
errors=0

for goal_dir in "$GOALS_DIR"/*/; do
  [[ ! -d "$goal_dir" ]] && continue
  goal_id="$(basename "$goal_dir")"
  plan_md="$goal_dir/plan.md"
  plan_dir="$goal_dir/plan"

  # Skip if no plan.md
  if [[ ! -f "$plan_md" ]]; then
    continue
  fi

  # Skip if already migrated (plan/ exists)
  if [[ -d "$plan_dir" ]]; then
    echo "SKIP: $goal_id (already has plan/ folder)"
    skipped=$((skipped + 1))
    continue
  fi

  # Skip closed/blocked/cancelled unless founder passes --include-terminal
  state_file="$goal_dir/state.json"
  if [[ -f "$state_file" && "${1:-}" != "--include-terminal" ]]; then
    stage="$(grep -oE '"stage"[[:space:]]*:[[:space:]]*"[^"]*"' "$state_file" | head -1 | sed -E 's/.*"stage"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/')"
    case "$stage" in
      CLOSED|BLOCKED|CANCELLED|ESCALATED)
        echo "SKIP: $goal_id (terminal stage: $stage — pass --include-terminal to migrate)"
        skipped=$((skipped + 1))
        continue
        ;;
    esac
  fi

  # Migrate
  if "$MIGRATE_ONE" "$goal_id" > /dev/null 2>&1; then
    echo "OK:   $goal_id"
    converted=$((converted + 1))
  else
    echo "FAIL: $goal_id"
    errors=$((errors + 1))
  fi
done

echo ""
echo "Summary: converted=$converted skipped=$skipped errors=$errors"
exit $((errors > 0 ? 1 : 0))
