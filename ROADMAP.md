# Nav — Implementation Roadmap

**Companion to `FRAMEWORK_SPEC.md` (spec at v2.3 + v2.3.1 correction).** This document adds **no** capability beyond the spec. It sequences the *existing* spec into a build order optimized for **proving the framework on real projects**, not for architectural completeness.

> **v2.3 placement:** the spec reopened to add Goal Classification, Product Lifecycle, Resource Allocation, and 4-dimensional success. These slot into existing phases — **Classification → Phase 2**; **Lifecycle, Resource Allocation, 4-dim success → Phase 3/4** — and change no phase's exit proof.
>
> **v2.3.1 correction:** the v2.3 roadmap listed parallel execution as Phase-3 Optional. **That was wrong for the founder's actual workload.** A 5-year-old React-JS → Next.js/TypeScript migration is the canonical real-work scenario, and serial dispatch makes the framework worse than `git commit` for that workload. **Parallel execution with `produces/consumes` is now Phase-2 Essential.** The wave-analyzer logic becomes part of `/loop`, not a Phase-3 add-on. See Section 9.

> **Prime directive:** the next goal is execution. Build the smallest thing that proves the central claim, run it on real work, and only then build the next layer. **Do not build Phase N+1 until Phase N is proven on real goals.**

---

## 1. Guiding Principles

1. **Prove > complete.** Each phase exists to answer one real-world question. If a capability doesn't help answer that question, it waits.
2. **Dogfood from Day 1.** As soon as Phase 1 runs, use Nav to build Phase 2 (and so on). The framework is its own first customer; its own development is the first proof set.
3. **Additive, default-safe migration.** Every phase only *adds* fields/files/hooks. Absent fields default to "off" → older contracts keep running unchanged. No destructive migrations, ever.
4. **One central claim to protect at all costs:** *verifiable completion you cannot game* (spec I3/I7). It must be live in the MVP and survive every later phase.
5. **Mode-down, not feature-up.** When tempted to add, instead run an existing capability in a cheaper mode. The spec is the ceiling; the roadmap climbs toward it only as real use demands.
6. **Default to the real-work shape, not the toy shape.** A founder's first big goal is not "ship a one-line patch" — it's a multi-week migration. The framework's defaults must work for that workload; tiny goals work in either shape.

---

## 2. Minimum Viable Version (the irreducible kernel)

The smallest system that proves the thesis — buildable in a weekend, **no subagents, no modes, no governors**:

| Kernel piece | Spec ref | Why it's irreducible |
|--------------|----------|----------------------|
| `contract.md` — criteria + `verification_commands` + `mandatory` | Section 6.1 | Defines "done" in writing, up front (I2). |
| `state.json` + `journal` + `active` | Section 6.3 | Durable, resumable, single active goal (I1, I4). |
| **`stop_gate` hook** running the verification commands | Section 5 | **The whole thesis:** the session cannot end while commands fail (I3, I7). |
| `/goal` (clarify → contract → manual approve) | Section 3.1 | Turns a vague ask into a verifiable contract. |
| `/loop` (serial: execute inline → run commands → write evidence → close) | Section 3.3 | Drives the work; obeys the gate. |
| `/verify` (re-run commands standalone) | Section 3.4 | Anyone can re-check completion on demand (repeatability). |
| Bounded retry counter | I8 | Cost ceiling; escalates on exhaustion. |

**What the MVP deliberately omits:** subagents, `plan`, modes/completion-modes, templates, backlog, governors (cost/value/EIG), challenge/research/prioritize, learning memory, product metrics, parallel, outcome/meta-review, approval policy beyond manual.

**MVP proof (exit when true):** ≥3 real goals taken to `CLOSED`, **and at least once the gate blocked a "done" that wasn't** (a command failed and the engine refused to close). That single event proves the differentiator.

The MVP *is* Phase 1's kernel. Phase 1 then rounds it out to a usable single-product tool.

---

## 3. Phase Arc (at a glance)

| Phase | Proves (the real-world question) | Adds | Build cost | Exit proof |
|-------|----------------------------------|------|-----------|-----------|
| **1 — Spine** | "Can it refuse to claim done until verification actually passes?" | MVP kernel + scope guard + lint hook | S (weekend) | ≥3 real goals closed; ≥1 false-done caught |
| **2 — Daily Driver** | "Can I run a big multi-week goal — like a React-JS → Next/TS migration — without losing rigor or wallowing in serial slog?" | subagents (executor/reviewer/verifier), `/plan` with `produces/consumes`, **wave-based execution**, modes + completion modes, Founder Mode, templates, backlog, checkpoints, interruption, RECONTRACT | M–L (2–3 wks) | **A migration-style goal** across ≥2 products; waves used for real; backlog + interrupt used for real |
| **3 — Intelligence & Economics** | "Does it stop me wasting effort and reuse what works?" | researcher(+challenge), CHALLENGE/PRIORITIZE/RESEARCH, cost+value/effort+EIG governors, learning memory (decay), dependency graph, full approval policy, `production` profile | M–L (2–4 wks) | ≥1 goal rejected/deferred by PRIORITIZE; ≥1 pattern reused; ≥1 EIG early-stop |
| **4 — Outcome Loop** | "Did the shipped thing actually move the metric, and does that teach the next goal?" | OUTCOME verification, META-REVIEW, full RETROSPECTIVE, product-metrics memory wired to telemetry | M (gated on live products) | ≥1 ACHIEVED + ≥1 NOT_ACHIEVED outcome; PRIORITIZE demonstrably shifts |

Phases mirror a founder's own maturation: **prove the gate → live daily across big real goals → get economically smart → close the real-world feedback loop.** Phase 4 is naturally last because it *requires* shipped products with metrics.

---

## 4. Phase Detail

### Phase 1 — The Spine *(essential; the MVP rounded out)*
**Build order:** (1) memory schemas `contract/state/registry/active` → (2) `stop_gate` hook → (3) `/goal` intake → (4) `/loop` serial executor → (5) `/verify` → (6) `session_start` context loader → (7) `pre_tool_use` scope guard + `post_tool_use` lint (optional polish).
**Live invariants:** I1, I2, I3, I4, I7, I8.
**Not here:** everything in Section 2's omit list.
**Exit:** MVP proof (Section 2) + the engine has managed at least one of its *own* Phase-2 tasks (first dogfood).

### Phase 2 — Daily Driver *(essential for solo-founder fit, including big migrations)*
**Build order:**
1. Route execution through the **`executor`** subagent (Task), add **`verifier`** (judgment + confidence) and **`reviewer`** — now I3 covers non-mechanical criteria, not just commands.
2. **`/plan` with `produces/consumes`** — the plan author declares what each task emits and what it depends on, so the wave analyzer can schedule. *This is load-bearing from day one; serial-only plans are valid as a degenerate case but the schema exists from the start.*
3. **Wave-based execution in `/loop`** — `wave-analyzer.md` runs every tick; parallel tasks go to separate worktrees (I11). `execution.style: serial` is a per-goal opt-out, never the default.
4. **Execution + completion modes + Founder Mode + templates + CLASSIFY stage** — the velocity unlock; auto-pick path + bar.
5. **Backlog + interruption + checkpoints** — capture discoveries (I19), honor interrupts at safe points (I18), checkpoint before reconcile/deploy/close/RECONTRACT (I15).
6. **RECONTRACT** — the only legitimate scope-growth path.
7. **Worktree tooling** — `EnterWorktree`/`ExitWorktree` integrated into `/loop`'s dispatch; default separate worktrees per parallel task.

**Live invariants added:** I11 (parallel isolation), I12 (confidence gate), I15, I16, I18, I19, I20.
**Exit:** the arc table's Phase-2 proof — **a migration-style goal with real wave parallelism**, run on ≥2 real products, with backlog + interrupt used for real.

### Phase 3 — Intelligence & Economics *(mostly optional; add per pain)*
**Build order, by marginal proof value:** (1) **cost governor budgets + value/effort + EIG anti-perfectionism** (I9, I17) — stops waste, immediate ROI. (2) **researcher(+challenge)** + CHALLENGE/PRIORITIZE/RESEARCH — thinks before building. (3) **Resource Allocation model** (`resources.json` + priority = impact×confidence×alignment÷effort + focus-capacity WIP limit, I21) + **Product Lifecycle** prior (Section 0.3) — portfolio prioritization across products; pairs naturally with PRIORITIZE. (4) **learning memory** with decay/archival (I13) — reuse. (5) **dependency graph** in registry + **full profile-driven approval policy** + `production` profile (I10).
**Exit:** Phase-3 proof (a real reject/defer, a real reuse, a real early-stop).

### Phase 4 — Outcome Loop *(optional until products are live)*
**Build order:** (1) **OUTCOME verification** + `outcome.md` wired to a real telemetry source. (2) **product-metrics memory** (+ `lifecycle` field; OUTCOME may recommend lifecycle advance, Section 0.3). (3) **META-REVIEW emitting 4-dimensional success** (technical/business/learning/strategic, Section 2.3) feeding PRIORITIZE priors. (4) full **RETROSPECTIVE** automation.
**Live invariants added:** I14.
**Exit:** Phase-4 proof (one ACHIEVED, one NOT_ACHIEVED, and evidence that PRIORITIZE changed behavior as a result).

---

## 5. Essential vs Optional (every capability mapped)

| Capability | Phase | Essential? | Rationale |
|------------|-------|-----------|-----------|
| Contract + verifiable criteria | 1 | **Essential** | The definition of done (I2). |
| `stop_gate` mechanical verification | 1 | **Essential** | The thesis (I3/I7). |
| Durable/idempotent state, single active goal | 1 | **Essential** | Reliability floor (I1/I4). |
| `/verify` standalone | 1 | **Essential** | Repeatable checking. |
| Bounded retries | 1 | **Essential** | Cost ceiling (I8). |
| executor / reviewer / verifier subagents | 2 | **Essential** | Independent judgment for non-mechanical criteria (I3 fully). |
| `/plan` + PLAN/REVIEW (folder shape) | 2 | **Essential** | Scoped, reviewable units. Plans are folders: `00-overview.md` (DAG) + `NN-<phase>.md` (TDD steps) + `tracking.md` (live ledger the executor updates per step). |
| **`produces`/`consumes` in plan** | 2 | **Essential** *(corrected in v2.3.1)* | Topological dependency signal; without this, wave analysis cannot work. |
| **Wave-based execution in `/loop`** | 2 | **Essential** *(corrected in v2.3.1)* | Default for any non-trivial goal. Serial is per-goal opt-out. See Section 9. |
| **Worktree isolation per parallel task** | 2 | **Essential** *(corrected in v2.3.1)* | I11 enforcement. Without it, parallel is unsafe. |
| Execution + completion modes, Founder Mode, templates | 2 | **Essential** *(for founder fit)* | Velocity-by-default; the whole v2.2 reframe. |
| **CLASSIFY stage** (S2) | 2 | **Essential** *(founder)* | Auto-selects path + bar; low-confidence ⇒ confirm (I20). Pairs with modes/templates. |
| Backlog | 2 | **Essential** *(founder)* | Don't lose discoveries; anti-scope-creep (I19). |
| Checkpoints + interruption | 2 | Essential | Safe control of a running loop (I15/I18). |
| RECONTRACT | 2 | Essential | Legitimate scope change. |
| Cost / value-effort / EIG governors | 3 | **Optional** | High ROI but framework works without it; add when waste hurts. |
| CHALLENGE / PRIORITIZE / RESEARCH + researcher | 3 | **Optional** | Quality-of-decision; manual judgment suffices early. |
| **Resource Allocation** (hours/tokens/focus + priority score) | 3 | **Optional** | Portfolio leverage; matters once juggling multiple products (I21). |
| **Product Lifecycle** prior | 3 | **Optional** | Auto-raises rigor as a product matures; manual mode-pick suffices early. |
| Learning memory (patterns/decay) | 3 | Optional | Compounding benefit; zero value on goal #1. |
| Dependency graph + full approval policy + `production` | 3 | Optional | Needed only at multi-goal scale / for risky work. |
| OUTCOME / META-REVIEW / product metrics | 4 | **Optional** | Requires live products + telemetry to mean anything. |
| **4-dimensional success** (replaces `worth_it`) | 4 | **Optional** | Honest multi-axis read; only meaningful once OUTCOME exists (Section 2.3). |

**Rule of thumb:** Phases 1–2 are the product. Phases 3–4 are leverage you earn once 1–2 are proven.

---

## 6. Migration Paths

**Design that makes migration trivial:** memory is file-based with **additive frontmatter**, and the engine reads **missing fields as safe defaults (capability off)**. Therefore every migration is forward-only and non-destructive.

| Artifact | P1 | P2 | P3 | P4 | Migration rule |
|----------|----|----|----|----|----------------|
| `contract.md` | criteria + commands + mandatory | + classification `{taxonomy, execution_mode, completion_mode, template, confidence}` | + `budgets`, `business_outcome` | + outcome metric binding | absent field → default (`strict`/manual, no budget, no outcome). Old contracts valid as-is. |
| `state.json` | core + retries | + `checkpoints`, `control`, **`waves`**, **`lanes`** | + `value_effort`, `eig`, dep refs | + outcome status | unknown keys ignored; missing keys = feature off. |
| `plan/` folder | (no plan in P1; inline `/loop`) | **schema 1: `plan.md`** with `scope_paths`, `produces[]`, `consumes[]`, `depends_on[]`, `parallelizable` | **schema 2: `plan/00-overview.md` + `NN-<phase>.md` + `tracking.md`**. Schema 2 frontmatter adds `phase_file` per task | unchanged | **schema 1 ⇒ legacy path; `/loop` emits `PLAN_LEGACY_FORMAT_DETECTED` and the founder is expected to run `migrate-single-file-plan.sh <id>`**. No `plan/` folder ⇒ P1 inline execution. Empty produces/consumes ⇒ serial fallback. |
| Execution path | inline (main thread) | via `executor` subagent + wave dispatch + worktrees | + researcher subagent | unchanged | per-goal flag selects inline vs subagent; closed goals untouched. |
| Profiles/modes | none (single manual bar) | `founder` default + modes | + `production` + policy matrix | unchanged | no mode field ⇒ P1 manual bar. Modes are opt-in per goal. |
| New stores | — | `templates/`, `backlog.json`, `checkpoints/`, **`worktrees/`** | `memory/patterns`, dep graph, `research.md`, **`resources.json`** | `memory/products` (**+lifecycle**), `outcome.md`, **4-dim success in registry** | new files start empty; no backfill needed. |
| Hooks | session_start, stop_gate (+scope/lint) | + interruption handling | + cost/EIG/approval checks | + outcome scheduling | hooks are additive registrations; a partial install still runs. |

**Schema stamp:** `state.json`/`registry.json` carry `schema: 1|2|3|4`. The engine applies phase-appropriate defaults by stamp. **A goal started under schema N keeps schema-N semantics after an upgrade** (its mode is recorded); only *new* goals adopt new capabilities. This means you can upgrade mid-stream without freezing or rewriting in-flight work.

**Downgrade / rollback:** because additions are inert-by-default, removing a later phase's hooks/skills leaves earlier-schema goals fully functional. Phase boundaries are reversible.

---

## 7. Proof-First Operating Rules

1. **Phase gate = real-world proof, not feature count.** A phase is "done" only when its Exit proof (the arc table) is met on *real* goals — including the framework's own development.
2. **Dogfood ladder:** P1 manages P2's construction; P2 manages P3's; etc. If the framework can't comfortably build its own next phase, that's the signal to fix, not to proceed.
3. **Kill/defer criteria:** if a Phase-3/4 capability isn't pulled by real pain after two weeks of use, defer it indefinitely — the spec keeps it on the shelf; you are not obligated to build the ceiling.
4. **Protect the kernel:** no phase may weaken I1–I4 or I7. New modes lower *bars* (contractually, I16), never the *gate*.
5. **One product first, then breadth:** prove Phase 1–2 on a single real product before exercising multi-product memory/prioritization (Phase 3+).
6. **Default to the real-work shape:** if a default works for toy goals but fails for migration goals, it's the wrong default. Phase 2's exit proof is a migration (see Section 9), not a one-line patch.

---

## 8. Sequenced Build Checklist (concrete)

```
PHASE 1  (prove the gate)
  [ ] contract.md / state.json / registry / active schemas
  [ ] stop_gate hook (block close until verification_commands pass)
  [ ] /goal  → /loop (serial) → /verify
  [ ] session_start loader; pre_tool_use scope guard; post_tool_use lint
  [ ] PROOF: 3 real goals; ≥1 false-done caught; first self-hosted task

PHASE 2  (daily driver across products, migration-shaped)
  [ ] executor + verifier(+confidence) + reviewer subagents
  [ ] /plan with produces/consumes/depends_on/scope_paths (load-bearing from day 1)
  [ ] wave-analyzer.md inline in /loop; worktree-per-parallel-task
  [ ] execution modes + completion modes + Founder Mode + templates + CLASSIFY (S2)
  [ ] backlog.json + interruption (PAUSE/CANCEL) + checkpoints
  [ ] RECONTRACT (version-bound, recorded)
  [ ] PROOF: migration-style goal with real wave parallelism across ≥2 products

PHASE 3  (intelligence & economics — add per pain)
  [ ] cost/value-effort/EIG governors
  [ ] researcher(+challenge) + CHALLENGE/PRIORITIZE/RESEARCH
  [ ] resource allocation (resources.json + priority score + focus cap) + product lifecycle prior
  [ ] learning memory (decay) + dependency graph + approval policy + production
  [ ] PROOF: a real reject/defer, a real reuse, a real early-stop

PHASE 4  (outcome loop — once products are live)
  [ ] OUTCOME verification + telemetry binding + outcome.md
  [ ] product-metrics memory (+lifecycle) + META-REVIEW (4-dim success) + full RETROSPECTIVE
  [ ] PROOF: one ACHIEVED, one NOT_ACHIEVED, PRIORITIZE shifts
```

---

## 9. The Migration Proof (why v2.3.1 was needed)

**The scenario:** migrate a 5-year-old React-JS codebase to Next.js + TypeScript. Hundreds of files. The work decomposes naturally:

- **Foundation tasks** — shared types, build config, lint config, codemods
- **Component migrations** — every `.jsx` file becomes `.tsx` with proper types
- **Page conversions** — `pages/*.js` → Next.js conventions + types
- **API route migrations** — `pages/api/*` → typed handlers
- **Test migrations** — Jest + React Testing Library, fully typed
- **Verification** — full repo builds, all tests green, type-check clean

**Why serial-by-default is the wrong shape for this:** the dependency graph is sparse. Component migrations touch different files; they consume `Types.Button.v1` and emit `Comp.Button.typed.v1`, but they don't touch each other. With 200 components at ~5 minutes per component, serial is ~17 hours. With 4 parallel lanes on disjoint scope, the same 200 components finish in ~4 hours — and the wall-clock gap widens linearly with repo size.

**Why `produces`/`consumes` are load-bearing (not optional metadata):** the topological signal — `T2.consumes = [Types.Button.v1]` from `T1.produces` — is the only way to know *which* migrations can run in parallel without conflicts. File-level `scope_paths` is the safety net, but a renamed interface (a `produces`) gates downstream consumers even when they touch different files. Without the topological signal, the analyzer can only detect file conflicts, not logical ordering.

**Why worktrees are first-class:** a 5-year codebase has shared config files (tsconfig, jest.config, eslint). Two parallel migrations might both want to update `tsconfig.json`. Without separate worktrees + deterministic reconciliation, conflicts cascade and the framework's value proposition collapses.

**What the Phase 2 exit proof looks like, concretely:**

A migration goal where:
- The plan has ≥20 tasks with declared `produces`/`consumes`
- The analyzer produces ≥3 distinct waves with ≥2 parallel-eligible tasks per wave
- Each parallel task runs in its own worktree (verified via `git worktree list`)
- Wave completion is verified by the gate (`/verify` returns `COMPLETE`)
- The total wall-clock time is *meaningfully* less than the serial equivalent (criterion: ratio < 0.6 for ≥3 tasks per wave)

If the framework can't deliver that ratio on real migration work, Phase 2 isn't done — even if the gate works, the engine would be the wrong shape for the founder's actual workload.

---

**Bottom line:** the MVP is a contract plus a hook that won't let you lie about "done." The next thing is **the engine that runs real work — and real work, for a solo founder with multiple products, is migrations, not one-line patches.** Every step is additive, default-off, and reversible, so the roadmap can be walked at a founder's pace without ever rewriting what already works.
```