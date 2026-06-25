"""
Tests for tools.drift_check.

These tests use pytest's `tmp_path` fixture to build synthetic
contract.json and 00-overview.md inputs at test-time. They do NOT
depend on Task 1.2's static fixtures under tests/tools/fixtures/drift/.

RED phase: module does not exist yet, import fails.
GREEN phase: module ships three public functions returning (bool, drift_dict|None).
"""
from __future__ import annotations

import json
from pathlib import Path

import pytest

# The module under test
from tools import drift_check


# ---------------------------------------------------------------------------
# Helpers for building fixtures inside tmp_path
# ---------------------------------------------------------------------------

def _write_contract(tmp: Path, *, mandatory_criteria, verification_commands=None,
                    evidence_required_map=None, created_at="2026-06-01T00:00:00Z"):
    """Write a contract.json with the schema used by the canonical plans.

    mandatory_criteria: list of criterion ids, e.g. ["C1", "C2"]
    verification_commands: list of {"command": str} dicts; defaults to one per criterion
    evidence_required_map: {criterion_id: "evidence/path.txt"} overrides default
    """
    if verification_commands is None:
        verification_commands = []
    if evidence_required_map is None:
        evidence_required_map = {}
    criteria = []
    for cid in mandatory_criteria:
        cmd = evidence_required_map.get(cid, f"tools/some_check.sh {cid}")
        criteria.append({
            "id": cid,
            "description": f"Criterion {cid}",
            "mandatory": True,
            "verification_method": {"command": cmd},
            "evidence_required": evidence_required_map.get(f"{cid}_ev", f"evidence/{cid}.txt"),
        })
    contract = {
        "goal_id": "test-goal",
        "title": "Test goal",
        "created_at": created_at,
        "acceptance_criteria": criteria,
        "verification_commands": verification_commands,
    }
    (tmp / "contract.json").write_text(json.dumps(contract, indent=2))
    return tmp / "contract.json"


def _write_overview(tmp: Path, *, tasks):
    """Write a 00-overview.md with YAML frontmatter containing the given tasks.

    tasks: list of dicts with keys id, phase_file, acceptance, covers_criteria
    """
    fm_lines = ["---", "goal_id: test-goal", "schema: 2", "status: APPROVED", "tasks:"]
    for t in tasks:
        fm_lines.append(f"  - id: {t['id']}")
        fm_lines.append(f"    title: {t.get('title', t['id'])}")
        fm_lines.append(f"    phase_file: {t['phase_file']}")
        fm_lines.append(f"    acceptance: |")
        for line in t["acceptance"].splitlines():
            fm_lines.append(f"      {line}")
        cc = t.get("covers_criteria", [])
        cc_str = "[" + ", ".join(cc) + "]" if cc else "[]"
        fm_lines.append(f"    covers_criteria: {cc_str}")
    fm_lines.append("---")
    fm_lines.append("")
    fm_lines.append("# Test plan overview")
    body = "\n".join(fm_lines)
    (tmp / "00-overview.md").write_text(body)


def _write_phase(tmp: Path, name: str, *, steps):
    """Write a phase file with - [ ] Step lines. steps: list of step text."""
    lines = [f"# Phase {name}", "", "## Steps", ""]
    for s in steps:
        lines.append(f"- [ ] {s}")
        lines.append("")
    (tmp / name).write_text("\n".join(lines))


# ---------------------------------------------------------------------------
# check_spec_contract
# ---------------------------------------------------------------------------

def test_check_spec_contract_passes_when_everything_exists(tmp_path):
    """All mandatory criteria have a valid command executable and existing evidence files."""
    # Create evidence files referenced by the contract
    (tmp_path / "evidence").mkdir()
    (tmp_path / "evidence" / "C1.txt").write_text("ok")
    (tmp_path / "evidence" / "C2.txt").write_text("ok")
    # Create a fake executable that the command will reference
    (tmp_path / "tools").mkdir()
    (tmp_path / "tools" / "check.sh").write_text("#!/bin/sh\n")
    (tmp_path / "tools" / "check.sh").chmod(0o755)

    contract_path = _write_contract(
        tmp_path,
        mandatory_criteria=["C1", "C2"],
        evidence_required_map={
            "C1": str(tmp_path / "tools" / "check.sh"),
            "C2": str(tmp_path / "tools" / "check.sh"),
        },
    )
    goal_dir = tmp_path
    kb_root = tmp_path  # not used when paths are absolute

    passed, drift = drift_check.check_spec_contract(goal_dir, contract_path, kb_root)
    assert passed is True, f"expected pass, got drift={drift!r}"
    assert drift is None


def test_check_spec_contract_fails_on_missing_evidence(tmp_path):
    """A mandatory criterion that references a non-existent evidence file is drift."""
    (tmp_path / "tools").mkdir()
    (tmp_path / "tools" / "check.sh").write_text("#!/bin/sh\n")
    (tmp_path / "tools" / "check.sh").chmod(0o755)
    contract_path = _write_contract(
        tmp_path,
        mandatory_criteria=["C1"],
        evidence_required_map={
            "C1": str(tmp_path / "tools" / "check.sh"),
        },
    )
    # C1's evidence_required file (evidence/C1.txt) is NOT created — drift expected.

    passed, drift = drift_check.check_spec_contract(tmp_path, contract_path, tmp_path)
    assert passed is False
    assert drift is not None
    assert drift["criterion_id"] == "C1"
    assert "evidence" in drift.get("file", "").lower() or "C1" in drift.get("description", "")


def test_check_spec_contract_fails_on_missing_command_executable(tmp_path):
    """A verification_method.command whose first token is a missing path is drift."""
    contract_path = _write_contract(
        tmp_path,
        mandatory_criteria=["C1"],
        evidence_required_map={
            "C1": "tools/does_not_exist.sh C1",
        },
    )
    passed, drift = drift_check.check_spec_contract(tmp_path, contract_path, tmp_path)
    assert passed is False
    assert drift is not None
    assert drift["criterion_id"] == "C1"


# ---------------------------------------------------------------------------
# check_plan_contract
# ---------------------------------------------------------------------------

def test_check_plan_contract_passes_when_all_mandatory_covered(tmp_path):
    """Every mandatory criterion is referenced by >=1 task's covers_criteria."""
    _write_contract(tmp_path, mandatory_criteria=["C1", "C2"])
    _write_overview(tmp_path, tasks=[
        {"id": "T1", "phase_file": "01-t1.md", "acceptance": "Does thing one.",
         "covers_criteria": ["C1"]},
        {"id": "T2", "phase_file": "02-t2.md", "acceptance": "Does thing two.",
         "covers_criteria": ["C2"]},
    ])
    passed, drift = drift_check.check_plan_contract(
        tmp_path / "00-overview.md", tmp_path / "contract.json"
    )
    assert passed is True, f"expected pass, got drift={drift!r}"
    assert drift is None


def test_check_plan_contract_fails_on_uncovered_criterion(tmp_path):
    """A mandatory criterion not mentioned by any task is drift (orphan)."""
    _write_contract(tmp_path, mandatory_criteria=["C1", "C2"])
    _write_overview(tmp_path, tasks=[
        {"id": "T1", "phase_file": "01-t1.md", "acceptance": "Does thing.",
         "covers_criteria": ["C1"]},  # C2 is NOT covered
    ])
    passed, drift = drift_check.check_plan_contract(
        tmp_path / "00-overview.md", tmp_path / "contract.json"
    )
    assert passed is False
    assert drift is not None
    # Drift should reference the orphan criterion C2
    desc = drift.get("description", "") + " " + drift.get("criterion_id", "")
    assert "C2" in desc


def test_check_plan_contract_fails_on_unknown_criterion(tmp_path):
    """A task that covers a criterion not in the contract is drift."""
    _write_contract(tmp_path, mandatory_criteria=["C1"])
    _write_overview(tmp_path, tasks=[
        {"id": "T1", "phase_file": "01-t1.md", "acceptance": "Does thing.",
         "covers_criteria": ["C99"]},  # C99 not in contract
    ])
    passed, drift = drift_check.check_plan_contract(
        tmp_path / "00-overview.md", tmp_path / "contract.json"
    )
    assert passed is False
    assert drift is not None
    desc = drift.get("description", "") + " " + drift.get("criterion_id", "")
    assert "C99" in desc


# ---------------------------------------------------------------------------
# check_phase_file_task
# ---------------------------------------------------------------------------

def test_check_phase_file_task_passes_when_steps_cover_acceptance(tmp_path):
    """A phase file whose - [ ] steps mention the acceptance nouns passes."""
    _write_overview(tmp_path, tasks=[
        {"id": "T1", "phase_file": "01-t1.md",
         "acceptance": "scripts/_smoke_types.py exists and defines format_label function.",
         "covers_criteria": ["C1"]},
    ])
    _write_phase(tmp_path, "01-t1.md", steps=[
        "Apply: create scripts/_smoke_types.py with format_label function",
        "Verify: import format_label and assert it returns smoke:multi",
    ])
    passed, drift = drift_check.check_phase_file_task(tmp_path)
    assert passed is True, f"expected pass, got drift={drift!r}"
    assert drift is None


def test_check_phase_file_task_fails_when_no_step_mentions_keyword(tmp_path):
    """A phase file whose steps never mention a capitalized acceptance noun is drift."""
    _write_overview(tmp_path, tasks=[
        {"id": "T1", "phase_file": "01-t1.md",
         "acceptance": "scripts/_smoke_types.py exists and defines WidgetBuilder class.",
         "covers_criteria": ["C1"]},
    ])
    # Steps mention nothing about WidgetBuilder
    _write_phase(tmp_path, "01-t1.md", steps=[
        "Apply the change",
        "Run the verifier",
        "Commit",
    ])
    passed, drift = drift_check.check_phase_file_task(tmp_path)
    assert passed is False
    assert drift is not None
    assert drift["task_id"] == "T1"
    # The missing keyword should be in the description
    assert "WidgetBuilder" in drift.get("description", "")


def test_check_phase_file_task_fails_on_missing_phase_file(tmp_path):
    """A task whose phase_file does not exist on disk is drift."""
    _write_overview(tmp_path, tasks=[
        {"id": "T1", "phase_file": "does_not_exist.md",
         "acceptance": "Do something.", "covers_criteria": ["C1"]},
    ])
    passed, drift = drift_check.check_phase_file_task(tmp_path)
    assert passed is False
    assert drift is not None
    assert drift["task_id"] == "T1"
    assert "does_not_exist.md" in drift.get("file", "")