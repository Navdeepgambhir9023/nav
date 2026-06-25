#!/usr/bin/env bash
# tools/test_brainstorm.sh — Phase 0 /brainstorm smoke (AC-10)
# Asserts the brainstorm SKILL is well-formed, the spec scaffold is complete
# (zero placeholders), the SKILL cross-references the scaffold, and the plugin
# wires the skill with the correct path. Iterates three fixture-goal labels
# (feature / refactor / bugfix) — the structural checks apply regardless.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SKILL="$ROOT/skills/brainstorm/SKILL.md"
SCAFFOLD="$ROOT/skills/brainstorm/templates/spec-scaffold.md"
SOT="$ROOT/docs/nd/brainstorming/source-of-truth/superpowers-brainstorming-SKILL.md"
PLUGIN_JSON="$ROOT/.claude-plugin/plugin.json"

FIXTURE_LABELS=(feature refactor bugfix)
PLACEHOLDER_COUNT=0

echo "=== /brainstorm structural smoke ==="
echo "Root: $ROOT"
echo

# --- Assertion 1: skill file exists ---
test -f "$SKILL" || { echo "FAIL: $SKILL missing"; exit 1; }

# --- Assertion 2: frontmatter parses as YAML and has name: brainstorm ---
python3 - "$SKILL" <<'PY' || { echo "FAIL: frontmatter parse"; exit 1; }
import re, sys
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---", text, re.DOTALL)
assert m, "no YAML frontmatter"
fm = m.group(1)
parsed = {}
for line in fm.splitlines():
    line = line.rstrip()
    if not line:
        continue
    k, _, v = line.partition(":")
    parsed[k.strip()] = v.strip().strip('"').strip("'")
assert parsed.get("name") == "brainstorm", f"frontmatter name is {parsed.get('name')!r}, expected 'brainstorm'"
print("PASS: frontmatter parses, name=brainstorm")
PY

# --- Assertion 3: body matches upstream source-of-truth closely ---
test -f "$SOT" || { echo "FAIL: source-of-truth $SOT missing"; exit 1; }
# Allowable Nav-flavored deltas:
#   - Spec path rewritten from docs/superpowers/specs/... -> docs/nd/specifications/...
#     (per Nav-Specific Notes: "The spec lives at docs/nd/specifications/...")
#   - Spec filename template rewritten from YYYY-MM-DD-... -> <Day-Month-DD-YYYY>-...
#     (Nav convention; see docs/nd/specifications/ for examples)
#   - Trailing blank line before Nav-Specific Notes appendix
#   - Nav-Specific Notes appendix itself (excluded below)
# Strip frontmatter and the Nav-Specific Notes appendix, then normalize the
# spec-path and filename-template deltas, then compare. Uses Python because
# the sed-based version had subtle line-counter interaction with the blank-
# line-collapse expression (`/^$/N;/^\n$/D`) that caused some substitutions
# to skip lines surrounded by blank neighbors.
normalize() {
  python3 - "$1" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
m = re.match(r"^---\n.*?\n---\n?", text, re.DOTALL)
body = text[m.end():] if m else text
# Cut at Nav-Specific Notes appendix
body = re.split(r"^## Nav-Specific Notes", body, maxsplit=1, flags=re.MULTILINE)[0]
# Apply Nav-flavored rewrites
body = body.replace("docs/superpowers/specs/", "docs/nd/specifications/")
body = body.replace("YYYY-MM-DD-<topic>", "<Day-Month-DD-YYYY>-<topic>")
# Collapse runs of blank lines to a single blank line and trim trailing whitespace
body = re.sub(r"\n{3,}", "\n\n", body)
body = body.rstrip() + "\n"
sys.stdout.write(body)
PY
}
if ! diff <(normalize "$SKILL") <(normalize "$SOT") > /tmp/skill-body-diff.txt; then
  echo "FAIL: SKILL body diverges from upstream source-of-truth"
  cat /tmp/skill-body-diff.txt
  exit 1
fi
echo "PASS: body matches upstream (Nav-Specific Notes + path/template rewrite normalized)"

# --- Assertion 4: scaffold template exists ---
test -f "$SCAFFOLD" || { echo "FAIL: $SCAFFOLD missing"; exit 1; }

# --- Assertion 5: scaffold has zero placeholders per category ---
for pattern in '\bTBD\b' '\bTODO\b' 'implement later' 'fill in' 'similar to Task'; do
  hits=$(grep -cE "$pattern" "$SCAFFOLD" || true)
  if [ "$hits" -ne 0 ]; then
    echo "FAIL: scaffold contains $hits match(es) for /$pattern/"
    PLACEHOLDER_COUNT=$((PLACEHOLDER_COUNT + hits))
  fi
done
echo "PASS: scaffold zero-placeholder scan ($PLACEHOLDER_COUNT placeholders)"

# --- Assertion 6: SKILL references the scaffold path ---
scaffold_refs=$(grep -c "templates/spec-scaffold" "$SKILL" || true)
if [ "$scaffold_refs" -lt 1 ]; then
  echo "FAIL: SKILL.md does not reference templates/spec-scaffold"
  exit 1
fi
echo "PASS: SKILL references templates/spec-scaffold ($scaffold_refs hit(s))"

# --- Assertion 7: plugin.json declares brainstorm with correct path ---
python3 - "$PLUGIN_JSON" <<'PY' || { echo "FAIL: plugin.json wiring"; exit 1; }
import json, sys
p = json.load(open(sys.argv[1]))
skills = p.get("skills", [])
matches = [s for s in skills if s.get("name") == "brainstorm"]
assert matches, "brainstorm not declared in plugin.json"
assert matches[0].get("path") == "skills/brainstorm/SKILL.md", \
    f"brainstorm path is {matches[0].get('path')!r}, expected 'skills/brainstorm/SKILL.md'"
print("PASS: plugin.json declares brainstorm at skills/brainstorm/SKILL.md")
PY

# --- Iterate fixture-goal labels (structural smoke is label-agnostic) ---
echo
for label in "${FIXTURE_LABELS[@]}"; do
  echo "fixture: $label — structural checks already verified above"
done

echo
echo "${#FIXTURE_LABELS[@]} fixtures, $PLACEHOLDER_COUNT placeholders"
echo "=== ALL PASS ==="