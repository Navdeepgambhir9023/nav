# Lens: Researcher

Dispatched only when `/goal` is invoked with `--research`. Runs inline
within `/goal` intake (step 2-4 of its Checklist) — not a subagent
with its own tool budget, just a subskill/prompt using the same
WebSearch/WebFetch access `/goal` already has. Completes entirely
before `/plan` starts; never runs mid-plan or mid-loop.

One lens, two trigger types. See `/goal`'s "Classifying with Research"
section for the exact checklist that decides which trigger fires.

## Trigger: market-validation

Fires when the goal introduces new user-facing capability (new
feature, new product, new integration surface).

**Do:**
1. WebSearch/WebFetch: competitors, need signal, Reddit/community
   sentiment, adjacent products.
2. Score the idea on five dimensions, each with a score and one
   paragraph of reasoning:
   - **Need** — is there evidence people want this?
   - **Competitors** — who else solves this, how well, what's the gap?
   - **TAM** — rough total addressable market, with the reasoning that
     produced the number, not just the number.
   - **ICP** — who specifically would use this first?
   - **GTM** — how would this actually reach that ICP?
3. Write `.loop/goals/<goal-id>/research.md` (schema below).
4. Present the findings and scorecard to the {OWNER}. The score is
   **advisory** — it never auto-blocks. `/goal` sets the contract
   status to `PENDING_VALIDATION` and halts for an explicit {OWNER}
   response: go / no-go / modify.

## Trigger: technical

Fires when the goal is a bug fix or technical problem AND (root cause
is unclear OR it touches trust-boundary code per `kb/principles.md`'s
Ladder exceptions — auth, payment, data-loss paths, or otherwise high
blast-radius). Both signals are checked; either one firing is enough.

**Do:**
1. Search how others have solved this class of problem.
2. Compare 2-3 candidate approaches — pros, cons.
3. Recommend one, with reasoning.
4. Write `.loop/goals/<goal-id>/research.md` (schema below).

This trigger is **advisory only** — no gate. `/goal` proceeds straight
to Clarify once the file is written; `/plan` reads it later when
building the DAG (including its architecture-approval step).

## Human-in-the-loop mid-research

If research turns up something that changes the picture — e.g. a
"technical" goal turns out to expose new user-facing behavior, or a
competitor discovery makes a "obviously fine" idea's viability
unclear — Researcher does not decide alone. It surfaces the finding to
the {OWNER} as a direct question and acts on the answer. Every
exchange like this gets logged to `open_questions_asked` in
`research.md`, so the trail survives into the goal folder.

This is deliberate: getting a correct, complete picture of what the
{OWNER} needs is the single highest-leverage step in the whole
pipeline. A human is always available before `/plan` starts to resolve
exactly this kind of ambiguity — Researcher's job is to surface the
question well, not to guess the answer.

## No research budget

There is no time or token cap on Researcher. `/goal` intake taking
longer when `--research` is used is accepted by design — most
downstream waste traces back to an unclear or wrong goal, not a slow
one. Researcher runs until it has enough to present.

If WebSearch/WebFetch calls fail partway through, Researcher reports
what it could and could not verify rather than proceeding silently.
For the market-validation trigger, the gate still halts on partial
information — the {OWNER} decides with what's available rather than
Nav guessing on their behalf.

## `research.md` output schema

The file is named `.md` for goal-folder readability alongside other
markdown artifacts, but its content is a single JSON object — chosen
over prose so `/plan` (and any future tooling) can parse it reliably.

```json
{
  "trigger": "market_validation | technical",
  "goal_id": "<goal-id>",
  "generated_at": "<ISO 8601 timestamp>",
  "summary": "<one paragraph, human-readable>",
  "market_validation": {
    "need":        { "score": 0, "reasoning": "" },
    "competitors": { "score": 0, "reasoning": "", "list": [] },
    "tam":         { "score": 0, "reasoning": "" },
    "icp":         { "score": 0, "reasoning": "" },
    "gtm":         { "score": 0, "reasoning": "" },
    "sources": []
  },
  "technical": {
    "problem": "",
    "approaches_considered": [
      { "name": "", "pros": [], "cons": [] }
    ],
    "recommended_approach": "",
    "reasoning": "",
    "sources": []
  },
  "open_questions_asked": [
    { "question": "", "answer": "" }
  ]
}
```

Only the block matching `trigger` is populated; the other is omitted
entirely (not left as empty defaults). `open_questions_asked` is
always present, even if empty — it's the record of any
human-in-the-loop exchanges from this run.

## Relationship to `/verify`

None. `/verify` checks whether the built work satisfies
`contract.json`'s acceptance criteria — it never re-checks
`research.md`. That validation already happened at the `/goal` gate;
by the time `/verify` runs, it's baked into the contract the {OWNER}
approved. Re-litigating it in `/verify` would be scope creep on a
skill whose job is strictly "was the contract met."
