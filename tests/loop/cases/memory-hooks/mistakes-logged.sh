#!/usr/bin/env bash
# Memory Hooks Test: Mistakes logging
# Verifies mistakes are appended to mistakes.nav

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing mistakes logging..."

MISTAKES_FILE="$SCRIPT_DIR/../../../../.loop/memory/mistakes.nav"

# Verify mistakes file uses .nav extension (NDJSON-style)
[[ -f "$MISTAKES_FILE" ]] || { echo "mistakes.nav not found"; exit 1; }

# Verify format: one JSON per line
LINE_COUNT=$(wc -l < "$MISTAKES_FILE")
[[ "$LINE_COUNT" -gt 0 ]] || { echo "mistakes.nav is empty"; exit 1; }

# Verify each line is valid JSON
python3 -c "
import json, sys
for line in open('$MISTAKES_FILE'):
    line = line.strip()
    if line:
        json.loads(line)
" || { echo "mistakes.nav contains invalid JSON"; exit 1; }

# Verify required fields in entries
python3 -c "
import json, sys
required = ['id', 'ts', 'kind', 'summary']
for line in open('$MISTAKES_FILE'):
    line = line.strip()
    if line:
        entry = json.loads(line)
        for field in required:
            if field not in entry:
                print(f'Missing field: {field}')
                sys.exit(1)
" || exit 1

echo "PASS: mistakes.nav format validated"
echo "  $LINE_COUNT entries, all valid JSON with required fields"
exit 0
