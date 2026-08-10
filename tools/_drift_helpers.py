"""Private helpers for tools.drift_check.

Pure parsing/path utilities. No I/O beyond reading the files the caller passes
in. Kept separate so tools/drift_check.py stays under the 300 LOC budget
(NAV-R-001).
"""
from __future__ import annotations

import re
import shlex
from pathlib import Path
from typing import Optional

try:
    import yaml
except ImportError:  # pragma: no cover
    yaml = None


_FRONTMATTER_RE = re.compile(r"^---\s*\n(.*?)\n---\s*\n", re.DOTALL)
_STEP_LINE_RE = re.compile(r"^\s*-\s*\[[ xX]\]\s*(.+?)\s*$", re.MULTILINE)

# A capitalized word is an identifier only if it carries a SECOND structural
# signal beyond its leading capital: another capital, a digit, or _ . / -.
# `Tests`, `Docs`, `True` are sentence-initial English and indistinguishable
# from a proper noun by capitalization alone; `DoneMessage`, `BUFFER_WINDOW_MS`
# and `AC-11` are not. This replaces a filler-word denylist that could only ever
# enumerate a fraction of English.
_IDENT_SIGNAL_RE = re.compile(r"[A-Z0-9_./-]")

_ARTIFACT_SUFFIXES = (
    ".md", ".txt", ".json", ".log", ".csv", ".xml", ".html", ".yaml", ".yml",
)


def split_frontmatter(text: str) -> tuple[str, str]:
    m = _FRONTMATTER_RE.match(text)
    return (m.group(1), text[m.end():]) if m else ("", text)


def parse_frontmatter(overview_path: Path) -> dict:
    if yaml is None:
        raise RuntimeError("PyYAML is required for drift_check")
    fm, _ = split_frontmatter(overview_path.read_text())
    return yaml.safe_load(fm) if fm else {}


def load_contract(contract_path: Path) -> dict:
    import json
    return json.loads(contract_path.read_text())


def mandatory_criteria(contract: dict) -> list[dict]:
    return [c for c in (contract.get("acceptance_criteria") or []) if c.get("mandatory")]


def accept_nouns(acceptance: str) -> list[str]:
    """Load-bearing capitalized words + quoted strings from acceptance text."""
    if not acceptance:
        return []
    candidates: list[str] = []
    for q in re.findall(r'"([^"\\]+)"|\'([^\'\\]+)\'|`([^`\\]+)`', acceptance):
        for v in q:
            if v and len(v) >= 3:
                candidates.append(v.strip())
    for w in re.findall(r"\b[A-Z][A-Za-z0-9_./-]{2,}\b", acceptance):
        if len(_IDENT_SIGNAL_RE.findall(w)) >= 2:
            candidates.append(w)
    seen, out = set(), []
    for c in candidates:
        if c not in seen:
            seen.add(c)
            out.append(c)
    return out


def phase_step_text(phase_path: Path) -> str:
    """Each `- [ ]` step line PLUS its indented sub-bullet block.

    skills/plan/templates/phase-file.md puts a short title on the step line and
    all the substance in indented sub-bullets, so scanning step lines alone made
    a plan written exactly to the shipped template fail the noun check.

    A block ends at the first unindented non-blank line, so narrative prose,
    headings and the `---` task rule stay out: an identifier mentioned only in a
    phase file's background paragraph must still fail the check, since the point
    is that some step commits to it.
    """
    if not phase_path.exists():
        return ""
    out: list[str] = []
    in_step = False
    for line in phase_path.read_text().splitlines():
        m = _STEP_LINE_RE.match(line)
        if m:
            in_step = True
            out.append(m.group(1))
        elif not in_step or not line.strip():
            continue
        elif line[:1].isspace():
            out.append(line.strip())
        else:
            in_step = False
    return "\n".join(out)


def looks_like_path(raw: str) -> bool:
    """Is this string path-shaped? Same guard drift_check applies to commands."""
    s = raw.strip()
    if not s or " " in s:
        return False
    return "/" in s or s.startswith(".") or s.endswith(_ARTIFACT_SUFFIXES)


def evidence_paths(criterion: dict) -> list[str]:
    """Filesystem artifacts a criterion declares.

    `evidence_required` is PROSE per skills/goal/SKILL.md ("Unit test output
    showing X"), so it is only treated as a path when unambiguously path-shaped
    — that keeps legacy contracts that put a bare filename there working without
    failing every contract that follows the documented schema.
    `evidence_artifacts` is always paths.
    """
    out: list[str] = []
    for field, needs_path_shape in (("evidence_artifacts", False),
                                    ("evidence_required", True)):
        val = criterion.get(field)
        if not val:
            continue
        for raw in (val if isinstance(val, list) else [val]):
            # A non-string here used to crash the check; skip it instead.
            if isinstance(raw, str) and (not needs_path_shape or looks_like_path(raw)):
                out.append(raw)
    return out


def parse_cli_args(argv: list[str]) -> tuple[Optional[str], str]:
    """(goal_dir, phase); goal_dir is None on any usage error."""
    phase = "plan"
    positional: list[str] = []
    for a in argv[1:]:
        if a.startswith("--phase="):
            phase = a.split("=", 1)[1]
        elif a.startswith("-"):
            return None, phase
        else:
            positional.append(a)
    if len(positional) != 1 or phase not in ("plan", "verify"):
        return None, phase
    return positional[0], phase


def project_root(goal_dir: Path) -> Path:
    """The directory that owns `.loop/` — `kb/` paths resolve against it.

    Previously derived from the location of drift_check.py itself, so in an
    installed plugin a contract citing `kb/product.md` resolved against the
    plugin directory instead of the user's project.
    """
    for parent in goal_dir.parents:
        if (parent / ".loop").is_dir():
            return parent
    # Conventional layout is <root>/.loop/goals/<id>; fall back to that.
    if len(goal_dir.parents) >= 3:
        return goal_dir.parents[2]
    return goal_dir


def resolve_path(raw: str, goal_dir: Path, project_dir: Path) -> Path:
    """Resolve a contract/plan path string. See tools/drift_check.py docstring.

    `kb/...` is joined to project_dir WHOLE. An earlier version stripped the
    leading "kb" component before joining, which meant the third argument had
    to be the kb directory itself — while every caller passed a repo root, so
    `kb/product.md` resolved to `<root>/product.md` and never matched.
    """
    p = Path(raw)
    if p.is_absolute():
        return p
    parts = p.parts
    if parts and parts[0] == "kb":
        return project_dir / p
    return goal_dir / p


def command_executable(cmd: str) -> Optional[str]:
    """Return the first token (executable) of a command string, or None."""
    if not cmd:
        return None
    try:
        tokens = shlex.split(cmd)
    except ValueError:
        tokens = cmd.split()
    return tokens[0] if tokens else None