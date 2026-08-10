---
name: taste-python
description: Runtime guardrail for Python edits. Loaded when the file path matches `*.py`, `pyproject.toml`, `requirements*.txt`, or `**/tests/**/*.py`. Soft-warns on bare excepts, mutable defaults, async-loop re-entry, shell=True, and other classic Python footguns. The planning-time companion lives at `kb/architecture-packs/python.md`.
license: Proprietary
compatibility: claude-code (primary), agentskills.io-compliant harnesses (e.g. codex). Grep-based; no Python runtime required.
metadata:
  version: 1
  author: nav
  tags:
    - taste
    - python
    - hygiene
    - boundary
  entrypoints:
    - check_python_boundary
allowed-tools: Read Grep
---

## `{OWNER}` — who Nav is addressing

Wherever this skill says `{OWNER}`, substitute the `label` field from
`.loop/config.json`. Default: **founder**. Capitalize it when it begins a
sentence or heading, and never emit the literal string `{OWNER}` to the user.

This is vocabulary only. No gate, threshold, default, or question differs
between profiles — an engineer and a founder get exactly the same engine.
If `.loop/config.json` is missing or unreadable, use "founder" and continue;
never halt on it.

# Taste — Python

Runtime guardrail for Python. This skill does NOT design —
that is the pack's job
(`kb/architecture-packs/python.md`). This skill **catches
forbidden patterns** as they are written, before the file
lands on disk.

The hook invokes `check_python_boundary` with the file path
and the proposed diff. The skill returns either `OK` or a
soft-warning with the matched rule. The hook is advisory —
it never blocks the write.

## When to load

The hook loads this skill when the file path matches **any** of:

- `*.py` — every Python source file
- `pyproject.toml` — single source of truth for deps, scripts, tool config
- `requirements*.txt` — legacy / supplemental requirements files (warn-only if `pyproject.toml` is missing)
- `**/tests/**/*.py` — test files (the rule set is slightly relaxed here — see "Test files" below)

If the path matches none of the above, the skill is silent.

## Boundary checks

Each rule below is a grep pattern. The hook soft-warns when
the proposed edit matches. The list mirrors the forbidden
patterns in `kb/architecture-packs/python.md`.

### 1. Bare `except:` or `except Exception: pass`

```
grep -nE "^\s*except\s*:" "$file"
grep -nE "except\s+Exception\s*:\s*pass" "$file"
```

A bare `except:` swallows `KeyboardInterrupt` and
`SystemExit` — the user cannot Ctrl-C out of the program.
`except Exception: pass` swallows real bugs.

Fix: catch a specific exception class, or `except Exception`
**with a logged message** (and an explicit re-raise or
typed-error translation).

### 2. `print(` outside `__main__` and tests

```
grep -nE "\bprint\(" "$file"
```

Production logs must go through `structlog.get_logger()`
(or the project's typed logger). `print` is acceptable in a
REPL, a one-shot script, or a test fixture — but a `print`
in a module that ships is a smell.

Fix: replace with `logger = structlog.get_logger();
logger.info(...)`. The "Test files" section below relaxes
this rule under `**/tests/**`.

### 3. `from module import *`

```
grep -nE "^\s*from\s+\S+\s+import\s+\*" "$file"
```

Star imports collide with the explicit public surface
(`__all__`), make static analysis unreliable, and silently
shadow names. The only acceptable use is in `__init__.py`
files when re-exporting a curated surface — and even then,
explicit `from x import y` is preferred.

Fix: name each import explicitly.

### 4. Mutable default arguments (`def f(x=[])`)

```
grep -nE "def\s+\w+\s*\([^)]*=\s*(\[\]|\{\}|\set\(\))" "$file"
```

The default object is created **once** at function
definition time and shared across every call. A call that
mutates `x` mutates it for all future calls. This is the
canonical Python interview trap — and it ships.

Fix: use the sentinel pattern:

```python
def f(x=None):
    if x is None:
        x = []
    ...
```

### 5. `asyncio.run` inside an already-running loop

```
grep -nE "asyncio\.run\(" "$file"
```

`asyncio.run(...)` calls `asyncio.new_event_loop()` and
`loop.run_until_complete(...)`. Calling it from inside a
running event loop raises `RuntimeError: asyncio.run()
cannot be called from a running event loop`.

Fix: in application code, schedule the coroutine with
`asyncio.ensure_future(coro)` or `loop.create_task(coro)`.
In library code, accept a `loop` parameter or use
`anyio.from_thread.run` / `anyio.from_async.run`.

### 6. `os.system` / `subprocess.call` with `shell=True`

```
grep -nE "(os\.system|subprocess\.(call|run|Popen))\s*\([^)]*shell\s*=\s*True" "$file"
```

`shell=True` interpolates the command string through the
shell, which means unescaped user input is a command
injection. It also defeats argv-quoting portability.

Fix: pass the command as a list — `subprocess.run(["ls",
"-l", path])`. Validate `path` against an allowlist
before interpolation.

### 7. `Any` to silence the type-checker

```
grep -nE ":\s*Any\b|\bas\s+Any\b" "$file"
```

`typing.Any` (and the untyped `Any` in `# type: ignore`
comments used to silence a *real* error) erases type
information. The pack says: document the gap, do not hide
it.

Fix: introduce a typed alias (`JsonDict = dict[str, Any]`)
with a docstring, or use `object` + runtime narrowing.

### 8. `requirements.txt` as a replacement for `pyproject.toml`

```
test -f pyproject.toml && grep -qE "^[a-zA-Z0-9_-]+\s*[=<>]" requirements.txt
```

If `pyproject.toml` is present, `requirements.txt` should
not be the source of truth for dependencies (lockfile
export is fine). Two files drifting apart is the failure
mode.

Fix: consolidate into `pyproject.toml`. Keep an exported
`requirements.txt` only as a lockfile-derived artifact
(generated by `pip-compile` or `uv pip freeze`).

### 9. Mass-assignment of permission via free-form JSON

```
grep -nE "can" "$file"
```

Free-form JSON permission grants cannot be statically analyzed —
an admin role with `"can": ["everything"]` (or a `"permissions"` key
with `"*"`) silently grants unbounded capabilities at runtime, with
no compile-time or linter signal. This is the canonical mass-assignment
smell for data that crosses a trust boundary.

Fix: validate the permission set against an explicit allowlist. Never
let user-controlled JSON define role capabilities; use typed Pydantic
models with an enum of known-good actions instead.

## Test files

Under `**/tests/**`, the following rules are relaxed:

- `print(` is allowed for debug output and assertion
  failure context.
- `Any` is allowed in test fixtures and type stubs.
- Bare `except:` is allowed in `pytest.raises(...)`
  helpers where the intent is "swallow then re-raise the
  captured exception."

All other rules apply as written. Test code is production
code from the taste layer's perspective.

## Out of scope

This skill does NOT police:

- **Framework-specific concerns** (Django, FastAPI, Flask,
  LangChain). Each has its own taste skill — this one
  covers the language baseline only.
- **Formatting / linting** (Black, Ruff, isort). Those are
  handled by the language server / formatter.
- **Type-checker choice** (mypy vs Pyright). The pack
  recommends both being green; the choice between them is a
  project preference.
- **Performance / hot-path optimization** — outside taste;
  profile first.
- **Module-level constants / magic numbers** — style
  preference, not a taste rule.

## When in doubt

The pack is the source of truth:
`kb/architecture-packs/python.md`. If a rule conflicts with
the pack, the pack wins and this skill should be patched.
If the situation is genuinely novel, escalate to the {OWNER}
rather than overriding the soft-warn silently.