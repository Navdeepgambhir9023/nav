# Decisions (ADRs)

Architecture Decision Records. Every non-obvious choice that shaped
this codebase belongs here, captured at the time it was made — not
retrospectively.

## Format

```markdown
## ADR-<NNN>: <short title>
**Date:** YYYY-MM-DD
**Status:** proposed | accepted | superseded | deprecated
**Context:** <the situation that called for a decision>
**Decision:** <what was decided>
**Consequences:** <what becomes easier, what becomes harder>
**Alternatives considered:** <what was rejected and why>
```

ADRs are append-only. Never edit a past ADR — supersede it with a new
one that links to the old.

## Decisions

<!-- Add ADRs below this line.

## ADR-001: <short title>
**Date:** YYYY-MM-DD
**Status:** accepted
**Context:** <situation>
**Decision:** <what was decided>
**Consequences:** <tradeoffs>
**Alternatives considered:** <what was rejected and why>

-->

## ADR-005: agentskills.io as the multi-harness skill manifest

**Date:** 2026-06-25
**Status:** accepted
**Context:** Nav is built on Claude Code, but Phase 2 targets any agent
runtime that follows the open `agentskills.io` skill spec (notably
Codex). Without a harness-neutral manifest, every skill would need a
hand-rolled shim per runtime. We need a single, spec-compliant
`SKILL.md` frontmatter that any compliant loader can parse, with all
Claude-Code-specific behavior isolated so it can be ignored (or
adapted) by other harnesses.
**Decision:** Adopt the `agentskills.io` `SKILL.md` spec as the
authoritative manifest for every Nav skill. The full skill
documentation lives in the existing `SKILL.md`; the YAML frontmatter
at the top is the manifest. All Claude-Code-only behavior moves
under a per-skill `_adapters/claude-code/` directory so other
harnesses see a clean, spec-compliant skill root.
**Consequences:**
- Skills become portable: any agentskills.io-compliant loader
  (Codex, future harnesses) consumes them with zero rewrite.
- We accept the spec's constraints: name and description become
  the discoverability surface, and tooling can rely on the spec
  validator.
- A thin adapter layer per harness keeps customizations out of the
  manifest body and out of other harnesses' way.
- One source of truth for "what fields exist" — the spec page.
**Alternatives considered:**
- Keep Claude Code's own `SKILL.md` shape and shim per harness:
  rejected — duplicates the manifest per runtime, drifts.
- Roll our own manifest format: rejected — no ecosystem support,
  every harness needs a custom loader.
- Use MCP server descriptors as the manifest: rejected — describes
  tools, not skills; wrong abstraction layer.

### Required fields (per canonical spec)

The agentskills.io `SKILL.md` frontmatter has exactly two required
fields. Both live at the top of the YAML block; everything else is
optional.

| Field         | Required | Constraints                                                                                          |
| ------------- | -------- | ---------------------------------------------------------------------------------------------------- |
| `name`        | Yes      | 1-64 chars. Lowercase letters, numbers, hyphens only. No leading/trailing hyphen, no `--`. Must match parent directory name. |
| `description` | Yes      | 1-1024 chars. Non-empty. Must describe what the skill does AND when to use it; include keywords.     |

### Optional fields (we use)

These are spec-defined and harmless to include even if a loader
ignores them. We populate them where useful.

| Field           | Use                                                                                                  |
| --------------- | ---------------------------------------------------------------------------------------------------- |
| `license`       | Short license name or pointer to a bundled `LICENSE` file.                                           |
| `compatibility` | Free-form (≤ 500 chars). We record Claude Code as the primary target plus any system deps (e.g. `git`, `jq`, `python3`). |
| `metadata`      | Arbitrary string→string map. We use it for `version`, `author`, `tags`, and harness entrypoint hints. |
| `allowed-tools` | Space-separated pre-approved tool list (experimental in the spec; we mirror the Claude Code tool surface here). |

### Directory shape (per skill)

```
skills/<name>/
├── SKILL.md                 # The agentskills.io manifest + body
├── scripts/                 # Optional: executable code (spec-defined)
├── references/              # Optional: on-demand docs (spec-defined)
├── assets/                  # Optional: templates, resources (spec-defined)
└── _adapters/               # Nav-specific: harness adapters
    └── claude-code/         # Claude-Code-only behavior (frontmatter
                             # extensions, hooks, tool allowlists as
                             # code, etc.)
```

The `_adapters/claude-code/` directory is intentionally underscore-
prefixed so the agentskills.io spec validator and other harness
loaders treat it as opaque skill resources, not as part of the
manifest surface.

### Adapter layer shape

Anything that is **not** portable across harnesses lives under
`_adapters/claude-code/` per skill:

- Claude-Code-specific frontmatter (e.g. `allowed-tools` granular
  shapes, model hints) — moved to a sibling manifest file
  (`claude-code.json` or `claude-code.md`) read by the Claude Code
  adapter only.
- Slash-command wiring, hook scripts, subagent configs.
- Harness-only tool allowlists and prompt templates.

The agent-skills spec loader never reads `_adapters/`. Codex and
other compliant harnesses see a clean `SKILL.md` + optional
`scripts/`, `references/`, `assets/`. The Claude Code adapter
merges in `_adapters/claude-code/` at load time.

### Verification path

- **Schema-level:** every skill's `SKILL.md` frontmatter must pass
  the canonical `skills-ref validate <skill>` (the spec's official
  reference validator) with zero errors before merge.
- **Harness-level:** each skill is loaded in a mock Codex-compatible
  harness that parses the frontmatter, reads `SKILL.md`, and walks
  `scripts/`/`references/`/`assets/` without touching `_adapters/`.
  This is Task 2.8's contract.
- **Adapter-level:** the Claude Code adapter is exercised
  separately to confirm the `_adapters/claude-code/` overlay applies
  cleanly and that the merged skill behaves identically to the
  pre-Phase-2 version.

### Source

- Canonical spec: `https://agentskills.io/specification.md`
  (verified 200 OK on 2026-06-25, 7986 bytes)
- Note: `https://agentskills.io/spec.md` returns 404 — the spec
  lives at `/specification.md`. The `https://agentskills.io/llms.txt`
  index is the canonical documentation pointer per the spec page.