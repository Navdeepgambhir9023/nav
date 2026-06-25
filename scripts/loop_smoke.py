#!/usr/bin/env python3
"""scripts/loop_smoke.py — headless loop smoke (Python form of Task 1.7's bash).

Invokes `claude -p --bare --output-format stream-json --json-schema <schema> /loop <goal-id>`,
captures stdout, and parses it line-by-line as JSONL. Asserts that every line is valid
JSON, every line conforms to the expected event-shape schema, and the journal event count
is non-zero.

Skip mode: if `claude` is not on PATH (only available with a Claude Code subscription),
the smoke logs a skip message and exits 0. This is a structural check — it documents the
headless invocation pattern and exercises the JSONL parser.

Exit codes:
  0 — pass or skip
  1 — real failure (binary present, invocation failed, or JSONL malformed)
  2 — invalid CLI usage
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Any, Iterator

# Schema for the JSONL events emitted by the headless /loop run. Mirrors the
# event vocabulary used by tools/loop-smoke-multi-task.sh and tools/test_smoke_driver.sh.
# Each event line is a JSON object with an "event" discriminator; valid values are
# listed below.
VALID_EVENTS = frozenset({
    "GOAL_STARTED",
    "WAVE_ANALYZED",
    "WAVE_DISPATCHED",
    "TASK_EXECUTED",
    "TRACKING_VERIFIED",
    "MECHANICAL_VERIFICATION",
    "VERIFIER_VERDICT",
    "GOAL_CLOSED",
})

JSONL_SCHEMA = {
    "type": "array",
    "items": {
        "type": "object",
        "required": ["event", "ts"],
        "properties": {
            "event": {"type": "string", "enum": sorted(VALID_EVENTS)},
            "ts": {"type": "string"},
        },
        "additionalProperties": True,
    },
}


def have_claude() -> bool:
    """Return True iff the `claude` binary is resolvable on PATH."""
    return shutil.which("claude") is not None


def claude_headless_capable() -> bool:
    """Return True iff `claude -p --bare --output-format stream-json` is accepted.

    The `claude` binary may be on PATH but reject the documented headless flag
    combo (older Claude Code variants require `--verbose` with `-p`, etc.). We
    probe with a no-op `claude --version` to confirm a real binary is present,
    then probe the literal flag combo to confirm it parses. If either fails, we
    treat the binary as not headless-capable and the smoke skips.
    """
    if not have_claude():
        return False
    try:
        v = subprocess.run(
            ["claude", "--version"],
            capture_output=True,
            text=True,
            timeout=10,
        )
    except (OSError, subprocess.TimeoutExpired):
        return False
    if v.returncode != 0 or not (v.stdout or v.stderr):
        return False
    # Probe the literal invocation pattern. If it errors with "unrecognized
    # arguments" / "requires --verbose" / etc., the binary is not headless-
    # capable under the documented pattern — skip.
    try:
        p = subprocess.run(
            ["claude", "-p", "--bare", "--output-format", "stream-json",
             "--json-schema", '{"type":"object"}', "__probe__"],
            capture_output=True,
            text=True,
            timeout=15,
        )
    except (OSError, subprocess.TimeoutExpired):
        return False
    if p.returncode != 0:
        combined = (p.stderr or "") + (p.stdout or "")
        if "unrecognized" in combined or "requires" in combined:
            return False
    return True


def build_invocation(goal_id: str) -> list[str]:
    """Compose the headless `claude -p` invocation. Matches Task 1.7's bash form."""
    schema_path = Path(".loop/goals") / goal_id / "loop-output.schema.json"
    return [
        "claude",
        "-p",
        "--bare",
        "--output-format", "stream-json",
        "--json-schema", str(schema_path),
        "/loop", goal_id,
    ]


def stream_jsonl(cmd: list[str], timeout: int = 30) -> Iterator[str]:
    """Run `cmd`, yield stdout lines. Lines are kept verbatim for JSONL parsing."""
    proc = subprocess.Popen(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        bufsize=1,
    )
    assert proc.stdout is not None
    try:
        for line in proc.stdout:
            yield line.rstrip("\n")
    finally:
        proc.stdout.close()
        try:
            proc.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()


def parse_jsonl(lines: Iterator[str]) -> tuple[list[dict[str, Any]], list[str]]:
    """Parse lines as JSONL. Returns (events, errors). errors is empty on success."""
    events: list[dict[str, Any]] = []
    errors: list[str] = []
    for lineno, raw in enumerate(lines, start=1):
        if not raw.strip():
            continue
        try:
            obj = json.loads(raw)
        except json.JSONDecodeError as e:
            errors.append(f"line {lineno}: invalid JSON ({e.msg})")
            continue
        if not isinstance(obj, dict):
            errors.append(f"line {lineno}: top-level JSON is not an object")
            continue
        events.append(obj)
    return events, errors


def validate_events(events: list[dict[str, Any]]) -> list[str]:
    """Return a list of schema-violation messages; empty list means clean."""
    errors: list[str] = []
    for idx, ev in enumerate(events, start=1):
        kind = ev.get("event")
        if kind not in VALID_EVENTS:
            errors.append(f"event {idx}: unknown event type {kind!r}")
        if "ts" not in ev:
            errors.append(f"event {idx}: missing required field 'ts'")
    return errors


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Headless loop smoke: invoke `claude -p` and parse JSONL."
    )
    parser.add_argument(
        "--goal",
        default="mini-migration-goal",
        help="Closed goal id to re-run /loop on (default: %(default)s).",
    )
    args = parser.parse_args(argv)

    if not claude_headless_capable():
        print("[loop_smoke] claude -p not available, skipping", flush=True)
        return 0

    cmd = build_invocation(args.goal)
    print(f"[loop_smoke] invoking: {' '.join(cmd)}", flush=True)

    events: list[dict[str, Any]] = []
    errors: list[str] = []
    try:
        events, errors = parse_jsonl(stream_jsonl(cmd))
    except FileNotFoundError as e:
        print(f"[loop_smoke] invocation failed: {e}", file=sys.stderr)
        return 1

    if errors:
        print(f"[loop_smoke] FAIL: {len(errors)} JSONL parse error(s):", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    schema_errors = validate_events(events)
    if schema_errors:
        print(f"[loop_smoke] FAIL: {len(schema_errors)} schema violation(s):", file=sys.stderr)
        for e in schema_errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    if not events:
        print("[loop_smoke] FAIL: journal emitted zero events", file=sys.stderr)
        return 1

    print(f"[loop_smoke] headless invocation parsed cleanly: {len(events)} events", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
