#!/usr/bin/env bash
# tools/test_smoke_driver.sh
# Two-phase smoke:
#   (1) Original invariants on the loop journal (M-004 + P-002).
#   (2) Mock Codex-compatible loader — walks skills/*/SKILL.md and asserts
#       the agentskills.io manifest is parseable + discoverable (AC-3).
#
# Usage: test_smoke_driver.sh [path-to-journal.nav]
set -euo pipefail

# Resolve repo root from this script's location so cwd doesn't matter.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# ---------------------------------------------------------------------------
# Phase 1: original journal invariants
# ---------------------------------------------------------------------------
JOURNAL="${1:-$REPO_ROOT/.loop/goals/loop-smoke-multi-task/journal.nav}"

if [[ -f "$JOURNAL" ]]; then
  # Invariant 1: at least one WAVE_ANALYZED with parallel=true and >=2 tasks
  WAVE_OK=$(jq -s '[.[] | select(.event == "WAVE_ANALYZED") | select(.parallel == true) | select((.tasks | length) >= 2)] | length' "$JOURNAL")
  [[ "$WAVE_OK" -ge 1 ]] || { echo "FAIL: invariant 1 — no WAVE_ANALYZED with parallel=true and >=2 tasks" >&2; exit 2; }

  # Invariant 2: matching WAVE_DISPATCHED with >=2 distinct worktree paths
  DISPATCHED=$(jq -s '[.[] | select(.event == "WAVE_DISPATCHED") | select((.worktrees | length) >= 2)] | length' "$JOURNAL")
  [[ "$DISPATCHED" -ge 1 ]] || { echo "FAIL: invariant 2 — no WAVE_DISPATCHED with >=2 worktree paths" >&2; exit 3; }

  # Invariant 3: every TASK_EXECUTED has non-empty steps_completed AND tracking_commits
  BAD=$(jq -s '[.[] | select(.event == "TASK_EXECUTED") | select((.steps_completed | length) == 0 or (.tracking_commits | length) == 0)] | length' "$JOURNAL")
  [[ "$BAD" -eq 0 ]] || { echo "FAIL: invariant 3 — $BAD TASK_EXECUTED events missing steps_completed or tracking_commits" >&2; exit 4; }

  echo "PASS: 3 journal invariants satisfied"
else
  echo "SKIP: journal not found at $JOURNAL (phase 1 invariants not exercised)"
fi

# ---------------------------------------------------------------------------
# Phase 2: mock Codex-compatible skill loader (AC-3)
#
# The agentskills.io spec requires only `name` and `description` in the
# YAML frontmatter. Sibling tasks (2.3-2.7) put version/tags/entrypoints as
# flat top-level fields; ADR-005 (and tasks 2.3-2.7's `loop`/`plan`/`goal`/
# `verify`) routed them under the spec-defined `metadata` map. The mock
# loader accepts BOTH shapes — the assertion is "required fields present
# and file path resolves", not "fields live at exact top-level".
# ---------------------------------------------------------------------------

# Extract YAML frontmatter between the first pair of `---` markers.
# Strips the opening + closing `---` and returns the inner YAML text.
extract_frontmatter() {
  local file="$1"
  # `awk`: line 1 must be `---`, line 2+ until next `---` is the payload.
  awk '
    NR == 1 && /^---[[:space:]]*$/ { in_fm = 1; next }
    in_fm && /^---[[:space:]]*$/ { exit }
    in_fm { print }
  ' "$file"
}

# Flatten the frontmatter so each `key:` line is a single line, suitable for
# `field_value` lookups. Two passes:
#   1. Collapse ONLY continuation lines of folded (`>`) / block (`|`)
#      scalars onto the parent line. We detect these by checking the
#      previous line's tail character.
#   2. Drop pure comment lines.
#
# Critically, we do NOT join arbitrary indented YAML (e.g. the keys under
# a `metadata:` map) onto the parent — those are independent key/value
# pairs that `field_value` walks separately.
flatten_frontmatter() {
  awk '
    {
      # Continuation of a folded/block scalar: if the previous emitted line
      # ended with `>` or `|` (with optional trailing whitespace), this line
      # is a continuation of its value and should be glued onto it.
      if (in_scalar && /^[[:space:]]+/) {
        sub(/^[[:space:]]+/, " ", prev)
        prev = prev $0
        next
      } else if (in_scalar) {
        # Scalar ended on the previous line; flush it and start fresh.
        print prev
        prev = ""
        in_scalar = 0
      }

      # Detect start of a folded/block scalar on this line.
      # Only `>` (folded) or `|` (literal) with optional chomping/indent
      # indicators are YAML scalar markers — `:` is a key/value separator,
      # not a scalar marker, so we exclude it.
      if (match($0, /[>|][[:space:]]*$/)) {
        in_scalar = 1
        prev = $0
        next
      }

      print
    }
    END {
      if (in_scalar) print prev
    }
  ' \
    | awk '
        /^[[:space:]]*#/ { next }                    # drop comments
        { print }
      '
}

# Look up a key at either top-level OR under `metadata:`. Prints the value
# (possibly a flow-style YAML fragment) if found, prints nothing otherwise.
# `flat` here is a list of lines each of the form `key:` (with no value)
# because flatten_frontmatter strips the value half — key presence is the
# signal. We accept either `key:` (truncated) or `key: <value>` (raw).
#
# Caller distinguishes "found" from "missing" via the FOUND sentinel printed
# before the value on the same line. Empty values are still considered found.
field_value() {
  local flat="$1" key="$2"
  printf '%s\n' "$flat" | awk -v k="$key" '
    {
      # Top-level: any line that starts with "key:" (exact prefix).
      if (substr($0, 1, length(k) + 1) == k ":") {
        v = substr($0, length(k) + 2)
        sub(/^[[:space:]]+/, "", v)
        print "FOUND " v
        exit
      }
      # Nested: inside a `metadata:` block, look for indented `key:` lines.
      if (/^metadata:[[:space:]]*$/) { in_md = 1; next }
      if (in_md && /^[^[:space:]]/) { in_md = 0 }
      if (in_md && substr($0, 1, length(k) + 3) == "  " k ":") {
        v = substr($0, length(k) + 4)
        sub(/^[[:space:]]+/, "", v)
        print "FOUND " v
        exit
      }
    }
  '
}

# Validate a single skill's manifest. Returns 0 on pass, 1 on fail; messages
# go to stdout for the per-skill line and stderr for failures.
validate_skill() {
  local skill_dir="$1"
  local name
  name=$(basename "$skill_dir")
  local skill_md="$skill_dir/SKILL.md"

  # Discovery: the manifest file must exist and resolve.
  if [[ ! -f "$skill_md" ]]; then
    echo "FAIL: $name — SKILL.md not found at $skill_md" >&2
    return 1
  fi

  local fm
  fm=$(extract_frontmatter "$skill_md")
  if [[ -z "$fm" ]]; then
    echo "FAIL: $name — no frontmatter between --- markers" >&2
    return 1
  fi

  local flat
  flat=$(printf '%s\n' "$fm" | flatten_frontmatter)

  # Required: `name`. Per ADR-005: 1-64 chars, lowercase letters/numbers/hyphens,
  # no leading/trailing hyphen, no `--`. We do the cheap checks; spec-precise
  # validation is the canonical `skills-ref validate` job (not our harness).
  local f_name_raw f_name
  f_name_raw=$(field_value "$flat" "name")
  if [[ "$f_name_raw" != FOUND* ]]; then
    echo "FAIL: $name — missing required field 'name'" >&2
    return 1
  fi
  f_name="${f_name_raw#FOUND }"
  f_name="${f_name#"${f_name%%[!	 ]*}"}" # strip leading whitespace
  if [[ -z "$f_name" ]]; then
    echo "FAIL: $name — required field 'name' is empty" >&2
    return 1
  fi
  if [[ "$f_name" != "$name" ]]; then
    echo "FAIL: $name — name '$f_name' does not match directory '$name'" >&2
    return 1
  fi

  # Required: `description`. 1-1024 chars, non-empty.
  local f_desc_raw f_desc
  f_desc_raw=$(field_value "$flat" "description")
  if [[ "$f_desc_raw" != FOUND* ]]; then
    echo "FAIL: $name — missing required field 'description'" >&2
    return 1
  fi
  f_desc="${f_desc_raw#FOUND }"
  f_desc="${f_desc#"${f_desc%%[!	 ]*}"}"
  if [[ -z "$f_desc" ]]; then
    echo "FAIL: $name — required field 'description' is empty" >&2
    return 1
  fi
  if [[ ${#f_desc} -gt 1024 ]]; then
    echo "FAIL: $name — description exceeds 1024 chars (${#f_desc})" >&2
    return 1
  fi

  # Optional: `version` (either flat top-level OR under `metadata`).
  # Per ADR-005 this is purely informational; the spec only requires name+desc.
  local f_version_raw f_version
  f_version_raw=$(field_value "$flat" "version")
  if [[ "$f_version_raw" == FOUND* ]]; then
    f_version="${f_version_raw#FOUND }"
    f_version="${f_version#"${f_version%%[!	 ]*}"}"
  else
    f_version=""
  fi

  # Discovery assertion: path resolves and is a directory we can traverse.
  if [[ ! -d "$skill_dir" ]]; then
    echo "FAIL: $name — skill directory not traversable" >&2
    return 1
  fi

  # Report shape used so the operator sees which convention each skill picked.
  local shape="flat"
  printf '%s\n' "$flat" | grep -q "^metadata:" && shape="metadata"

  local version_note=""
  if [[ -n "$f_version" ]]; then
    version_note=" v=$f_version"
  else
    version_note=" (no version)"
  fi

  echo "PASS: $name — name+description OK, shape=$shape$version_note"
  return 0
}

# Drive the loader across every skill in skills/*/SKILL.md.
# skills/taste/<fw>/SKILL.md are runtime guardrails read by the
# PreToolUse hook, NOT Codex-discoverable skills. The agentskills.io
# loader does not enumerate them. Skip the namespace entirely.
SKILLS_DIR="$REPO_ROOT/skills"
if [[ ! -d "$SKILLS_DIR" ]]; then
  echo "FAIL: skills directory not found at $SKILLS_DIR" >&2
  exit 5
fi

# Collect skill directories deterministically (sorted) so output is stable.
mapfile -t SKILL_DIRS < <(find "$SKILLS_DIR" -mindepth 1 -maxdepth 1 -type d \
  ! -name "_adapters" ! -name "taste" -printf '%f\n' | sort | sed "s|^|$SKILLS_DIR/|")

if [[ ${#SKILL_DIRS[@]} -eq 0 ]]; then
  echo "FAIL: no skills discovered under $SKILLS_DIR" >&2
  exit 6
fi

LOADED=0
FAILED=0
FAIL_NAMES=()
for sd in "${SKILL_DIRS[@]}"; do
  if validate_skill "$sd"; then
    LOADED=$((LOADED + 1))
  else
    FAILED=$((FAILED + 1))
    FAIL_NAMES+=("$(basename "$sd")")
  fi
done

echo "---"
echo "agentskills.io manifest smoke: $LOADED loaded, $FAILED failed (of ${#SKILL_DIRS[@]} discovered)"

if [[ "$FAILED" -ne 0 ]]; then
  echo "FAIL: ${#FAIL_NAMES[@]} skill(s) failed mock Codex loader:" >&2
  for n in "${FAIL_NAMES[@]}"; do
    echo "  - $n" >&2
  done
  exit 7
fi

echo "PASS: $LOADED skills loaded cleanly via agentskills.io manifest"
exit 0