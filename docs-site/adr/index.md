# Architecture Decision Records

One ADR added in this plan. ADRs are append-only.

## ADR-005: agentskills.io as the multi-harness skill manifest

**Date:** 2026-06-25
**Status:** Accepted
**Phase:** Phase 2

### Context

Nav skills were Nav-specific. A user running Codex (or another agentskills.io-compliant harness) could not load them without rewriting. We wanted Nav to be harness-agnostic — skills should work anywhere the spec is implemented.

### Decision

Adopt `agentskills.io` as the skill manifest format for all Nav skills.

### Required fields (per spec)
- `name` — skill identifier
- `description` — one-line description

### Optional fields we use
- `license` — Apache-2.0 or Proprietary
- `compatibility` — comma-separated list of compatible harnesses
- `metadata.version` — semantic version
- `metadata.tags` — array of tags
- `metadata.entrypoints` — array of entry point names

### Field placement

The spec does not mandate where optional fields live. We accept two shapes:
1. **Flat** — `version: 1` as a top-level field (some existing skills)
2. **Nested** — `metadata.version: 1` (spec-prescribed)

The mock loader accepts both. Verification: `tools/test_smoke_driver.sh` (AC-3).

### Claude-Code-specific bits

Bits specific to Claude Code (e.g., `allowed-tools`, subagent frontmatter) live in `skills/_adapters/claude-code/README.md` — not in the skill manifest. Future harnesses add their own adapter under `skills/_adapters/<harness>/`.

### Consequences

- Nav skills are now loadable by any agentskills.io-compliant harness
- The manifest is lightweight — no new dependencies
- Two-shape acceptance increases loader complexity slightly; worth it for backward compat
- The `/loop` entry in manifest uses the `loop` form (verb, not noun) per the skill naming convention
