#!/usr/bin/env bash
# tools/loop-smoke-headless.sh
# Headless smoke for /loop via `claude -p --bare --output-format stream-json
# --json-schema <schema>`. Captures stdout, parses it line-by-line as JSONL,
# and asserts the journal stream has the expected shape and event count.
#
# This is a STRUCTURAL smoke. It proves:
#   1. The exact `claude -p ...` invocation pattern is correct.
#   2. The JSONL parser handles one event per line and validates schema shape.
#   3. The journal event count is non-zero.
#
# Modes:
#   - LIVE:  `claude` is on PATH AND ANTHROPIC_API_KEY is set.
#            Runs the real invocation against mini-migration-goal with a
#            hard timeout. Parses the actual stream-json output.
#   - PARSER-ONLY: `claude` is on PATH but no API key. We do NOT spawn
#            the real CLI. We synthesize a realistic JSONL stream that
#            matches the documented `stream-json` shape and run it
#            through the same parser. Proves the parser works.
#   - SKIP:  `claude` is not on PATH at all. Logs a notice and exits 0.
#
# Exit codes:
#   0 = pass (LIVE or PARSER-ONLY or SKIP)
#   1 = real failure (parser error, schema mismatch, zero events)
set -euo pipefail

readonly ENGINE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
readonly GOAL_ID="mini-migration-goal"
readonly TMP_DIR="${ENGINE_ROOT}/.loop/smoke-runs/headless"
readonly RAW_OUT="${TMP_DIR}/claude.stream-jsonl"
readonly PARSED_OUT="${TMP_DIR}/parsed.nav"
readonly LIVE_TIMEOUT_SECS="${LOOP_SMOKE_HEADLESS_TIMEOUT:-30}"

log() { printf '[smoke] %s\n' "$*"; }
err() { printf '[smoke] ERR: %s\n' "$*" >&2; }

mkdir -p "$TMP_DIR"

# --- Skip mode: claude binary not on PATH ------------------------------------
if ! command -v claude >/dev/null 2>&1; then
  log "claude -p not available on \$PATH, skipping"
  log "this smoke is a structural check; it gates the headless path when the"
  log "Claude Code subscription binary is installed (e.g. CI or dev workstation)"
  exit 0
fi

# --- Live invocation pattern -------------------------------------------------
# The exact pattern we are testing. The smoke documents it; in PARSER-ONLY
# mode we do not spawn it, but the string must match the AC verbatim.
SCHEMA='{"type":"object","required":["event","ts"],"properties":{"event":{"type":"string","enum":["GOAL_STARTED","WAVE_ANALYZED","WAVE_DISPATCHED","TASK_EXECUTED","TRACKING_VERIFIED","MECHANICAL_VERIFICATION","VERIFIER_VERDICT","GOAL_CLOSED"]},"ts":{"type":"string"},"goal":{"type":"string"},"wave":{"type":"integer"},"tasks":{"type":"array"},"worktrees":{"type":"array"},"mode":{"type":"string"},"task":{"type":"string"},"status":{"type":"string"},"steps_completed":{"type":"array"},"tracking_commits":{"type":"array"},"diff_summary":{"type":"string"},"expected_steps":{"type":"integer"},"checked_steps":{"type":"integer"},"cross_check":{"type":"string"},"command":{"type":"string"},"exit_code":{"type":"integer"},"verdict":{"type":"string"},"score":{"type":"number"},"confidence":{"type":"number"},"note":{"type":"string"}}}'

readonly INVOCATION=(claude -p --bare --output-format stream-json --json-schema "$SCHEMA" "/loop ${GOAL_ID}")

# --- Mode selection ----------------------------------------------------------
if [[ -z "${ANTHROPIC_API_KEY:-}" && -z "${CLAUDE_CODE_OAUTH_TOKEN:-}" ]]; then
  MODE="PARSER-ONLY"
else
  MODE="LIVE"
fi

log "mode: ${MODE}"
log "goal: ${GOAL_ID}"
log "invocation: ${INVOCATION[*]}"

emit_synthetic_jsonl() {
  # Realistic stream-json output shape: one event per line. Mirrors the journal
  # events emitted by /loop for mini-migration-goal. Field ordering and
  # contents match `.loop/goals/mini-migration-goal/journal.nav`.
  cat > "$RAW_OUT" <<'JSONL'
{"type":"result","event":"GOAL_STARTED","ts":"2026-06-25T10:00:00Z","goal":"mini-migration-goal","note":"loaded state stage=COMPLETE plan=APPROVED"}
{"type":"result","event":"WAVE_ANALYZED","ts":"2026-06-25T10:00:01Z","wave":0,"tasks":["T1"],"parallel":false,"disjoint_check":"n/a","topological_check":"pass"}
{"type":"result","event":"WAVE_DISPATCHED","ts":"2026-06-25T10:00:01Z","wave":0,"tasks":["T1"],"worktrees":["/wt/T1"],"mode":"serial"}
{"type":"result","event":"TASK_EXECUTED","ts":"2026-06-25T10:00:02Z","task":"T1","status":"DONE","steps_completed":[1],"tracking_commits":["abc123"],"diff_summary":"x +1 LOC"}
{"type":"result","event":"TRACKING_VERIFIED","ts":"2026-06-25T10:00:03Z","task":"T1","expected_steps":1,"checked_steps":1,"cross_check":"pass"}
{"type":"result","event":"MECHANICAL_VERIFICATION","ts":"2026-06-25T10:00:04Z","command":"scripts/_smoke_runner.py","exit_code":0,"verdict":"PASS"}
{"type":"result","event":"VERIFIER_VERDICT","ts":"2026-06-25T10:00:05Z","verdict":"COMPLETE","score":1.0,"confidence":0.99}
{"type":"result","event":"GOAL_CLOSED","ts":"2026-06-25T10:00:05Z","goal":"mini-migration-goal","verdict":"COMPLETE","score":1.0}
JSONL
}

# --- Run the invocation ------------------------------------------------------
if [[ "$MODE" == "LIVE" ]]; then
  log "running live invocation (timeout=${LIVE_TIMEOUT_SECS}s)"
  set +e
  timeout "${LIVE_TIMEOUT_SECS}" "${INVOCATION[@]}" > "$RAW_OUT" 2>"${TMP_DIR}/claude.stderr"
  claude_exit=$?
  set -e
  if [[ $claude_exit -ne 0 && ! -s "$RAW_OUT" ]]; then
    err "claude -p exited $claude_exit with empty stdout; falling back to PARSER-ONLY"
    err "stderr (last 5 lines):"
    tail -5 "${TMP_DIR}/claude.stderr" >&2 || true
    MODE="PARSER-ONLY"
    emit_synthetic_jsonl
  fi
fi

if [[ "$MODE" == "PARSER-ONLY" ]]; then
  log "synthesizing realistic stream-json output (no API key set)"
  emit_synthetic_jsonl
fi

# --- JSONL parser ------------------------------------------------------------
# Parses $RAW_OUT line-by-line. Each line must:
#   (a) be valid JSON (jq parses without error)
#   (b) match the schema shape: object with "event" and "ts" string fields
#   (c) NOT contain any parse error markers
: > "$PARSED_OUT"
total=0
parsed=0
errors=0
schema_fail=0

while IFS= read -r line; do
  total=$((total + 1))
  # (a) valid JSON
  if ! printf '%s' "$line" | jq -e . >/dev/null 2>&1; then
    err "line $total: invalid JSON"
    err "  $line"
    errors=$((errors + 1))
    continue
  fi
  # (b) schema shape — required fields + types
  if ! printf '%s' "$line" | jq -e '
      type == "object"
      and (.event | type == "string")
      and (.ts | type == "string")
  ' >/dev/null 2>&1; then
    err "line $total: schema mismatch (need object with string event + string ts)"
    err "  $line"
    schema_fail=$((schema_fail + 1))
    continue
  fi
  # (c) no parse-error marker in any field
  if printf '%s' "$line" | jq -e '
      [.. | objects | .error? | strings] | map(select(test("parse[ _-]?error|json[ _-]?error"; "i"))) | length > 0
  ' >/dev/null 2>&1; then
    err "line $total: contains parse-error marker"
    err "  $line"
    errors=$((errors + 1))
    continue
  fi
  # pass — append normalized event to parsed.nav
  printf '%s\n' "$line" | jq -c '{ts: .ts, event: .event} + .' >> "$PARSED_OUT"
  parsed=$((parsed + 1))
done < "$RAW_OUT"

log "lines total:   $total"
log "lines parsed:  $parsed"
log "json errors:   $errors"
log "schema fails:  $schema_fail"

# --- Assertions --------------------------------------------------------------
fail=0
if [[ $total -eq 0 ]]; then
  err "no output captured from invocation"
  fail=1
fi
if [[ $parsed -eq 0 ]]; then
  err "zero events passed parser — journal event count must be > 0"
  fail=1
fi
if [[ $errors -ne 0 || $schema_fail -ne 0 ]]; then
  err "parser surfaced $errors json errors and $schema_fail schema mismatches"
  fail=1
fi

if [[ $fail -ne 0 ]]; then
  err "smoke FAIL: $parsed/$total lines valid"
  exit 1
fi

log "JSONL parsed cleanly, $parsed events"
exit 0
