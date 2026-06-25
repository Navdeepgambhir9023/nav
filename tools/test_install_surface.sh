#!/usr/bin/env bash
# tools/test_install_surface.sh — AC-8 install-surface smoke
#
# Builds an install artifact from System-class files only (per
# DATA_CONTRACT.md) and asserts no Engine-internal paths leak into the
# resulting tarball. This is the shipped-agent install contract: anything
# in the tarball lands in /plugin install nav@nav and is visible to
# end users; anything not in the tarball must not be.
#
# The allowlist is hand-written from DATA_CONTRACT.md's System section —
# not generated — so a contract edit and a test edit are forced to be
# two separate commits.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ARTIFACT="/tmp/nav-install.tar.gz"

# Patterns that MUST NOT appear in the shipped tarball. These are the
# Engine-internal sentinel paths the assertion checks for. They are also
# documented in DATA_CONTRACT.md under "Engine-internal".
LEAK_PATTERNS='docs/nd|\.claude/research|\.claude/visual|kb/README\.md|kb/RULES_GENERATION_SKILL\.md|\.claude/settings\.local\.json'

echo "=== install-surface smoke (AC-8) ==="
echo "Root:    $ROOT"
echo "Artifact: $ARTIFACT"
echo

# --- Build the artifact from the System allowlist ---
# Strategy: assemble a file-list, then a single tar -czf invocation.
# (Append-mode `tar -rzf` does not work on gzipped archives.)
build_artifact() {
  rm -f "$ARTIFACT" /tmp/nav-install.list

  MANIFEST="/tmp/nav-install.list"
  : > "$MANIFEST"

  add() { printf '%s\0' "$1" >> "$MANIFEST"; }

  # Plugin manifest
  add .claude-plugin/plugin.json
  add .claude-plugin/marketplace.json

  # Skills (every SKILL.md plus templates, scaffolds, and engine helpers)
  for skill_dir in "$ROOT"/skills/*/; do
    [ -d "$skill_dir" ] || continue
    skill_name="$(basename "$skill_dir")"
    [ "$skill_name" = "_adapters" ] && continue
    [ -f "$skill_dir/SKILL.md" ] && add "skills/$skill_name/SKILL.md"
    for helper in executor.md wave-analyzer.md verifier.md; do
      [ -f "$skill_dir/$helper" ] && add "skills/$skill_name/$helper"
    done
    while IFS= read -r -d '' sh; do
      add "skills/$skill_name/$(basename "$sh")"
    done < <(find "$skill_dir" -maxdepth 1 -name "*.sh" -print0)
    [ -d "$skill_dir/templates" ] && add "skills/$skill_name/templates"
    [ -d "$skill_dir/scaffolds" ] && add "skills/$skill_name/scaffolds"
  done

  # _adapters/claude-code/README.md
  [ -f "$ROOT/skills/_adapters/claude-code/README.md" ] && \
    add skills/_adapters/claude-code/README.md

  # Hooks (pre-tool wiring)
  add .claude/hooks/pretool-memory-check.sh
  add .claude/settings.json

  # KB framework-authored defaults (System)
  add kb/rules.md
  add kb/principles.md

  # Planning-boundary tooling
  for f in tools/drift_check.py tools/_drift_helpers.py tools/__init__.py; do
    [ -f "$ROOT/$f" ] && add "$f"
  done

  # Self-hosted docs app (excluding node_modules/ and dist/)
  [ -d "$ROOT/apps/web" ] && add apps/web

  # Root docs
  add README.md
  add CLAUDE.md
  add DATA_CONTRACT.md

  # Single tar invocation. Use a null-delimited file list (-T /tmp/list --null)
  # to handle paths with spaces safely. Exclude build output for apps/web
  # (DATA_CONTRACT.md: apps/web excludes node_modules/ and dist/; .fallow/ is
  # listed under Engine-internal "Local-only — never present in shipped install").
  tar -czf "$ARTIFACT" -C "$ROOT" \
    --exclude='apps/web/node_modules' \
    --exclude='apps/web/dist' \
    --exclude='apps/web/.fallow' \
    --null -T "$MANIFEST"

  rm -f "$MANIFEST"
}

build_artifact

# --- Verify the artifact was produced ---
if [ ! -f "$ARTIFACT" ]; then
  echo "FAIL: artifact $ARTIFACT was not produced"
  exit 1
fi
ARTIFACT_BYTES=$(stat -c '%s' "$ARTIFACT")
ENTRY_COUNT=$(tar tzf "$ARTIFACT" | wc -l | tr -d ' ')
echo "Built artifact: $ARTIFACT ($ARTIFACT_BYTES bytes, $ENTRY_COUNT entries)"

# --- Assertion: zero Engine-internal paths ---
echo
echo "Checking for Engine-internal path leaks..."
LEAKS=$(tar tzf "$ARTIFACT" | grep -E "$LEAK_PATTERNS" || true)
if [ -n "$LEAKS" ]; then
  echo "FAIL: Engine-internal paths leaked into the artifact:"
  echo "$LEAKS" | sed 's/^/  /'
  exit 1
fi
echo "PASS: zero Engine-internal path leaks"

# --- Also assert the User class is NOT shipped (regression guard) ---
USER_LEAKS=$(tar tzf "$ARTIFACT" | \
  grep -E '^\.loop/(memory|goals|registry\.json|active)|^\.loop/$' || true)
if [ -n "$USER_LEAKS" ]; then
  echo "FAIL: User-class runtime paths leaked into the artifact:"
  echo "$USER_LEAKS" | sed 's/^/  /'
  exit 1
fi
echo "PASS: zero User-class runtime leaks"

echo
echo "install artifact contains zero Engine-internal paths"
echo "=== ALL PASS ==="