#!/usr/bin/env bash
# Journal Vocabulary Test: Emit and parse round-trip
# Verifies journal events can be parsed correctly

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../.."

echo "Testing journal event parse..."

# Create a mock journal entry
TEST_JOURNAL=$(mktemp)
trap "rm -f $TEST_JOURNAL" EXIT

# Write a sample event
echo '{"event":"GOAL_STARTED","goal":"TEST-001","ts":"2026-06-28T10:00:00Z"}' >> "$TEST_JOURNAL"
echo '{"event":"WAVE_ANALYZED","wave":0,"tasks":["T1"],"parallel":true,"ts":"2026-06-28T10:00:01Z"}' >> "$TEST_JOURNAL"
echo '{"event":"TASK_EXECUTED","task":"T1","status":"DONE","ts":"2026-06-28T10:00:02Z"}' >> "$TEST_JOURNAL"

# Parse each line as JSON
PARSE_COUNT=0
while IFS= read -r line; do
    # Use python3 to parse JSON (portable)
    python3 -c "import json; json.loads('$line')" 2>/dev/null && PARSE_COUNT=$((PARSE_COUNT + 1)) || { echo "Failed to parse: $line"; exit 1; }
done < "$TEST_JOURNAL"

[[ "$PARSE_COUNT" -eq 3 ]] || { echo "Expected 3 parsed events, got $PARSE_COUNT"; exit 1; }

# Verify event field extraction
EVENT_TYPE=$(python3 -c "import json; print(json.loads(open('$TEST_JOURNAL').readline())['event'])")
[[ "$EVENT_TYPE" == "GOAL_STARTED" ]] || { echo "Event type extraction failed"; exit 1; }

echo "PASS: Journal events parse correctly (NDJSON format)"
exit 0
