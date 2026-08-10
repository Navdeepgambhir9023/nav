"""
Planning-boundary drift check (spec Section 1.3, AC-11).

Pure function of file contents and mtimes — no LLM, no network.

Public API:
  check_spec_contract(goal_dir, contract_path, project_dir, phase) -> (bool, drift|None)
  check_plan_contract(plan_overview_path, contract_path) -> (bool, drift|None)
  check_phase_file_task(plan_dir) -> (bool, drift|None)

CLI:
  python3 tools/drift_check.py [--phase=plan|verify] <goal_dir>
    Exit 0 — all checks passed
    Exit 1 — a check raised (tool bug); no drift was detected
    Exit 2 — drift detected (takes precedence over exit 1)
    Exit 64 — usage error
  PASS/FAIL lines and the summary go to stdout; ERROR lines go to stderr.

Evidence is only existence-checked at `--phase=verify`: at plan time none
exists yet, so checking then made every contract declaring evidence — which
skills/goal/SKILL.md requires — unsatisfiable exactly when /plan runs this.

Path resolution rules (consolidated, applies to all three checks):
  - Absolute paths are taken as-is.
  - Paths starting with `kb/` resolve against the project root — the
    directory that owns `.loop/`, discovered by walking up from goal_dir.
  - Everything else resolves against goal_dir (spec_contract) or plan_dir
    (phase_file_task), per the brief.

`verification_method.command` is split on whitespace via shlex; only the first
token (the executable) is existence-checked. Plain PATH names (`python3`,
`node`, etc.) are not verified. The command is never shell-eval'd.
"""
from __future__ import annotations

import sys
from pathlib import Path
from typing import Optional

# When run as a script (`python3 tools/drift_check.py ...`) we need the repo
# root on sys.path so `tools._drift_helpers` resolves. When imported as a
# package, sys.path already has what we need.
if __name__ == "__main__":
    _HERE = Path(__file__).resolve().parent.parent  # repo root
    if str(_HERE) not in sys.path:
        sys.path.insert(0, str(_HERE))

from tools._drift_helpers import (
    accept_nouns,
    command_executable,
    evidence_paths,
    load_contract,
    mandatory_criteria,
    parse_cli_args,
    parse_frontmatter,
    phase_step_text,
    project_root,
    resolve_path,
)


# ---------------------------------------------------------------------------
# Check 1: spec <-> contract
# ---------------------------------------------------------------------------

def check_spec_contract(
    goal_dir: Path,
    contract_path: Path,
    project_dir: Path,
    phase: str = "plan",
) -> tuple[bool, Optional[dict]]:
    contract = load_contract(contract_path)
    for c in mandatory_criteria(contract):
        cid = c.get("id", "<unknown>")

        if phase == "verify":
            for raw in evidence_paths(c):
                if not resolve_path(raw, goal_dir, project_dir).exists():
                    return False, {
                        "check": "spec_contract",
                        "criterion_id": cid,
                        "file": str(raw),
                        "description": (
                            f"mandatory criterion {cid} declares evidence that "
                            f"does not exist: {raw}"
                        ),
                    }

        vm = c.get("verification_method")
        cmd = None
        if isinstance(vm, dict):
            cmd = vm.get("command") or vm.get("verification_target")
        elif isinstance(vm, str):
            cmd = vm
        if not cmd:
            cmd = c.get("verification_target") or c.get("verification_command")
        exe = command_executable(cmd or "")
        if exe and ("/" in exe or exe.startswith(".")):
            if not resolve_path(exe, goal_dir, project_dir).exists():
                return False, {
                    "check": "spec_contract",
                    "criterion_id": cid,
                    "file": exe,
                    "description": (
                        f"mandatory criterion {cid} verification command "
                        f"references missing executable: {exe}"
                    ),
                }
    return True, None


# ---------------------------------------------------------------------------
# Check 2: plan <-> contract
# ---------------------------------------------------------------------------

def check_plan_contract(
    plan_overview_path: Path,
    contract_path: Path,
) -> tuple[bool, Optional[dict]]:
    fm = parse_frontmatter(plan_overview_path)
    tasks = fm.get("tasks") or []
    contract = load_contract(contract_path)
    mandatory_ids = {c.get("id") for c in mandatory_criteria(contract)}

    covered: set[str] = set()
    for t in tasks:
        for cid in (t.get("covers_criteria") or []):
            covered.add(cid)
            if cid not in mandatory_ids:
                return False, {
                    "check": "plan_contract",
                    "criterion_id": cid,
                    "file": str(plan_overview_path),
                    "description": (
                        f"task {t.get('id', '?')} covers criterion {cid} which "
                        f"is not a mandatory criterion in the contract"
                    ),
                }

    missing = mandatory_ids - covered
    if missing:
        cid = sorted(missing)[0]
        return False, {
            "check": "plan_contract",
            "criterion_id": cid,
            "file": str(plan_overview_path),
            "description": (
                f"mandatory criterion {cid} is not covered by any task's "
                f"covers_criteria"
            ),
        }
    return True, None


# ---------------------------------------------------------------------------
# Check 3: phase file <-> task
# ---------------------------------------------------------------------------

def check_phase_file_task(plan_dir: Path) -> tuple[bool, Optional[dict]]:
    overview = plan_dir / "00-overview.md"
    if not overview.exists():
        return False, {
            "check": "phase_file_task",
            "criterion_id": "",
            "file": str(overview),
            "description": f"00-overview.md not found in plan_dir: {plan_dir}",
        }
    fm = parse_frontmatter(overview)
    tasks = fm.get("tasks") or []

    for t in tasks:
        tid = t.get("id", "?")
        phase_rel = t.get("phase_file")
        if not phase_rel:
            return False, {
                "check": "phase_file_task",
                "task_id": tid,
                "criterion_id": tid,
                "file": str(overview),
                "description": f"task {tid} has no phase_file field",
            }
        phase_path = plan_dir / phase_rel
        if not phase_path.exists():
            return False, {
                "check": "phase_file_task",
                "task_id": tid,
                "criterion_id": tid,
                "file": str(phase_path),
                "description": f"task {tid} references missing phase_file: {phase_rel}",
            }
        step_text = phase_step_text(phase_path).lower()
        for noun in accept_nouns(t.get("acceptance") or ""):
            if noun.lower() not in step_text:
                return False, {
                    "check": "phase_file_task",
                    "task_id": tid,
                    "criterion_id": tid,
                    "file": str(phase_path),
                    "description": (
                        f"task {tid} acceptance noun '{noun}' is not mentioned "
                        f"in any phase_file step"
                    ),
                }
    return True, None


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------

def _safe(fn):
    try:
        return fn()
    except Exception as e:
        # A crashed check is NOT drift. Conflating the two made a bug in this
        # tool halt the planner with a misleading "drift detected", and left
        # the exit-1 branch documented by /plan permanently unreachable.
        return False, {
            "check": "?",
            "criterion_id": "",
            "file": "?",
            "check_error": True,
            "description": f"check raised: {e}",
        }


def _run_all(goal_dir: Path, phase: str) -> list[tuple[str, bool, Optional[dict]]]:
    contract = goal_dir / "contract.json"
    proj = project_root(goal_dir)
    overview = goal_dir / "plan" / "00-overview.md"

    results: list[tuple[str, bool, Optional[dict]]] = []
    results.append((
        "spec_contract",
        *_safe(lambda: check_spec_contract(goal_dir, contract, proj, phase)),
    ))
    if overview.exists():
        results.append((
            "plan_contract",
            *_safe(lambda: check_plan_contract(overview, contract)),
        ))
        results.append((
            "phase_file_task",
            *_safe(lambda: check_phase_file_task(goal_dir / "plan")),
        ))
    else:
        results.append(("plan_contract", True, None))
        results.append(("phase_file_task", True, None))
    return results


def main(argv: list[str]) -> int:
    raw_dir, phase = parse_cli_args(argv)
    if raw_dir is None:
        print("usage: drift_check.py [--phase=plan|verify] <goal_dir>", file=sys.stderr)
        return 64
    goal_dir = Path(raw_dir).resolve()
    if not goal_dir.is_dir():
        print(f"error: {goal_dir} is not a directory", file=sys.stderr)
        return 64

    results = _run_all(goal_dir, phase)
    errors = 0
    drifts = 0
    for name, passed, drift in results:
        if passed:
            print(f"PASS  {name}")
            continue
        d = drift or {}
        if d.get("check_error"):
            errors += 1
            print(f"ERROR {name}  {d.get('description', '')}", file=sys.stderr)
            continue
        drifts += 1
        key = d.get("criterion_id") or d.get("task_id", "?")
        print(f"FAIL  {name}  criterion={key}  file={d.get('file', '?')}")
        print(f"      {d.get('description', '')}")

    total = len(results)
    passed_count = total - drifts - errors

    if drifts == 0 and errors == 0:
        print(f"{total}/{total} checks passed")
        return 0

    summary = f"{passed_count}/{total} checks passed"
    if drifts:
        summary += f" ({drifts} drift)"
    if errors:
        summary += f" ({errors} check error)"
    print(summary)

    # Drift outranks a tool bug: exit 2 halts the planner, which is the safe
    # outcome when both are present. Errors alone are exit 1 — a broken check
    # is something to fix, not a planning boundary violation.
    return 2 if drifts else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))