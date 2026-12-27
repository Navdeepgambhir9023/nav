#!/usr/bin/env bash
# Stop hook — the verification gate (FRAMEWORK_SPEC I3/I7).
#
# Refuses to let a session end while the active goal's contract is
# unverified. This is the mechanism behind Nav's central claim: an agent
# cannot claim "done" and walk away, because the harness itself checks
# state.json before honouring the stop.
#
# Unlike pretool-memory-check.sh (a soft warning that always exits 0),
# this hook HARD BLOCKS. That asymmetry is deliberate: rules are advisory,
# the completion gate is not.
#
# Inputs (JSON on stdin):
#   { "hook_event_name": "Stop", "stop_hook_active": false, "cwd": "/abs/path" }
#
# Outputs:
#   - exit 0: allow the session to end
#   - exit 2: BLOCK the stop; stderr is fed back to the agent as the reason
#
# Loop safety: `stop_hook_active` is true when this hook already blocked
# once and the agent is trying to stop again. We allow the second stop so
# a founder is never trapped in an unbreakable loop — the gate surfaces
# the problem, it does not hold the session hostage.

set -uo pipefail

INPUT="$(cat)"

python3 - "$INPUT" <<'PYEOF'
import json
import os
import subprocess
import sys

raw = sys.argv[1] if len(sys.argv) > 1 else "{}"
try:
    hook = json.loads(raw) if raw.strip() else {}
except json.JSONDecodeError:
    hook = {}


def allow(_msg=""):
    sys.exit(0)


def block(reason):
    sys.stderr.write("NAV VERIFICATION GATE — stop refused\n\n" + reason + "\n")
    sys.exit(2)


# Bounded: if we already blocked once, let the founder out.
if hook.get("stop_hook_active"):
    allow()

cwd = hook.get("cwd") or os.getcwd()

# Walk up to the project root (the dir that owns .loop/).
root = None
d = os.path.abspath(cwd)
while True:
    if os.path.isdir(os.path.join(d, ".loop")):
        root = d
        break
    parent = os.path.dirname(d)
    if parent == d:
        break
    d = parent

# Not a Nav project — nothing to gate.
if root is None:
    allow()

active_path = os.path.join(root, ".loop", "active")
if not os.path.isfile(active_path):
    allow()

with open(active_path) as fh:
    goal_id = fh.read().strip()

# No active goal — nothing in flight.
if not goal_id or goal_id in ("null", "none"):
    allow()

goal_dir = os.path.join(root, ".loop", "goals", goal_id)
if not os.path.isdir(goal_dir):
    block(
        f".loop/active points at '{goal_id}' but {goal_dir} does not exist.\n"
        "The engine state is inconsistent. Run `bin/nav-doctor`, then either\n"
        "restore the goal directory or clear .loop/active."
    )

state_path = os.path.join(goal_dir, "state.json")
if not os.path.isfile(state_path):
    # /goal has written the contract but nothing is planned or built yet, so
    # there is no "done" to check. The agent may stop and talk to the human.
    started = ("plan", "plan.md", "journal.nav", "evidence")
    if not any(os.path.exists(os.path.join(goal_dir, name)) for name in started):
        allow()
    block(
        f"Goal '{goal_id}' is active but has no state.json.\n"
        "The engine cannot prove anything about this goal. Run /nav:loop to\n"
        "rebuild state, or close the goal via the registry."
    )

try:
    with open(state_path) as fh:
        state = json.load(fh)
except (json.JSONDecodeError, OSError) as exc:
    block(f"Goal '{goal_id}' has an unreadable state.json: {exc}")

stage = (state.get("stage") or "").upper()

# Terminal states the founder owns. Ending the session here is correct.
if stage in ("CLOSED", "CANCELLED"):
    allow()

# BLOCKED / ESCALATED need a human decision — stopping is the right move.
if state.get("blocked"):
    allow()

# Planned but not started: nothing has been built, so nothing to verify.
if stage in ("PLAN", "PLAN_COMPLETE"):
    allow()

# A recorded pause (see skills/loop/SKILL.md, "Check interrupt signal").
if str(state.get("control") or "").upper() == "PAUSE":
    allow()

verify_gate = ((state.get("gates") or {}).get("verify") or "").upper()

if verify_gate != "COMPLETE":
    shown = verify_gate or "not run"
    block(
        f"Goal '{goal_id}' is still open and its verification gate is {shown}.\n\n"
        "state.json gates.verify must be COMPLETE before this session can end.\n"
        "Run /nav:verify to get a fresh verdict. If it returns INCOMPLETE or\n"
        "UNVERIFIED, that verdict is the work remaining — do not stop on it.\n\n"
        "If you genuinely need to stop mid-goal, set state.control to PAUSE or\n"
        "write state.blocked{class,reason} first, so the pause is recorded\n"
        "rather than silent."
    )

# gates.verify == COMPLETE. Now: is that verdict still true?
# Stale evidence is not evidence (see skills/verify/SKILL.md).
verification = os.path.join(goal_dir, "evidence", "verification.md")
if not os.path.isfile(verification):
    block(
        f"Goal '{goal_id}' claims gates.verify=COMPLETE but\n"
        "evidence/verification.md does not exist. A verdict without a report\n"
        "is not a verdict. Run /nav:verify."
    )

verified_at = os.path.getmtime(verification)

# Any source file touched since the verdict invalidates it. Scope the check
# to the working tree via git; .loop/ is engine bookkeeping, not source.
try:
    # --untracked-files=all matters: the default ("normal") collapses an
    # untracked directory to "?? src/", which would hide every new source
    # file inside it from the freshness comparison below.
    out = subprocess.run(
        ["git", "-C", root, "status", "--porcelain", "--untracked-files=all"],
        capture_output=True,
        text=True,
        timeout=10,
    )
    changed = [] if out.returncode != 0 else out.stdout.splitlines()
except (OSError, subprocess.SubprocessError):
    changed = []

stale = []
for line in changed:
    path = line[3:].strip() if len(line) > 3 else ""
    if not path or path.startswith(".loop/"):
        continue
    # Rename entries look like "old -> new"; take the destination.
    if " -> " in path:
        path = path.split(" -> ", 1)[1]
    full = os.path.join(root, path.strip('"'))
    try:
        if os.path.isfile(full) and os.path.getmtime(full) > verified_at:
            stale.append(path)
    except OSError:
        continue

if stale:
    listing = "\n".join(f"  - {p}" for p in sorted(stale)[:10])
    more = f"\n  ... and {len(stale) - 10} more" if len(stale) > 10 else ""
    block(
        f"Goal '{goal_id}' passed verification, but source has changed since.\n\n"
        f"evidence/verification.md is older than:\n{listing}{more}\n\n"
        "The COMPLETE verdict describes code that no longer exists. Re-run\n"
        "/nav:verify against the current tree."
    )

allow()
PYEOF
