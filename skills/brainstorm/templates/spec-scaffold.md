# <Topic Title>

**Date:** <Day-Month-DD-YYYY>
**Status:** proposed | draft | approved | superseded
**Approach:** <letter> — <one-line summary>
**Author:** <agent + model>

---

## 1. Problem

> Frame the problem in 1-3 paragraphs. Why does this work need to happen now? What is broken, missing, or about to become a constraint?

### 1.1 The core problem

> State the single core problem in 2-4 sentences. If the user can't repeat this back to a colleague in one sentence, the scope is too big — decompose first.

### 1.2 The agenda boundary

> Classify every file/decision in this spec into one of three buckets: **product surface** (what users install), **user data** (what the user creates at runtime), **engine-internal** (Nav's own dev process — research dumps, internal ADRs, brainstorm specs, founder settings). Engine-internal must never appear in a user's install. If this spec's outputs cross that line, name the file and its target bucket explicitly.

### 1.3 Adjacent risks

> List 2-4 brainstorm-side risks specific to this topic — the things that could derail the design even if the core problem is solved. Examples: assumptions the founder hasn't validated, harnesses/agents that won't see this change, scope that quietly grew during clarification, failure modes downstream skills (`/goal`, `/plan`, `/loop`, `/verify`) would inherit if this ships.

## 2. Goal

> State the desired outcome in 1 paragraph. What changes for the user? What stays the same? Frame it as a delta from today, not a vision statement. The reader should be able to draw the line "before this spec / after this spec" without ambiguity.

## 3. Non-goals

> Bulleted list. Each bullet is a thing the design deliberately does NOT do, framed so a future reader doesn't re-open it. Reference approaches or features by name; say *why* they're out of scope (deferred, rejected, separate spec).

## 4. Design

> Lead with one paragraph: what's the boundary? What does Nav own, what does the harness own, what's shared? Then break into the sub-sections below. Scale each sub-section to its complexity — a few sentences if straightforward, up to 200-300 words if nuanced.

### 4.1 Architecture overview

> One paragraph + optional ASCII diagram. Where does this work sit in Nav's existing shape (skills at `skills/<name>/SKILL.md`, `.loop/memory/`, `kb/`, `.claude/hooks/`)? Does it add a new component, extend an existing one, or rewire the boundary between two existing ones?

### 4.2 Components / Zones

> For each new or changed component, state: **owner zone** (Nav owns / Shared / Harness owns), **what it does**, **what it depends on**, **what depends on it**. Components living in the Shared zone get an explicit interface contract — what does Nav promise the harness, and vice versa? Components living in Harness owns get a "compose over, do NOT reimplement" note.

### 4.3 Data flow

> One concrete end-to-end walkthrough (ASCII flow or numbered steps) showing one realistic scenario: founder invokes a command → each subsystem responds → final state. Cover both modes if the design has them (e.g. autonomous vs copilot, prototype vs shippable). Use real artifact names (`contract.json`, `plan/00-overview.md`, `.loop/journal.nav`).

### 4.4 Error handling

> For each foreseeable failure mode: detection signal, recovery action, escalation target. Be concrete — "subagent fails to start" is too vague; "subagent returns non-zero within `contract.json.budgets.max_retries` → `/loop` captures in `journal.nav`, marks task FAILED, surfaces to reviewer, gates the wave" is right.

### 4.5 Testing strategy

> One subsection per slice / per major component. Each test should have: name (script path), fixture it runs against, assertion it makes, and the acceptance criterion (from §5) it proves. Prefer smoke tests (`tools/test_*.sh`) that run against fixture repos over unit tests of internal helpers.

## 5. Acceptance criteria

> Bulleted list of `mandatory` criteria. Each criterion is one sentence in the form "AC-N: <observable behavior>". This is what `/goal`'s `contract.json` will derive its `mandatory[]` array from, and what `/verify` checks at goal close. Every criterion must be mechanically verifiable — a script, a command exit code, a file inspection, a log line. No "looks good" or "feels right" criteria. Profile which ACs apply to which bars (prototype / shippable / strict) when the bar changes the test.

## 6. Open questions

> Bulleted list. Each question is something this spec deliberately does NOT answer — either deferred to a follow-on slice, escalated to a different skill (`/kb-init`, `/debt`, `/meta-review`), or parked until a real consumer surfaces. Include the trigger that would unblock each question ("once we have a Codex user asking for X, revisit").

## 7. References

> Bulleted list of upstream sources, ADRs, related specs, prior brainstorms. Each entry is a file path or URL plus a one-line note on what it contributed to this design. Link to `kb/decisions.md` ADRs by ID; link to prior brainstorm specs at `docs/nd/brainstorming/specs/<date>-<topic>-design.md`. If this spec supersedes another, name the predecessor here and state the deltas.