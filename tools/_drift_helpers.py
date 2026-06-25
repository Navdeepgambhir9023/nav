"""Private helpers for tools.drift_check.

Pure parsing/path utilities. No I/O beyond reading the files the caller passes
in. Kept separate so tools/drift_check.py stays under the 300 LOC budget (R-001).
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

# Filler words excluded from accept-noun extraction.
_FILLER = frozenset({
    "the", "and", "for", "with", "from", "into", "this", "that", "are", "was",
    "were", "been", "have", "has", "had", "not", "all", "any", "but", "yet",
    "its", "their", "they", "them", "you", "your", "our", "his", "her", "she",
    "does", "should", "must", "will", "can", "may", "shall", "than", "then",
    "when", "where", "while", "what", "which", "who", "whom", "whose", "also",
    "such", "only", "very", "just", "more", "most", "less", "least", "use",
    "used", "uses", "via", "per", "each", "every", "across", "between",
    "ensure", "ensures", "make", "makes", "made", "keep", "keeps", "kept",
    "if", "else", "as", "is", "be", "by", "at", "on", "in", "of", "to", "an",
    "a",
})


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
        if w.lower() not in _FILLER:
            candidates.append(w)
    seen, out = set(), []
    for c in candidates:
        if c not in seen:
            seen.add(c)
            out.append(c)
    return out


def phase_step_text(phase_path: Path) -> str:
    if not phase_path.exists():
        return ""
    text = phase_path.read_text()
    return "\n".join(m.group(1) for m in _STEP_LINE_RE.finditer(text))


def resolve_path(raw: str, goal_dir: Path, kb_root: Path) -> Path:
    """Resolve a contract/plan path string. See tools/drift_check.py docstring."""
    p = Path(raw)
    if p.is_absolute():
        return p
    parts = p.parts
    if parts and parts[0] == "kb":
        return kb_root.joinpath(*parts[1:])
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