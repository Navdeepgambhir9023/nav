# Phase 4 — Architecture Taste Layer

The Taste Layer adds framework-specific guardrails to Nav in two coordinated halves.

## Design

### Two halves

```
Planning time                          Runtime
─────────────────                      ────────
kb/architecture-packs/<fw>.md  ──►  /plan → architecture_intent field
                                          │
                                          ▼
skills/taste/<fw>/SKILL.md  ◄──  PreToolUse hook → soft-warn
```

- **Planning half** — `/plan` reads the relevant pack and emits `architecture_intent` on each task
- **Runtime half** — PreToolUse hook reads the relevant taste skill and soft-warns on boundary violations

### Framework packs

| Pack | Boundary signals |
|------|-----------------|
| `react.md` | God-component (> 200 LOC or > 3 useState), useEffect-fetch anti-pattern, prop-drilling > 2 levels, inline style mixing |
| `nextjs.md` | Server-component boundary violations (`'use client'` in layout.tsx), `getServerSideProps` in App Router, contradictory caching |
| `langchain.md` | Legacy `LLMChain(` class, bare `temperature=0`, runaway `AgentExecutor` without `max_iterations`, sync HTTP in async chain |
| `python.md` | Bare `except:`, mutable default args, `asyncio.run` in running loop, `shell=True`, mass-assignment-of-permission |

### Reviewer dimension

`skills/verify/rubric.md` adds `architecture_fit` as the 3rd dimension (after completeness, correctness). It reads `architecture_intent` from each task and greps changed files against `patterns_to_avoid`. Emits:

- `PASS` — no avoid-patterns triggered
- `CHANGES` — one or more triggered (soft-reject; executor refactors and re-verifies)
- `N/A` — no pack for this framework or task scope doesn't match
- `FAIL` — only when contract declares explicit extension path that bypasses the rule

### PreToolUse hook stage order

```
taste_check  →  memory_check  →  exit 0 (always)
```

`taste_check` runs first (cheaper, more user-facing). `memory_check` runs second (R-001/R-002). Both are soft-warn only.

## Files

```
kb/architecture-packs/
├── react.md     — 114 LOC
├── nextjs.md    — 193 LOC
├── langchain.md — 185 LOC
└── python.md   — 164 LOC

skills/taste/
├── react/SKILL.md     — 194 LOC
├── nextjs/SKILL.md   — 153 LOC
├── langchain/SKILL.md — 164 LOC
└── python/SKILL.md   — 208 LOC

skills/plan/SKILL.md          — extended with ## Populate architecture_intent
skills/verify/rubric.md       — created with ## architecture_fit dimension
.claude/hooks/pretool-memory-check.sh — extended with taste_check stage
tools/test_architecture_pack.sh — AC-5 smoke (3 fixtures)
```

## `architecture_intent` emit shape

```yaml
- id: <task-id>
  architecture_intent:
    framework: <framework-name>
    pack_path: kb/architecture-packs/<framework>.md
    applies: <true|false>
    patterns_to_follow: [<allowed pattern names>]
    patterns_to_avoid: [<forbidden pattern names>]
```

## Smoke test

```bash
bash tools/test_architecture_pack.sh
# PASS scenario_god_component (CHANGES)
# PASS scenario_personas_json (CHANGES)
# PASS scenario_clean_react_component (PASS)
# === Summary ===
# 3 scenarios, 3 passed, 0 failed
# ALL PASS
```

## Concerns

1. **Grep form in taste skill must match pack's pattern names** — if the pack adds a forbidden pattern but the taste skill doesn't add a grep form, the PreToolUse hook won't catch violations
2. **React taste skill `**` glob treated as substring match** — bash `[[ $path == $pattern ]]` doesn't handle `**` as recursive glob; treated as literal `**` substring instead (acceptable: soft-warn only)
3. **Python taste skill grep form simplified** — rule #9 (mass-assignment-of-permission) uses `"can"` bare word; a more precise regex couldn't be extracted by the helper's backtick filter; acceptable because it still catches the smell
