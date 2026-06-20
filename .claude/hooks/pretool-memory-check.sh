#!/usr/bin/env bash
# PreToolUse hook for Write|Edit. Reads .loop/memory/rules.md and warns
# if the planned write path matches a known mistake pattern.
#
# The hook is a SOFT warning — it always exits 0 (allows the write) and
# emits a notice to stderr. The agent is expected to acknowledge the
# warning or override it. Hard-blocking is intentionally avoided because
# the rules are advisory by design (per rules.md format).
#
# Inputs (JSON on stdin):
#   { "tool_name": "Write", "tool_input": { "file_path": "/abs/path" } }
#
# Outputs:
#   - stderr: human-readable warning if a rule matches
#   - exit 0: always (soft warning)

set -euo pipefail

# Read hook input from stdin
INPUT="$(cat)"

TOOL_NAME="$(echo "$INPUT" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("tool_name",""))')"
FILE_PATH="$(echo "$INPUT" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("tool_input",{}).get("file_path",""))')"

# Only act on Write/Edit
if [[ "$TOOL_NAME" != "Write" && "$TOOL_NAME" != "Edit" ]]; then
  exit 0
fi

# No path? Nothing to check.
if [[ -z "$FILE_PATH" ]]; then
  exit 0
fi

# Find the loop-engine repo root (where .loop/ lives) by walking up from
# the file_path. If we can't find it, skip the check.
REPO_ROOT=""
DIR="$(dirname "$FILE_PATH")"
while [[ "$DIR" != "/" && "$DIR" != "." ]]; do
  if [[ -d "$DIR/.loop" ]]; then
    REPO_ROOT="$DIR"
    break
  fi
  DIR="$(dirname "$DIR")"
done

if [[ -z "$REPO_ROOT" ]]; then
  exit 0
fi

RULES_FILE="$REPO_ROOT/.loop/memory/rules.md"
# Note: rules.md is human-readable; the mistake ledger is mistakes.nav (JSON-per-line, append-only).
if [[ ! -f "$RULES_FILE" ]]; then
  exit 0
fi

WARN=0

# Rule R-001: verify parent directory before writing
# Trigger if the parent directory does not exist OR if the path is a
# bare filename (no directory component relative to a known anchor).
PARENT="$(dirname "$FILE_PATH")"
if [[ ! -d "$PARENT" ]]; then
  echo "[memory-hook] WARNING: R-001 — parent directory does not exist: $PARENT" >&2
  echo "[memory-hook]   rule: Verify parent directory before writing." >&2
  echo "[memory-hook]   source mistake: M-001 (wrote Button.jsx to wrong path)." >&2
  WARN=1
fi

# Bare filename (no slash in relative form) — the original mistake
# was a bare "Button.jsx" being resolved against the wrong cwd.
BASENAME="$(basename "$FILE_PATH")"
if [[ "$FILE_PATH" == "$BASENAME" ]]; then
  echo "[memory-hook] WARNING: R-001 — write target is a bare filename; cwd may not be the goal directory." >&2
  echo "[memory-hook]   rule: Verify parent directory before writing." >&2
  WARN=1
fi

# Rule R-002: evidence capture order is /verify's job
# Trigger if writing to a goal's evidence/tests/ directory while a
# source file the evidence would test does not yet exist or has an
# older mtime than the evidence file.
if [[ "$FILE_PATH" == *.loop/goals/*/evidence/tests/* ]]; then
  GOAL_DIR="$(echo "$FILE_PATH" | sed -E 's#(\.loop/goals/[^/]+)/evidence/tests/.*#\1#')"
  # Two cases:
  #   (a) goal's src/ directory does not exist OR is empty
  #       → evidence is being written before any source. Warn.
  #   (b) src/ exists with files
  #       → evidence capture is post-source. No warning.
  if [[ ! -d "$GOAL_DIR/src" ]] || [[ -z "$(find "$GOAL_DIR/src" -type f 2>/dev/null)" ]]; then
    echo "[memory-hook] WARNING: R-002 — writing evidence before any source exists in $GOAL_DIR/src." >&2
    echo "[memory-hook]   rule: Evidence capture order is /verify's job, not the executor's." >&2
    echo "[memory-hook]   source mistake: M-002 (pre-staged echo hello before /verify)." >&2
    WARN=1
  fi
fi

if [[ "$WARN" -eq 1 ]]; then
  echo "[memory-hook] Soft warning only — write is allowed. Acknowledge or override." >&2
fi

exit 0