---
framework: python
applies_to: [library, application, cli]
version_range: ">=3.10"
last_reviewed: 2026-06-25
---

# Architecture Pack: Python

This pack guides `/plan` and the PreToolUse hook for any change inside a
Python project (library, application, or CLI). Read it before
decomposing a feature; consult it again during `/verify`.

The pack is intentionally short. It encodes a few hard rules, not
a tutorial. When a rule feels wrong for the situation, raise the
question in the goal's "Open questions" section — do not silently
violate it.

## Boundary signals

A "Python architectural decision" appears whenever one of the
following boundaries must be crossed. If none of them is touched,
the change is local and this pack is informational only.

### Module vs package boundary

A package is the unit of public surface. The presence or absence of
`__init__.py` decides what is importable. Re-exporting internals
through `__init__.py` silently enlarges the API; keep the public list
explicit (`__all__`) and small. A module that grows past ~400 LOC
should split.

### Type-hint coverage

Types are documentation that the type-checker can read. New code
must be fully annotated; use PEP 604 unions (`X | Y`) and PEP 695
type parameters (`class Box[T]:`) where they apply. `Any` is a code
smell; if you cannot type something, the goal's "Open questions"
should explain why.

### Async boundary

Async is contagious. The question is always: is this code a library
or an application? Libraries reach for `anyio` (backend-agnostic,
plays nicely with asyncio, trio, and asyncio-with-virtual-threads).
Applications own the loop and use `asyncio` directly. Mixing them
without a `from __future__ import annotations` shim is flagged.

### Data-validation layer

A boundary that crosses trust (HTTP, disk, IPC, untrusted file)
needs Pydantic v2. Manual `__init__` checks, hand-rolled validators,
and `dataclass(frozen=True)` used as a validator are all smells when
data is untrusted. Pydantic owns the boundary; the rest of the code
trusts typed models.

### Testing hierarchy

Tests live in four layers, in this order: unit (fast, no IO) →
property-based (Hypothesis) for shape and invariants → integration
(IO against real fixtures) → end-to-end (full system, slow). A test
that needs the network must declare it via a marker; the default
suite must run in under ten seconds.

### Dependency isolation

`pyproject.toml` is the single source of truth for dependencies,
tool config, and entry points. `uv` is the package manager — never
`pip install` into a project venv manually, never commit a
`requirements.txt` as a replacement for `pyproject.toml`. A lockfile
(`uv.lock`) is committed; the project is reproducible from the
repo alone.

### CLI surface

A new CLI tool is a Typer app, not an `argparse` script and not a
Click command unless Click is already in the dependency tree.
Typer's defaults give type-driven help, sub-command structure, and
shell-completion for free.

### Logging discipline

Production logs are structured. `structlog` is the default — JSON
output in prod, pretty console renderer in dev. `print` is
acceptable in a REPL or a one-shot script; in a module that ships,
`print` is a smell that asks for a `logger = structlog.get_logger()`.

### Error-handling pattern

Define a project-root exception hierarchy and raise from it.
`except Exception` is allowed when the intent is "log and continue";
`except:` (bare) is never allowed. Translation from third-party
exceptions to the project's hierarchy happens at the boundary, not
deep in business logic.

## Allowed patterns

These are the canonical shapes the pack expects to see. Match them
unless a goal declares an explicit exception.

| Pattern | One-line description |
|---|---|
| `Pydantic v2 for data shape` | Use `BaseModel` for every trust boundary; `model_validator` for cross-field invariants. |
| `pyproject.toml as single source of truth` | Dependencies, scripts, and tool config live in one file; lockfile committed. |
| `Typer for new CLIs` | New command-line tools are Typer apps with type-annotated parameters and sub-commands. |
| `structlog for prod logging` | Production logs go through `structlog.get_logger()`; JSON in prod, console in dev. |
| `Custom exception hierarchy` | One `ProjectError` root, named subclasses per failure mode; caught and translated at the boundary. |
| `Hypothesis for property-based tests` | Shape and invariants (round-trip, idempotence) are asserted via Hypothesis strategies, not by hand. |
| `anyio in libraries, asyncio in apps` | Libraries expose `async def` and use `anyio`; applications own the loop and use `asyncio` directly. |

## Forbidden patterns

These shapes block the PR. They are not "code smell" — they are
hard stops.

- bare `except:` (use `except Exception:` or a specific subclass)
- `print(...)` for production output (use `structlog`)
- `from module import *` (collides with explicit public surface)
- mutable default arguments (`def f(x=[])` — the list is shared)
- `asyncio.run(...)` inside an already-running event loop
- `os.system(...)` with `shell=True` (use `subprocess.run([...])`)
- `Any` to silence the type-checker (document the gap instead)
- `requirements.txt` as a replacement for `pyproject.toml`

## Decision prompts

Before writing code, the founder (or `/plan`) must answer these
four questions. The answers are recorded in the goal's contract.

1. **Library or application?**
   If library, async surface uses `anyio`. If application, the
   entry point owns an `asyncio.run(...)` and downstream code uses
   `asyncio` directly.
2. **Data-shape boundary — Pydantic or stdlib `dataclass`?**
   Pydantic when the data crosses trust (HTTP, disk, IPC, env).
   Plain `dataclass` for in-process value objects that do not need
   validation or coercion.
3. **CLI surface needed — Typer / argparse / none?**
   Typer for new tools. argparse only when Typer is already
   excluded by an explicit constraint. "None" is the default for
   libraries; an internal helper called from a Typer app does not
   need its own CLI.
4. **Logging audience — dev / prod / both?**
   Structlog config differs: console renderer for dev only, JSON
   renderer for prod only, and a wrapper that picks based on
   `ENV` for both. The answer picks which renderer pair to ship.

## Reviewer rubric

`/verify` applies this rubric. The contract may add project-specific
checks; it may not weaken these.

- **PASS** — every new module is fully type-annotated, the trust
  boundary uses Pydantic v2, dependencies are declared in
  `pyproject.toml` (no stray `requirements.txt`), tests are split
  unit/property/integration/e2e with appropriate markers, async
  surfaces pick `anyio` (library) or `asyncio` (application), and
  all four decision prompts are answered in the contract.
- **CHANGES** — any of the above violated; the PR is fixable and
  the fix is small enough to not require a new plan.
- **FAIL** — only when the contract declares an extension path
  that bypasses these rules (for example, a legacy module that
  predates the pack and is being migrated). FAIL forces a re-plan;
  the pack rules are not relaxed by a CHANGES verdict.
