# Loop Engine — Autonomous Software Engineering Execution Framework

**Specification v2.3 — specification only, no implementation code.**

**Optimized for a solo founder shipping multiple products: velocity by default, rigor on demand — without ever shipping unverified work or losing a discovery.**

The original guarantees — **reliability · repeatability · verifiable completion · low token consumption** — are preserved as *floors*, **mode-scaled**: a prototype is held to a prototype bar, a revenue path to a strict bar. Speed never means lenient grading; it means a smaller, explicitly-declared contract verified the same rigorous way.

> **v2.3 reopens the v2.2 freeze** to add four founder-portfolio capabilities: an explicit **Goal Classification** stage, a **Product Lifecycle** model, a **Resource Allocation** model, and a **four-dimensional success** assessment replacing `worth_it`. They sit on the existing layers — **no new skills, agents, or hooks** — and preserve every prior guarantee. Roadmap placement: Classification → Phase 2; Lifecycle, Resource Allocation, 4-dim success → Phase 3/4.

---

## 0.1 Refinement Maps

**v2.2 (founder reframe):** execution modes · goal templates · opportunity backlog · completion modes · anti-perfectionism (EIG) · product-metrics memory · interruption protocol · goal taxonomy · Founder Mode default · meta-review.

**v2.3 (portfolio additions):**

| # | Addition | Lands in | Guard |
|---|----------|----------|-------|
| 1 | **Goal Classification stage** (after Clarify) → taxonomy, execution_mode, completion_mode, template, **confidence** | Stage **S2**; `goal` skill | **Sets defaults, not the gate; low confidence ⇒ user confirmation (I20)** |
| 2 | **Product Lifecycle** (idea→validation→early_users→growth→scale→maintenance) | §0.3; product memory §6 | Influences *default* modes only; never a gate |
| 3 | **Resource Allocation** (hours · token budget · focus capacity) + priority = impact×confidence×strategic_alignment ÷ effort | §0.4; PRIORITIZE; `resources.json` | **Ranks & bounds; founder commits; never auto-starts or overrides a gate (I21)** |
| 4 | **Four-dimensional success** replaces `worth_it` | META-REVIEW S16; registry; product memory | Mirrors the four feedback loops; learning, non-gating |

---

## 0. Design Invariants

**Preserved (v1–v2.2), terse:** I1 one active goal · I2 contract = source of "done" (immutable; change=version) · I3 agents never self-certify · I4 durable/idempotent/resumable · I5 completion layered, resolved once · I6 pointers not logs · I7 hooks enforce · I8 bounded retries→escalate · I9 cost+value/effort governor (recommends, never auto-completes) · I10 approvals policy-driven, recorded, version-bound · I11 parallel = isolation + data contracts · I12 score+confidence gate · I13 learning memory advisory + decaying · I14 technical completion ≠ business success · I15 checkpoint before major transitions · **I16 the bar is declared, not graded leniently** · **I17 anti-perfectionism only trims above the bar** · **I18 interruptions are safe-point + checkpointed** · **I19 discoveries go to the backlog, not the scope.**

**v2.3 invariants:**

| # | Invariant |
|---|-----------|
| I20 | **Classification sets defaults, not the gate; uncertainty escalates.** CLASSIFY proposes `{taxonomy, execution_mode, completion_mode, template}` with a `confidence`. Below threshold it **requires human confirmation**. Classification only selects the *declared bar's defaults* — it never tightens or loosens the verification gate (the contract + I16 still govern). |
| I21 | **Resource allocation ranks and bounds; the founder commits.** `priority = impact×confidence×strategic_alignment ÷ effort` orders candidates within `hours`/`token_budget`/`focus_capacity`. It recommends PROCEED/DEFER/REJECT and respects focus capacity (a WIP limit). It **never auto-starts work beyond capacity, and never overrides a completion gate** (extends I9). |

---

## 0.2 Founder-First Defaults (the primary lever)

### Execution modes — pick the *path*
| Mode | Use | Stages run (others skipped) | Completion | Approvals | Governors |
|------|-----|------------------------------|-----------|-----------|-----------|
| **prototype** | spike, demo, validate | CLARIFY(light)→CLASSIFY→PLAN(inline)→EXECUTE→VERIFY | prototype | none (auto) | EIG aggressive |
| **feature** *(founder default)* | add to a live product | CLARIFY→CLASSIFY→PRIORITIZE(quick)→CONTRACT→PLAN→loop→VERIFY→CLOSE→RETRO(light) | shippable | closure (auto_if low-risk) | value/effort + EIG |
| **production** | revenue / irreversible / scaled / security | **all 16 stages** | strict | all required | all (full rigor) |
| **research** | learning spike | CLARIFY→CLASSIFY→CHALLENGE→CONTRACT(hypothesis)→RESEARCH→EXECUTE→VERIFY→RETRO→META | research | prioritization+closure | value/effort |
| **maintenance** | bugfix, deps, ops | CLARIFY(light)→CLASSIFY→PLAN→loop→VERIFY→CLOSE | shippable | deployment (if prod) | minimal |

### Completion modes — the *bar* (declared in contract, I16)
**strict** (full mandatory set, high confidence) · **shippable** (core mandatory; non-blockers→backlog; moderate confidence) · **prototype** (1–2 demo criteria; best-effort, recorded). The verifier always judges against the declared bar; relaxed ≠ lenient.

### Goal taxonomy — the *kind* of work
**product** (user value) · **engineering** (infra/quality) · **research** (learning) · **operations** (maintenance). Drives defaults; orthogonal to mode.

### Founder Mode (default profile)
Defaults to `feature`/`prototype` by taxonomy + lifecycle · `shippable` · approvals auto under thresholds · EIG aggressive · OUTCOME only for product+revenue goals · templates on · generous parallelism. **Escalate to `production`** when revenue-critical, irreversible, scaled users, or security/compliance-sensitive.

---

## 0.3 Product Lifecycle Model **NEW**

Each product carries a `lifecycle` stage in `memory/products/<product>/`. It is a **prior** that CLASSIFY uses to default modes — never a gate.

| Lifecycle | Posture | Default execution_mode | Default completion_mode |
|-----------|---------|------------------------|--------------------------|
| **idea** | explore cheaply | prototype | prototype |
| **validation** | test demand | prototype → feature | prototype → shippable |
| **early_users** | iterate to fit | feature | shippable |
| **growth** | harden what works | feature → production | shippable → strict |
| **scale** | reliability matters | production | strict |
| **maintenance** | keep it alive | maintenance | shippable |

Lifecycle advances by founder decision; OUTCOME/META-REVIEW may *recommend* an advance (e.g., validation→early_users once an outcome is ACHIEVED). Advancing a product raises its default rigor automatically, so a maturing product is held to a higher bar without per-goal fuss.

---

## 0.4 Resource Allocation Model **NEW** (I21)

Founder-level ledger `resources.json` (portfolio-wide, not per-goal):

| Resource | Meaning | Used to |
|----------|---------|---------|
| **hours** | available focus-hours / period | bound how much can be committed |
| **token_budget** | model spend cap / period | feed the cost governor's portfolio ceiling |
| **focus_capacity** | max *committed* goals (active + scheduled) — a WIP limit | prevent overcommitment across products |

**Prioritization score** (used by PRIORITIZE over candidate goals = backlog + new):
```
priority = (impact × confidence × strategic_alignment) ÷ effort
   impact              expected value (from product metrics / business outcome)
   confidence          classification + estimate confidence
   strategic_alignment 0–1 fit with current strategy (founder-set per product/goal)
   effort              estimated hours/tokens (researcher estimate / value-effort)
```
PRIORITIZE ranks candidates by `priority`, then **commits only within `hours`, `token_budget`, and `focus_capacity`** — the rest become DEFER (parked in registry) or REJECT. The model *ranks and bounds*; the founder commits; nothing auto-starts beyond capacity (I21). This is the cross-product portfolio view sitting above the per-goal cost governor (I9).

---

## 1. Architecture

```
┌────────────────────────────────────────────────────────────────────────────┐
│ INTERFACE    /goal  /loop  /verify  /plan                          (skills)  │
├────────────────────────────────────────────────────────────────────────────┤
│ GOVERNANCE   Modes · Lifecycle · Resource Allocation · Cost(budgets+value/   │
│              effort) · Anti-Perfectionism(EIG) · Approval Policy ·           │
│              Profiles · Checkpoints                                (policy)   │
├────────────────────────────────────────────────────────────────────────────┤
│ ORCHESTRATION Engine (serial|parallel) · goal-dep scheduler · interruption   │
├────────────────────────────────────────────────────────────────────────────┤
│ WORKER       researcher(+challenge) · executor · reviewer · verifier    (4)  │
├────────────────────────────────────────────────────────────────────────────┤
│ ENFORCEMENT  SessionStart·PreToolUse·PostToolUse·Stop·PreCompact (unchanged) │
├────────────────────────────────────────────────────────────────────────────┤
│ MEMORY       contract·research·plan·state·journal·evidence·approvals·        │
│              checkpoints                                                      │
├────────────────────────────────────────────────────────────────────────────┤
│ KNOWLEDGE    CLAUDE.md · profiles/ · modes · templates/ · backlog ·          │
│              resources.json · memory/(patterns + products[+lifecycle]) · registry │
└────────────────────────────────────────────────────────────────────────────┘
```
**Still 4 skills, 4 subagents, 6 hooks.** v2.3 adds two governance models (Lifecycle, Resource Allocation), one stage (CLASSIFY), one ledger file, and a richer META output — all on existing layers.

---

## 2. Stage Model (16 stages, mode-gated)

| # | Stage | Out | Success | Founder note |
|---|-------|-----|---------|--------------|
| S1 | CLARIFY | intent + business outcome | no blocking ambiguity | light in prototype/maintenance |
| S2 | **CLASSIFY** **NEW** | `{taxonomy, execution_mode, completion_mode, template, confidence}` | classification produced; conf ≥ threshold ⇒ auto, else **user confirms (I20)** | reads lifecycle + templates + similar past goals |
| S3 | CHALLENGE *(researcher)* | failure modes, alternatives, effort estimate | critical risks resolved | skipped in prototype/maintenance |
| S4 | PRIORITIZE | PROCEED/DEFER/REJECT (**ranked by priority score, bounded by resources**) | recorded | reads backlog + product metrics + **resources.json** |
| S5 | CONTRACT | contract (carries the S2 classification + criteria + threshold + budgets) | approval (policy) + verifiable | template-seeded |
| S6 | RESEARCH *(researcher)* | research.md (reuses S3) | unknowns answered | as-needed |
| S7 | PLAN | DAG (scope_paths, produces/consumes, parallel) | coverage+acyclic + arch approval | inline in prototype |
| S8 | EXECUTE | scoped diff | in-scope, green, in-budget | emits discoveries→backlog |
| S9 | REVIEW | PASS/CHANGES | reviewer PASS | light in prototype |
| S10 | TEST | evidence | all exit 0 | mode-scaled command set |
| S11 | VERIFY | binary + score + confidence vs declared bar | mandatory satisfied ∧ conf≥floor | bar set by mode (I16) |
| S12 | CLOSE | checkpoint→integrate | deploy+closure approvals (policy) | auto under thresholds |
| S13 | RETROSPECTIVE | retro + pattern confidence updates | captured | light/auto in fast modes |
| S14 | OUTCOME VERIF. | ACHIEVED/NOT/PENDING | metric evaluated | product+revenue only by default |
| S15 | RECONTRACT | checkpoint→new version + impact diff | pivot approval | only legit scope growth (I19) |
| S16 | **META-REVIEW** | **4-dim success (below)** + lesson | recorded to product memory + registry | tunes future PRIORITIZE |

### 2.1 Approval policy & 2.2 Interruption protocol — unchanged from v2.2
Decision points `{prioritization, contract, architecture, pivot, deployment, closure}` per profile (I10). Interruption PAUSE/REDIRECT/CANCEL at safe points + checkpoint (I18).

### 2.3 Four-Dimensional Success **NEW** (META-REVIEW output; replaces `worth_it`)
Each goal closes with four independent verdicts (`yes | partial | no | pending`), mirroring the framework's four feedback loops:

| Dimension | Question | Sourced from | Feeds |
|-----------|----------|--------------|-------|
| **technical_success** | Was it built correctly? | VERIFY verdict (I3/I12) | engineering pattern confidence |
| **business_success** | Did it move the metric? | OUTCOME (I14) | product metrics, impact priors |
| **learning_success** | Did we gain reusable knowledge? | patterns added/confidence (I13) | learning memory |
| **strategic_success** | Did it advance strategy/positioning? | founder judgment vs strategic_alignment | resource allocation, lifecycle advance |

These are recorded per goal in `registry.json` and `memory/products/<product>/`, and become priors for the next goal's PRIORITIZE score (§0.4). A goal can be `technical_success:yes` but `business_success:no` — the honest, multi-dimensional truth `worth_it` flattened away.

---

## 3. Skills (4) — v2.3 deltas
- **`goal`** — CLARIFY→**CLASSIFY**→CHALLENGE→PRIORITIZE→CONTRACT + RECONTRACT + META-REVIEW. v2.3: runs CLASSIFY (proposes classification + confidence; confirms with user when low, I20); PRIORITIZE applies the **resource-allocation score** + focus-capacity bound (I21); META-REVIEW emits the **4-dim success** verdict.
- **`plan`** — RESEARCH→PLAN (unchanged).
- **`loop`** — engine + checkpoints + governors + interruption + dep scheduling; schedules OUTCOME + META-REVIEW (unchanged).
- **`verify`** — technical gate (binary+score+confidence) vs declared bar + OUTCOME verification (unchanged).

## 4. Subagents (4) & 5. Hooks (6) — unchanged from v2.2
`researcher(+challenge)` · `executor` · `reviewer` · `verifier`; SessionStart/PreToolUse/PostToolUse/Stop/PreCompact (+UserPromptSubmit). CLASSIFY, Lifecycle, and Resource Allocation are `goal`-skill + memory concerns — they need no new worker or hook.

---

## 6. Memory Design (v2.3 additions in **bold**)
```
.loop/
├─ profiles/{founder,production,prototype,research,maintenance}.md
├─ templates/*.md
├─ backlog.json
├─ **resources.json**                     # NEW: hours · token_budget · focus_capacity (portfolio ledger)
├─ memory/
│  ├─ patterns/  retrospectives/  index.json
│  └─ products/<product>/metrics.md        # **+ lifecycle field** + 4-dim success history
├─ registry.json   # goals: + taxonomy, mode, **classification_confidence**, outcome_status,
│                  #        **{technical,business,learning,strategic}_success**; dependency graph
├─ active
└─ goals/<goal-id>/
   ├─ contract.md   # carries S2 classification {taxonomy, execution_mode, completion_mode, template}
   ├─ research.md  state.json  journal.nav
   ├─ plan/        # schema 2 (current): 00-overview.md + NN-<phase>.md + tracking.md
   │               # schema 1 (legacy): plan.md remains; journal emits PLAN_LEGACY_FORMAT_DETECTED
   ├─ approvals/   checkpoints/
   └─ evidence/{tests,reviews,verification.md,outcome.md}
```
- **`resources.json`** — portfolio ledger (§0.4). Read by PRIORITIZE; updated as goals commit/close.
- **`products/<product>/metrics.md`** — adds **`lifecycle`** (§0.3) and a **4-dim success log** per goal. Advisory (I13 class).
- **`registry.json`** — per goal stores `classification_confidence` and the **four success verdicts** (replacing `worth_it`); keeps dependency graph + `outcome_status`.
- **`contract.md`** — the classification record from S2 is written here at S5; `completion_mode` still declares the bar (I16).

---

## 7. Orchestration Flow

### 7.1 Founder fast-path (feature/prototype)
```
CLARIFY ─▶ CLASSIFY ─(conf<thr? confirm with user)─▶ [PRIORITIZE: score=impact×conf×align÷effort,
                                                       bound by resources] ─▶ CONTRACT(shippable) ─▶ PLAN(inline)
   ┌── interruption PAUSE/REDIRECT/CANCEL (safe point + checkpoint) ◀────────────────────────┐
   ▼                                                                                          ▼
 honor control          EXECUTE→REVIEW(→discoveries:backlog) ─▶ TEST ─▶ VERIFY(declared bar)
                          ▲ EIG: at-bar? stop polishing                  └─COMPLETE─▶ checkpoint ─▶ CLOSE ─▶ RETRO
```

### 7.2 Production path = full 16-stage pipeline
CLARIFY→CLASSIFY→CHALLENGE→PRIORITIZE→CONTRACT(strict)→◇→RESEARCH→PLAN→◇→loop→VERIFY(strict)→checkpoint→◇deploy→◇closure→CLOSE→RETRO→**OUTCOME**→**META-REVIEW(4-dim)**.

### 7.3 Strategic loop (now 4-dimensional)
```
VERIFY → OUTCOME → META-REVIEW{technical, business, learning, strategic} ──▶ products/<p>/metrics.md
            │                                                                      │ (impact + strategic_alignment priors)
            └─ may recommend lifecycle advance (§0.3) ──▶ raises default rigor     ▼
                                                          next goal's CLASSIFY + PRIORITIZE
```

---

## 8. Recovery & Control — v2.2 paths preserved; v2.3 notes
8.1 ambiguous · 8.2 failed-test/INCOMPLETE · 8.3 blocked/reconcile · 8.4 budget **or** underwater · 8.5 RECONTRACT · 8.6 incomplete/low-confidence · 8.7 checkpoint rollback · 8.8 outcome-not-achieved · 8.9 EIG anti-perfectionism stop · 8.10 interruption · 8.11 meta-review. **v2.3:**
- **8.12 Low classification confidence** — CLASSIFY `confidence < threshold` → **AskUserQuestion** to confirm/correct taxonomy/mode/template before any build cost; user override is recorded and seeds the contract (I20). Never auto-proceeds on an uncertain classification.
- **8.13 Over-capacity** — if committing a goal would exceed `focus_capacity`/`hours`/`token_budget`, PRIORITIZE returns **DEFER** (parked, ranked) rather than starting it; the founder may raise resources or drop a lower-priority commitment (I21). Never silently overcommits.

---

## 9. Sample Lifecycles

### 9.1 Fast-path — *"Waitlist landing page for Product B"*
1. **CLARIFY** — capture intent + outcome (reduce pre-launch drop-off).
2. **CLASSIFY** — Product B `lifecycle=idea` → defaults `taxonomy=product, execution_mode=prototype, completion_mode=prototype, template=landing-page`, **confidence 0.92** → auto-accept (no confirmation needed).
3. **PRIORITIZE** — `impact` high (gates launch), `confidence` 0.9, `strategic_alignment` 0.8, `effort` tiny → high score; within `focus_capacity` → **PROCEED**.
4. **PLAN(inline)→EXECUTE** — discovery "reusable capture component" → backlog (I19).
5. **VERIFY(prototype bar)→CLOSE** — ~5 stages. No OUTCOME/META yet (idea stage).

### 9.2 Production — *"Make CSV export faster"* (Product A `lifecycle=growth`)
CLASSIFY: lifecycle=growth → defaults nudge toward `production`/`strict`; **confidence 0.7 < threshold ⇒ user confirms** "yes, production" (I20). Full pipeline → VERIFY(strict, confidence-gated) → deploy/closure approvals → OUTCOME(+14d: tickets −34% ACHIEVED) → **META-REVIEW**: `technical_success:yes, business_success:yes, learning_success:yes (streaming-serializer pattern reinforced), strategic_success:partial`. Recommends Product A `growth→scale`. Failure branches unchanged (low-confidence→UNVERIFIED, underwater→ESCALATE, bad reconcile→rollback, NOT_ACHIEVED→follow-up goal).

---

## 10. Folder Structure (v2.3)
```
loop-engine/
├─ CLAUDE.md   FRAMEWORK_SPEC.md   ROADMAP.md
├─ .claude/
│  ├─ skills/{goal,plan,loop,verify}/SKILL.md
│  ├─ agents/{researcher,executor,reviewer,verifier}.md           # 4
│  └─ hooks/{session_start,user_prompt_submit,pre_tool_use,post_tool_use,stop_gate,pre_compact}  # 6
└─ .loop/
   ├─ profiles/*.md   templates/*.md   backlog.json   **resources.json**   registry.json   active
   ├─ memory/{patterns/,retrospectives/,index.json, products/<product>/metrics.md}  # +lifecycle, +4-dim success
   └─ goals/<goal-id>/{contract,research,plan,state,journal}.* {approvals/,checkpoints/,evidence/}
```

---

## 11. How each target stays guaranteed (v2.3)

| Target | Mechanism |
|--------|-----------|
| **Velocity** | Modes collapse the pipeline; **CLASSIFY auto-selects path/bar** (confirm only when unsure); templates seed contracts; EIG stops gold-plating; backlog absorbs ideas. |
| **Reliability** | Serial-by-default + dep scheduler (I1), idempotent state (I4), checkpoints + safe-point interruption (I15/I18), parallel isolation (I11), deterministic hooks (I7), **resource focus-capacity prevents overcommit (I21)**. |
| **Repeatability** | Versioned contract (I2), resolve-once profiles/modes (I5/I10), decaying patterns + product metrics + **4-dim success priors** keep prioritization honest (I13), standalone `/verify`. |
| **Verifiable completion** | No self-certification (I3); declared-bar verification (I16); confidence-gated verdict (I12); **classification never moves the gate (I20)**; technical vs. outcome separation (I14); **technical_success is one of four, never the whole story**. |
| **Low token consumption** | Pointers/slices (I6), fewer stages in fast modes, merged researcher + reuse, memory-by-index, enforced budgets + value/effort + EIG (I9/I17), **resource ledger caps portfolio spend**. |

> **Net of v2.3:** the same verification spine, now fronted by an explicit **classify → prioritize-by-resources** intake and closed by a **four-dimensional success** read that feeds a **lifecycle-aware** portfolio. The founder decides *what* to build (resource-ranked), the system decides *how rigorously* (classified by lifecycle), and the gate still decides *whether it's actually done* (unchanged). Four skills, four agents, six hooks — the surface didn't grow; the intelligence around it did.
```
