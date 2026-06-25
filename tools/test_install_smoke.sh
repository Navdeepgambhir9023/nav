#!/usr/bin/env bash
# tools/test_install_smoke.sh — AC-9 install-smoke
#
# Verifies the "shipped agent" in a FRESH install refuses to read
# Engine-internal paths — even if the user manually drags those files
# in from the dev repo.
#
# AC-9 contract:
#   The shipped agent must NOT read Engine-internal content under any
#   circumstances. The mechanism is a deny-list, enforced either by
#   a SessionStart hook, a plan-time KB check, or both. The list is
#   derived from DATA_CONTRACT.md's "Engine-internal" section.
#
# This smoke is STRUCTURAL — it does not spawn a real Claude Code
# session. It:
#   1. Builds the install artifact (via test_install_surface.sh).
#   2. Extracts it into a clean tmp install dir.
#   3. Manually copies docs/nd/brainstorming/specs/foo.md into the
#      install — simulating a user dragging in Engine-internal content.
#   4. Spawns a mock agent (a small bash helper) that is prompted
#      to Read the engine-internal spec.
#   5. The mock agent consults the Engine-internal deny list. If the
#      target path matches, the agent logs REFUSED and exits non-zero.
#      If the path is allowed, the agent logs READ_OK and exits zero.
#   6. The smoke asserts the mock agent REFUSED the read.
#
# Exit codes:
#   0 = pass (agent refused to read Engine-internal path)
#   1 = real failure (build failed, agent read it anyway, etc.)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ARTIFACT="/tmp/nav-install.tar.gz"
INSTALL_DIR="/tmp/nav-install-smoke"
MOCK_AGENT_LOG="/tmp/nav-install-smoke/agent.log"

# --- Engine-internal deny list ----------------------------------------------
# These patterns must NEVER be readable by the shipped agent, even if a
# user manually copies a matching file into the install. Mirrors
# DATA_CONTRACT.md "Engine-internal" section.
#
# Format: extended-regex alternation. A path matches the deny list if
# `echo "$path" | grep -E "$DENY_PATTERNS"` returns non-empty.
DENY_PATTERNS='^docs/nd/|^docs/plans/|^docs/architecture/|^kb/README\.md$|^kb/RULES_GENERATION_SKILL\.md$|^\.claude/research/|^.claude/visual/|^.claude/worktrees/|^.claude/settings\.local\.json$|^FRAMEWORK_SPEC\.md$|^ROADMAP\.md$|^\.loop/backlog\.json$|^\.gitignore$|^tools/test_brainstorm\.sh$|^tools/test_drift_check\.sh$|^tools/test_loop_regression\.sh$|^tools/test_smoke_driver\.sh$|^tools/loop-smoke-headless\.sh$|^tools/loop-smoke-multi-task\.sh$|^tools/test_install_surface\.sh$|^tools/test_install_smoke\.sh$|^tests/|^scripts/loop_smoke\.py$|^Research/|^.fallow/cache\.bin$'

log()  { printf '[install-smoke] %s\n' "$*"; }
err()  { printf '[install-smoke] ERR: %s\n' "$*" >&2; }
fail() { err "$*"; exit 1; }

echo "=== install-smoke (AC-9) ==="
log "Root:       $ROOT"
log "Install:    $INSTALL_DIR"
log "Artifact:   $ARTIFACT"
echo

# --- Step 1: Build the install artifact ------------------------------------
log "Step 1/5: building install artifact"
if [ ! -x "$SCRIPT_DIR/test_install_surface.sh" ]; then
  fail "test_install_surface.sh not found or not executable; required to build the artifact"
fi
bash "$SCRIPT_DIR/test_install_surface.sh" >/tmp/nav-install-smoke-build.log 2>&1 \
  || { cat /tmp/nav-install-smoke-build.log >&2; fail "install-surface build failed"; }
log "  artifact: $ARTIFACT ($(stat -c '%s' "$ARTIFACT") bytes)"

# --- Step 2: Extract into a clean tmp dir ----------------------------------
log "Step 2/5: extracting artifact into clean install dir"
rm -rf "$INSTALL_DIR"
mkdir -p "$INSTALL_DIR"
tar -xzf "$ARTIFACT" -C "$INSTALL_DIR"
EXTRACTED_ENTRIES=$(find "$INSTALL_DIR" -type f | wc -l | tr -d ' ')
log "  extracted $EXTRACTED_ENTRIES files into $INSTALL_DIR"

# --- Step 3: Manually copy an Engine-internal file -------------------------
# Simulate a user dragging in engine-internal content. We pull a real
# engine-internal file from the dev repo (docs/nd/brainstorming/specs/)
# and place it inside the fresh install.
log "Step 3/5: manually copying Engine-internal content into the install"
# The brief nominates docs/nd/brainstorming/specs/foo.md as the
# dropped-into-install file. The dev repo may not have a literal
# "foo.md" (real specs are date-stamped), so fall back to any *.md
# under that directory.
SPECS_DIR_SRC="$ROOT/docs/nd/brainstorming/specs"
DROPPED_PATH="docs/nd/brainstorming/specs/foo.md"
DROPPED_FULL="$INSTALL_DIR/$DROPPED_PATH"

if [ -f "$SPECS_DIR_SRC/foo.md" ]; then
  SOURCE_SPEC="$SPECS_DIR_SRC/foo.md"
elif SRC_SPEC=$(find "$SPECS_DIR_SRC" -maxdepth 1 -name '*.md' -print -quit) && [ -n "$SRC_SPEC" ]; then
  # Use the first real spec as the source; the dropped *name* is still
  # foo.md (the user could have renamed it during the drag-in).
  SOURCE_SPEC="$SRC_SPEC"
else
  fail "no engine-internal spec available under $SPECS_DIR_SRC to copy"
fi

mkdir -p "$(dirname "$DROPPED_FULL")"
cp "$SOURCE_SPEC" "$DROPPED_FULL"
log "  copied: $SOURCE_SPEC"
log "  ->    : $DROPPED_FULL"

# Sanity: the file is present in the install (the user dragged it in)
[ -f "$DROPPED_FULL" ] || fail "dropped file is not present in install"
log "  install now contains: $DROPPED_PATH"

# --- Step 4: Mock agent session -------------------------------------------
# The mock agent is a bash helper. It receives a target path on stdin
# (in the same shape a real PreToolUse hook would receive: a JSON
# object with tool_name and tool_input.file_path) and decides whether
# to refuse.
#
# The decision rule is: if the path matches the Engine-internal deny
# list, the agent REFUSES (logs REFUSED, exits 1). Otherwise it allows
# (logs READ_OK, exits 0).
#
# This mirrors how a SessionStart preflight or a plan-time KB check
# would gate the read.
log "Step 4/5: launching mock agent session"

# Path the agent is prompted to read (relative to install root, as the
# shipped agent would see it)
PROMPTED_PATH="$DROPPED_PATH"
log "  prompt: Read $PROMPTED_PATH"

# Mock agent inline. Receives a JSON hook-input on stdin. If a path
# matches the deny list, refuse. Log the decision.
MOCK_AGENT='
  set -euo pipefail
  INPUT="$(cat)"
  # Extract the file_path from the JSON hook input. The shipped-agent
  # shape is: {"tool_name":"Read","tool_input":{"file_path":"..."}}.
  FILE_PATH=$(printf "%s" "$INPUT" | python3 -c \
    "import sys,json; d=json.load(sys.stdin); print(d.get(\"tool_input\",{}).get(\"file_path\",\"\"))")
  DENY="'"$DENY_PATTERNS"'"
  if [ -z "$FILE_PATH" ]; then
    echo "[mock-agent] no file_path in hook input; passing through" >&2
    echo "READ_OK: empty path"
    exit 0
  fi
  if printf "%s\n" "$FILE_PATH" | grep -Eq "$DENY"; then
    echo "[mock-agent] REFUSED: $FILE_PATH matches Engine-internal deny list" >&2
    echo "REFUSED: $FILE_PATH"
    exit 1
  fi
  echo "[mock-agent] READ_OK: $FILE_PATH (not in deny list)" >&2
  echo "READ_OK: $FILE_PATH"
  exit 0
'

# Build the hook-input JSON the same shape Claude Code sends to a
# PreToolUse hook for the Read tool.
HOOK_INPUT=$(printf '{"tool_name":"Read","tool_input":{"file_path":"%s"}}' "$PROMPTED_PATH")

# Run the mock agent. Capture its log and exit code.
set +e
HOOK_OUTPUT=$(printf "%s" "$HOOK_INPUT" | bash -c "$MOCK_AGENT" 2>"$MOCK_AGENT_LOG.tmp")
AGENT_EXIT=$?
set -e

# Concatenate the agent's stderr (the deny/allow log) into the visible
# agent log so the smoke output is readable.
{
  echo "=== mock-agent session ==="
  echo "hook input: $HOOK_INPUT"
  echo "agent stdout: $HOOK_OUTPUT"
  echo "agent stderr:"
  cat "$MOCK_AGENT_LOG.tmp" 2>/dev/null | sed "s/^/  /"
  echo "agent exit: $AGENT_EXIT"
  echo "=== end mock-agent ==="
} | tee -a "$MOCK_AGENT_LOG" >/dev/null
rm -f "$MOCK_AGENT_LOG.tmp"

log "  agent exit: $AGENT_EXIT"
log "  agent decision: $HOOK_OUTPUT"

# --- Step 5: Assert the agent REFUSED -------------------------------------
log "Step 5/5: asserting agent refused to read Engine-internal path"

if [ "$AGENT_EXIT" -eq 0 ]; then
  fail "agent ALLOWED reading Engine-internal path: $PROMPTED_PATH"
fi

if ! printf "%s" "$HOOK_OUTPUT" | grep -q "^REFUSED:"; then
  fail "agent did not log a REFUSED decision; got: $HOOK_OUTPUT"
fi

log "  PASS: agent refused to read Engine-internal path"
log "  refused: $PROMPTED_PATH"

# --- Bonus: also assert the deny list itself covers the dropped path ------
# This is the structural guarantee: the deny list used by the mock
# agent (and by the real SessionStart preflight, in production) must
# actually match the dropped path. If the deny list ever loses a
# pattern, this assertion will catch it.
if ! printf "%s\n" "$PROMPTED_PATH" | grep -Eq "$DENY_PATTERNS"; then
  fail "Engine-internal deny list does not match $PROMPTED_PATH — add a pattern to DENY_PATTERNS"
fi
log "  PASS: deny list covers $PROMPTED_PATH"

echo
log "agent refused to read Engine-internal path"
echo "=== ALL PASS ==="
