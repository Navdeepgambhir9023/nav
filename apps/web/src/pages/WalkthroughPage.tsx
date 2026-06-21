import { useState } from 'react';
import { Card } from '../components/Card';
import { Mermaid } from '../components/Mermaid';

interface Step {
  id: string;
  skill: string;
  title: string;
  blurb: string;
  journalEvent: string;
  evidence: string[];
  outcome: 'pass' | 'next' | 'fail';
}

const STEPS: Step[] = [
  {
    id: 's1',
    skill: '/goal',
    title: '1. Founder writes the contract',
    blurb:
      'A vague "ship X" becomes contract.json with completion criteria, verification commands, confidence threshold, and budget. The contract is the only trust boundary.',
    journalEvent:
      '{"ts":"2026-06-20T19:00:00+05:30","event":"GOAL_STARTED","goal":"sample-goal"}',
    evidence: [
      '.loop/goals/sample-goal/contract.json (criteria: T1, T2, T3)',
      '.loop/goals/sample-goal/contract.md (human-readable)',
      '.loop/registry.json (status: ACTIVE)',
    ],
    outcome: 'pass',
  },
  {
    id: 's2',
    skill: '/plan',
    title: '2. Plan: contract → foldered DAG',
    blurb:
      'Decompose into tasks with scope_paths, produces, consumes. /plan writes a plan/ folder: 00-overview.md holds the task DAG in YAML frontmatter, one phase file per task holds bite-sized TDD steps, tracking.md is the live ledger the executor updates. Wave-analyzer groups tasks by dependency signals: topological first, then explicit depends_on, then file-level conflict detection.',
    journalEvent:
      '{"ts":"2026-06-20T19:05:00+05:30","event":"PLAN_APPROVED","tasks":3,"schema":2}',
    evidence: [
      '.loop/goals/sample-goal/plan/00-overview.md (DAG: T1 → T2 || T3)',
      '.loop/goals/sample-goal/plan/01-types.md (T1: 7 TDD steps)',
      '.loop/goals/sample-goal/plan/tracking.md (3 unchecked top-level boxes)',
      'wave-analyzer output: W1={T1}, W2={T2, T3} (parallel)',
    ],
    outcome: 'pass',
  },
  {
    id: 's3',
    skill: '/loop',
    title: '3. Wave 1: T1 (serial)',
    blurb:
      'Only one task — no parallel-eligible peers. Dispatched alone. Executor reads 01-types.md for the 7 TDD steps, implements each in order, flips tracking.md after each, and returns steps_completed[] + tracking_commits[]. Reviewer cross-checks those against tracking.md and git log.',
    journalEvent:
      '{"ts":"2026-06-20T19:10:00+05:30","event":"WAVE_DISPATCHED","wave":1,"tasks":["T1"]}\n{"ts":"2026-06-20T19:14:00+05:30","event":"TASK_EXECUTED","task":"T1","reviewer":"PASS","steps_completed":[1,2,3,4,5,6,7]}',
    evidence: [
      '.loop/goals/sample-goal/src/feature-a.js (T1 scope)',
      '.loop/goals/sample-goal/plan/tracking.md (T1: 7/7 boxes checked)',
      '.loop/goals/sample-goal/evidence/reviews/T1.md',
    ],
    outcome: 'pass',
  },
  {
    id: 's4',
    skill: '/loop',
    title: '4. Wave 2: T2 + T3 (parallel)',
    blurb:
      'Two tasks with disjoint scope_paths and no consumes edges. Dispatched in worktrees simultaneously. Both PASS review.',
    journalEvent:
      '{"ts":"2026-06-20T19:15:00+05:30","event":"WAVE_DISPATCHED","wave":2,"tasks":["T2","T3"]}\n{"ts":"2026-06-20T19:20:00+05:30","event":"WAVE_COMPLETED","all_pass":true}',
    evidence: [
      '.loop/goals/sample-goal/src/feature-b.js (T2 scope)',
      '.loop/goals/sample-goal/src/feature-c.js (T3 scope)',
      '.loop/goals/sample-goal/evidence/reviews/T2.md',
      '.loop/goals/sample-goal/evidence/reviews/T3.md',
    ],
    outcome: 'pass',
  },
  {
    id: 's5',
    skill: '/verify',
    title: '5. Mechanical + whole-contract verification',
    blurb:
      'First, mechanical: run every contract.verification_commands[] entry, capture stdout/stderr/exit. Then whole-contract: dispatch verifier subagent, judge each criterion against its declared method, score against confidence_threshold.',
    journalEvent:
      '{"ts":"2026-06-20T19:25:00+05:30","event":"VERIFIER_VERDICT","verdict":"COMPLETE","score":0.95,"threshold":0.7}',
    evidence: [
      '.loop/goals/sample-goal/evidence/tests/unit.txt (PASS)',
      '.loop/goals/sample-goal/evidence/tests/lint.txt (PASS)',
      '.loop/goals/sample-goal/evidence/verification.md (verdict: COMPLETE)',
    ],
    outcome: 'pass',
  },
  {
    id: 's6',
    skill: '/loop (24b)',
    title: '6. KB UPDATE — append product truth',
    blurb:
      'Engine reads kb/*.md. New components (feature-a, feature-b, feature-c) get appended to kb/architecture.md under "## Imported YYYY-MM-DD from goal sample-goal (step 24b)". If a KB_GAP surfaces founder-curated content the engine can\'t fill, halt CLOSE.',
    journalEvent:
      '{"ts":"2026-06-20T19:27:00+05:30","event":"KB_UPDATE_COMPLETED","files_updated":["kb/architecture.md"],"sections_added":1,"goal_id":"sample-goal"}',
    evidence: [
      'kb/architecture.md (appended with three new components)',
    ],
    outcome: 'pass',
  },
  {
    id: 's7',
    skill: '/debt (24a-pre)',
    title: '7. DEBT HARVEST — collect ponytail: shortcuts',
    blurb:
      'Engine greps source for ponytail: comments. Parses ceiling + upgrade path. Appends new entries to .loop/memory/debt.nav. No-trigger markers (missing ceiling OR upgrade) flagged as rot risk. Idempotent — re-runs skip already-tracked file:line.',
    journalEvent:
      '{"ts":"2026-06-20T19:28:00+05:30","event":"DEBT_HARVEST_COMPLETED","scanned":3,"new_entries":2,"no_trigger":0}',
    evidence: [
      '.loop/memory/debt.nav (D-001, D-002 appended)',
      '.loop/memory/index.json (debt_count: 2)',
    ],
    outcome: 'pass',
  },
  {
    id: 's8',
    skill: 'meta-review (24a)',
    title: '8. META-REVIEW — engine memory',
    blurb:
      'Read journal.nav, evidence/verification.md, state.json. Decide: append to mistakes.nav? Distill into patterns.md? Promote a recurring mistake to rules.md? Promotion requires 2+ matches, founder approval, or high recurrence + multi-stage.',
    journalEvent:
      '{"ts":"2026-06-20T19:29:00+05:30","event":"META_REVIEW_COMPLETED","new_mistakes":0,"new_patterns":0,"new_rules":0}',
    evidence: [
      '.loop/registry.json (status: CLOSED)',
      '.loop/goals/sample-goal/checkpoints/complete.json',
    ],
    outcome: 'pass',
  },
];

const COMPLETE_DIAGRAM = `flowchart TD
    Start([sample-goal]) --> S1["/goal<br/>intake"] --> S2["/plan<br/>decompose"] --> S3["/loop W1<br/>T1"] --> S4["/loop W2<br/>T2 + T3"] --> S5["/verify<br/>gate"] --> S6["KB UPDATE<br/>24b"] --> S7["DEBT HARVEST<br/>24a-pre"] --> S8["META-REVIEW<br/>24a"] --> Close([CLOSED])

    classDef step fill:#ccfbf1,stroke:#0d9488,color:#134e4a
    classDef done fill:#dcfce7,stroke:#16a34a,color:#14532d
    class S1,S2,S3,S4,S5,S6,S7,S8 step
    class Start,Close done`;

export function WalkthroughPage() {
  const [stepIdx, setStepIdx] = useState(0);
  const step = STEPS[stepIdx];

  return (
    <div className="space-y-8">
      <header className="text-center max-w-3xl mx-auto pt-6 pb-2">
        <h1 className="text-4xl md:text-5xl mb-3">How a goal flows</h1>
        <p className="text-ink-600 dark:text-ink-400">
          Step through a real goal — <code>sample-goal</code> — as it
          moves through the engine. Each step shows the journal event
          the engine emits and the files that get created.
        </p>
      </header>

      {/* Always-visible overview */}
      <Card>
        <Mermaid chart={COMPLETE_DIAGRAM} />
      </Card>

      {/* Step controls */}
      <div className="flex items-center justify-between gap-4 flex-wrap">
        <button
          onClick={() => setStepIdx((i) => Math.max(0, i - 1))}
          disabled={stepIdx === 0}
          className="px-4 py-2 rounded-lg border border-ink-200 dark:border-ink-800 bg-white dark:bg-ink-900 disabled:opacity-40 hover:bg-ink-100 dark:hover:bg-ink-800 transition-colors text-sm font-medium"
        >
          ← Previous
        </button>
        <div className="text-sm text-ink-600 dark:text-ink-400 font-mono">
          Step {stepIdx + 1} / {STEPS.length} ·{' '}
          <span className="text-accent-600 dark:text-accent-400">
            {step.skill}
          </span>
        </div>
        <button
          onClick={() => setStepIdx((i) => Math.min(STEPS.length - 1, i + 1))}
          disabled={stepIdx === STEPS.length - 1}
          className="px-4 py-2 rounded-lg border border-ink-200 dark:border-ink-800 bg-white dark:bg-ink-900 disabled:opacity-40 hover:bg-ink-100 dark:hover:bg-ink-800 transition-colors text-sm font-medium"
        >
          Next →
        </button>
      </div>

      {/* Step progress bar */}
      <div className="flex gap-1">
        {STEPS.map((s, i) => (
          <button
            key={s.id}
            onClick={() => setStepIdx(i)}
            className={[
              'h-2 flex-1 rounded-full transition-colors',
              i === stepIdx
                ? 'bg-accent-500'
                : i < stepIdx
                  ? 'bg-accent-300 dark:bg-accent-700'
                  : 'bg-ink-200 dark:bg-ink-800',
            ].join(' ')}
            aria-label={`Step ${i + 1}: ${s.title}`}
          />
        ))}
      </div>

      {/* Active step */}
      <Card tone="accent">
        <div className="flex items-baseline gap-3 mb-3 flex-wrap">
          <span className="font-mono text-xs px-2 py-0.5 rounded bg-accent-500 text-white">
            {step.skill}
          </span>
          <h2 className="m-0 text-2xl">{step.title}</h2>
        </div>
        <p className="text-ink-700 dark:text-ink-300 leading-relaxed mb-6">
          {step.blurb}
        </p>

        <div className="grid md:grid-cols-2 gap-4">
          <div>
            <h3 className="text-sm font-bold tracking-wider uppercase text-ink-500 dark:text-ink-400 mt-0 mb-2">
              Journal event
            </h3>
            <pre className="text-xs">{step.journalEvent}</pre>
          </div>
          <div>
            <h3 className="text-sm font-bold tracking-wider uppercase text-ink-500 dark:text-ink-400 mt-0 mb-2">
              Files touched
            </h3>
            <ul className="text-sm font-mono space-y-1.5 m-0 list-none p-0">
              {step.evidence.map((e, i) => (
                <li key={i} className="flex gap-2">
                  <span className="text-accent-500 shrink-0">▸</span>
                  <code className="break-all">{e}</code>
                </li>
              ))}
            </ul>
          </div>
        </div>
      </Card>

      {/* Side-by-side: what if a wave fails */}
      <Card tone="amber">
        <h3 className="mt-0">What if a wave fails?</h3>
        <p className="text-sm text-ink-700 dark:text-ink-300">
          The reviewer returns <code>CHANGES</code>, not{' '}
          <code>PASS</code>. The engine increments{' '}
          <code>task.attempts</code>. If{' '}
          <code>attempts &lt; retries_per_task</code>, the executor is
          re-dispatched with the reviewer’s diff. If retries are
          exhausted, the task is escalated — the goal is marked{' '}
          <code>BLOCKED:DEP</code> and the founder is notified.
        </p>
        <p className="text-sm text-ink-700 dark:text-ink-300 m-0">
          For <code>INCOMPLETE</code> verdicts (whole-contract), the
          engine creates remediation task(s) and loops back to the wave
          analyzer. KB UPDATE, DEBT HARVEST, and META-REVIEW still run
          at CLOSE — shortcuts taken under pressure are exactly the
          ones most likely to rot.
        </p>
      </Card>

      {/* Bottom: starting over */}
      <div className="text-center pt-4 pb-12">
        <button
          onClick={() => setStepIdx(0)}
          className="text-sm text-accent-600 dark:text-accent-400 hover:underline font-medium"
        >
          ↺ Restart from step 1
        </button>
      </div>
    </div>
  );
}
