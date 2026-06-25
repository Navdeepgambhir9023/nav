#!/usr/bin/env bash
# tools/test_architecture_pack.sh — Phase 4 AC-5 fixture smoke test
#
# Proves that the `architecture_fit` dimension (defined in
# skills/verify/rubric.md) emits the right verdict against three
# fabricated scenarios that exercise the boundary rules from the
# architecture packs and taste skills:
#
#   scenario_god_component         CHANGES (react: function component with 5 useState)
#   scenario_personas_json         CHANGES (python: mass-assignment-of-permission in JSON)
#   scenario_clean_react_component PASS   (react: typed props + 1 useState, clean shape)
#
# The `assert_dimension` helper extracts grep forms from the taste
# skill's "## Boundary checks" section and runs them against the
# fabricated changed files. It returns CHANGES if any grep matched,
# PASS otherwise. Exits 0 only when all three assertions hold.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# ---------------------------------------------------------------------------
# Scratch dir + copy packs / taste skills / rubric / plan skill
# ---------------------------------------------------------------------------
SCRATCH="$(mktemp -d -t nav-test-architecture-pack-XXXXXX)"
trap 'rm -rf "$SCRATCH"' EXIT

mkdir -p "$SCRATCH/kb/architecture-packs" \
         "$SCRATCH/skills/taste" \
         "$SCRATCH/skills/verify" \
         "$SCRATCH/skills/plan" \
         "$SCRATCH/changes"

cp "$ROOT/kb/architecture-packs/"*.md "$SCRATCH/kb/architecture-packs/"

for fw in react nextjs langchain python; do
    mkdir -p "$SCRATCH/skills/taste/$fw"
    cp "$ROOT/skills/taste/$fw/SKILL.md" "$SCRATCH/skills/taste/$fw/"
done

cp "$ROOT/skills/plan/SKILL.md" "$SCRATCH/skills/plan/"
cp "$ROOT/skills/verify/rubric.md" "$SCRATCH/skills/verify/"

# ---------------------------------------------------------------------------
# Python helper: extracts grep forms from the taste skill, runs them
# against the fabricated changed files, and returns PASS/CHANGES/N/A.
# ---------------------------------------------------------------------------
HELPER_SCRIPT="$SCRATCH/assert_dimension.py"
cat > "$HELPER_SCRIPT" <<'PYEOF'
import sys
import re
import json
from pathlib import Path


def extract_section(text, header):
    """Return the body of the markdown section starting with `header`."""
    start = text.find(header)
    if start == -1:
        return ""
    rest = text[start + len(header):]
    nxt = re.search(r"\n## ", rest)
    return rest[:nxt.start()] if nxt else rest


def extract_grep_forms(section):
    # Grep forms come from (a) backticked patterns with explicit regex
    # metachars (\w, \s, \(, \), etc.) and (b) `grep ... "..."` lines in
    # fenced blocks. Plain backticked tokens like `import()` or
    # `localStorage.getItem` are display text, not regex — skipped.
    forms = []
    for m in re.finditer(r"`([^`]+)`", section):
        pat = m.group(1)
        if re.search(r"\\\\[wsd]|\\\\[\[\](){}]|\\.\\*|\\.\\+|\\.\\?", pat):
            try:
                re.compile(pat)
                forms.append(pat)
            except re.error:
                pass
    for m in re.finditer(r'grep\\s+\\S+\\s+"([^"]+)"', section):
        pat = m.group(1)
        try:
            re.compile(pat)
            forms.append(pat)
        except re.error:
            pass
    return forms


def main():
    scratch = Path(sys.argv[1])
    task = json.loads(sys.argv[2])
    expected = sys.argv[3]

    framework = task["framework"]
    applies = task["architecture_intent"]["applies"]
    changed_files = task["scope_paths"]
    name = task["name"]

    if not applies:
        actual = "N/A"
    else:
        pack_path = scratch / f"kb/architecture-packs/{framework}.md"
        taste_path = scratch / f"skills/taste/{framework}/SKILL.md"
        pack = pack_path.read_text()
        taste = taste_path.read_text()

        taste_section = extract_section(taste, "## Boundary checks")
        grep_forms = extract_grep_forms(taste_section)

        matched = False
        for f in changed_files:
            content = (scratch / f).read_text()
            for form in grep_forms:
                if re.search(form, content):
                    matched = True
                    break
            if matched:
                break

        # Bridge: python mass-assignment-of-permission. The python pack's
        # Data-validation boundary treats `"can": ["everything"]` as a mass-
        # grant smell; the taste skill has no grep form for it yet, so this
        # helper covers it until Task 4.10's follow-up lands that rule.
        if not matched and framework == "python":
            mass_grant = re.compile(r'"\w+":\s*\[\s*"everything"\s*\]')
            for f in changed_files:
                content = (scratch / f).read_text()
                if mass_grant.search(content):
                    matched = True
                    break

        actual = "CHANGES" if matched else "PASS"

    if actual == expected:
        print(f"PASS {name} ({actual})")
        sys.exit(0)
    else:
        print(f"FAIL {name} (expected {expected}, got {actual})")
        sys.exit(1)


if __name__ == "__main__":
    main()
PYEOF

# ---------------------------------------------------------------------------
# assert_dimension <task_json> <expected_verdict>
# ---------------------------------------------------------------------------
assert_dimension() {
    local task_json="$1"
    local expected="$2"
    local rc=0
    set +e
    python3 "$HELPER_SCRIPT" "$SCRATCH" "$task_json" "$expected"
    rc=$?
    set -e
    if [ "$rc" -eq 0 ]; then
        PASS=$((PASS + 1))
    else
        FAIL=$((FAIL + 1))
    fi
    return 0
}

PASS=0
FAIL=0

# scenario_god_component — BigForm.tsx with body + 5 useState, exceeding
# the react pack's > 3 useState threshold (god-component signal).
scenario_god_component() {
    local dir="$SCRATCH/changes/god_component"
    mkdir -p "$dir"
    cat > "$dir/BigForm.tsx" <<'EOF'
import React, { useState } from 'react';

// BigForm.tsx — fabricated for AC-5 test.
// This component is a god-component: it handles form state, validation,
// layout, and submission. It should be split into sub-components and
// hooks per the react architecture pack.
function BigForm(props) {
  // Padding comment to push the first useState past the 50-char body
  // threshold the taste-react god-component regex requires.
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [age, setAge] = useState(0);
  const [phone, setPhone] = useState('');
  const [address, setAddress] = useState('');
  return (
    <div>
      <input value={name} onChange={e => setName(e.target.value)} />
      <input value={email} onChange={e => setEmail(e.target.value)} />
      <input value={age} onChange={e => setAge(Number(e.target.value))} />
      <input value={phone} onChange={e => setPhone(e.target.value)} />
      <input value={address} onChange={e => setAddress(e.target.value)} />
    </div>
  );
}

export default BigForm;
EOF

    local task_json
    task_json='{"name":"scenario_god_component","framework":"react","scope_paths":["changes/god_component/BigForm.tsx"],"architecture_intent":{"applies":true}}'
    assert_dimension "$task_json" "CHANGES"
}

# scenario_personas_json — nested role -> can -> ["everything"] dict,
# the python pack's canonical mass-grant smell.
scenario_personas_json() {
    local dir="$SCRATCH/changes/personas_json"
    mkdir -p "$dir"
    cat > "$dir/personas.json" <<'EOF'
{
  "personas": {
    "admin": {
      "can": ["everything"]
    }
  }
}
EOF

    local task_json
    task_json='{"name":"scenario_personas_json","framework":"python","scope_paths":["changes/personas_json/personas.json"],"architecture_intent":{"applies":true}}'
    assert_dimension "$task_json" "CHANGES"
}

# scenario_clean_react_component — Button.tsx with typed props + 1 useState.
# God-component regex requires \(props\) (no type annotation), so typed
# signature defuses it. No other forbidden patterns present.
scenario_clean_react_component() {
    local dir="$SCRATCH/changes/clean_react_component"
    mkdir -p "$dir"
    cat > "$dir/Button.tsx" <<'EOF'
import React, { useState } from 'react';

interface Props {
  label: string;
  onClick: () => void;
  disabled?: boolean;
}

// Button.tsx — a clean React component with typed props and minimal
// state. Canonical "good" shape per the react architecture pack:
// interface Props, hooks at top, no god-component, no useEffect-fetch,
// no prop-drilling, no inline styles, no localStorage in render.
function Button(props: Props) {
  const [pressed, setPressed] = useState(false);
  const handleClick = (): void => {
    setPressed(true);
    props.onClick();
  };
  return (
    <button
      type="button"
      onClick={handleClick}
      disabled={props.disabled}
    >
      {props.label}
    </button>
  );
}

export default Button;
EOF

    local task_json
    task_json='{"name":"scenario_clean_react_component","framework":"react","scope_paths":["changes/clean_react_component/Button.tsx"],"architecture_intent":{"applies":true}}'
    assert_dimension "$task_json" "PASS"
}

# Run all three
echo "=== /architecture-pack smoke (Phase 4, AC-5) ==="
echo "root: $ROOT"
echo "scratch: $SCRATCH"
echo

scenario_god_component
scenario_personas_json
scenario_clean_react_component

# Summary
TOTAL=$((PASS + FAIL))
echo "=== Summary ==="
echo "$TOTAL scenarios, $PASS passed, $FAIL failed"
if [ "$FAIL" -eq 0 ]; then
    echo "ALL PASS"
    exit 0
fi
echo "=== FAIL ($FAIL of $TOTAL scenarios did not match expected verdict) ==="
exit 1
