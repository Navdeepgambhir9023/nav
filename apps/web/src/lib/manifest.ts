// Manifest — every document the app can render.
//
// Vite's `?raw` imports read a file as a string at build time.
// Relative paths resolve from this file's location
// (apps/web/src/lib/manifest.ts). Four `..` levels reach the repo root:
//   apps/web/src/lib/ → apps/web/src/ → apps/web/ → apps/ → <repo-root>

import goalRaw from '../../../../skills/goal/SKILL.md?raw';
import planRaw from '../../../../skills/plan/SKILL.md?raw';
import loopRaw from '../../../../skills/loop/SKILL.md?raw';
import verifyRaw from '../../../../skills/verify/SKILL.md?raw';
import metaReviewRaw from '../../../../skills/meta-review/SKILL.md?raw';
import debtRaw from '../../../../skills/debt/SKILL.md?raw';
import kbInitRaw from '../../../../skills/kb-init/SKILL.md?raw';
import kbReStructureRaw from '../../../../skills/kb-re-structure/SKILL.md?raw';
import planOverviewRaw from '../../../../skills/plan/templates/00-overview.md?raw';
import planPhaseRaw from '../../../../skills/plan/templates/phase-file.md?raw';
import planTrackingRaw from '../../../../skills/plan/templates/tracking.md?raw';
import planFormatRaw from '../../../../docs/plans/format.md?raw';

import productRaw from '../../../../kb/product.md?raw';
import architectureRaw from '../../../../kb/architecture.md?raw';
import principlesRaw from '../../../../kb/principles.md?raw';
import rulesKbRaw from '../../../../kb/rules.md?raw';
import glossaryRaw from '../../../../kb/glossary.md?raw';
import decisionsRaw from '../../../../kb/decisions.md?raw';
import kbReadmeRaw from '../../../../kb/README.md?raw';
import claudeMdRaw from '../../../../CLAUDE.md?raw';

import rulesEngineRaw from '../../../../.loop/memory/rules.md?raw';
import patternsRaw from '../../../../.loop/memory/patterns.md?raw';
import mistakesRaw from '../../../../.loop/memory/mistakes.nav?raw';
import debtLedgerRaw from '../../../../.loop/memory/debt.nav?raw';

export type DocKind = 'skill' | 'kb' | 'memory' | 'entrypoint' | 'plan-template' | 'doc';

export interface Doc {
  /** Slug used in URLs and as a key */
  id: string;
  /** Display title (parsed from H1 or frontmatter name) */
  title: string;
  /** One-line description */
  description?: string;
  /** Kind of document */
  kind: DocKind;
  /** Path relative to repo root, displayed as a clickable link */
  path: string;
  /** Raw markdown content */
  content: string;
}

function makeDoc(
  id: string,
  title: string,
  kind: DocKind,
  path: string,
  content: string,
  description?: string,
): Doc {
  return { id, title, kind, path, content, description };
}

export const docs: Doc[] = [
  // Skills
  makeDoc(
    'skill-goal',
    '/goal',
    'skill',
    'skills/goal/SKILL.md',
    goalRaw,
    'Intake: clarifying intent, classifying the work, writing a verifiable contract.',
  ),
  makeDoc(
    'skill-plan',
    '/plan',
    'skill',
    'skills/plan/SKILL.md',
    planRaw,
    'Decompose an ACTIVE contract into a DAG of tasks with produces/consumes.',
  ),
  makeDoc(
    'skill-loop',
    '/loop',
    'skill',
    'skills/loop/SKILL.md',
    loopRaw,
    'The engine. Waves of parallel tasks, gate, KB UPDATE, DEBT HARVEST, META-REVIEW.',
  ),
  makeDoc(
    'skill-verify',
    '/verify',
    'skill',
    'skills/verify/SKILL.md',
    verifyRaw,
    'Whole-contract gate. COMPLETE / INCOMPLETE / UNVERIFIED.',
  ),
  makeDoc(
    'skill-meta-review',
    'meta-review',
    'skill',
    'skills/meta-review/SKILL.md',
    metaReviewRaw,
    'Memory (S16). Reads journal.nav and mistakes.nav, decides appends, patterns, promotions.',
  ),
  makeDoc(
    'skill-debt',
    '/debt',
    'skill',
    'skills/debt/SKILL.md',
    debtRaw,
    'Harvests ponytail: comments into debt.nav. Idempotent. Flags no_trigger rot risk.',
  ),
  makeDoc(
    'skill-kb-init',
    '/kb-init',
    'skill',
    'skills/kb-init/SKILL.md',
    kbInitRaw,
    'Idempotent scaffolding. Creates kb/, CLAUDE.md if missing, updates KB reference section.',
  ),
  makeDoc(
    'skill-kb-re-structure',
    '/kb-re-structure',
    'skill',
    'skills/kb-re-structure/SKILL.md',
    kbReStructureRaw,
    'Reorganizes founder-dumped notes into canonical kb/ files. Preserves sources in .archive/.',
  ),

  // Plan folder templates
  makeDoc(
    'plan-overview',
    'Plan folder: 00-overview.md',
    'plan-template',
    'skills/plan/templates/00-overview.md',
    planOverviewRaw,
    'YAML frontmatter (schema 2) + body template. Single source of truth for the task DAG.',
  ),
  makeDoc(
    'plan-phase',
    'Plan folder: phase file',
    'plan-template',
    'skills/plan/templates/phase-file.md',
    planPhaseRaw,
    'Per-task bite-sized TDD steps. 7-step TDD shape + 4-step non-TDD shape for KB/config/doc tasks.',
  ),
  makeDoc(
    'plan-tracking',
    'Plan folder: tracking.md',
    'plan-template',
    'skills/plan/templates/tracking.md',
    planTrackingRaw,
    'Live progress ledger. Executor flips - [ ] → - [x] after each step.',
  ),
  makeDoc(
    'plan-format',
    'Plan folder format (reference)',
    'doc',
    'docs/plans/format.md',
    planFormatRaw,
    'Founder-facing reference for the .loop/goals/<id>/plan/ folder shape.',
  ),

  // Knowledge Base
  makeDoc(
    'kb-product',
    'Product',
    'kb',
    'kb/product.md',
    productRaw,
    'What this product is, who it’s for, what it does, what it doesn’t.',
  ),
  makeDoc(
    'kb-architecture',
    'Architecture',
    'kb',
    'kb/architecture.md',
    architectureRaw,
    'Components, data flow, storage, dependencies, design choices.',
  ),
  makeDoc(
    'kb-principles',
    'Principles (the Ladder)',
    'kb',
    'kb/principles.md',
    principlesRaw,
    'Six stoppable rungs from YAGNI to minimum code. How shortcuts are tracked.',
  ),
  makeDoc(
    'kb-rules',
    'Project rules',
    'kb',
    'kb/rules.md',
    rulesKbRaw,
    'Project-level mandatory rules (distinct from engine rules in .loop/memory/rules.md).',
  ),
  makeDoc(
    'kb-glossary',
    'Glossary',
    'kb',
    'kb/glossary.md',
    glossaryRaw,
    'Canonical terminology.',
  ),
  makeDoc(
    'kb-decisions',
    'Decisions (ADRs)',
    'kb',
    'kb/decisions.md',
    decisionsRaw,
    'Architecture decision records. Append-only.',
  ),
  makeDoc(
    'kb-readme',
    'KB README',
    'kb',
    'kb/README.md',
    kbReadmeRaw,
    'Index of the KB folder.',
  ),

  // Engine memory
  makeDoc(
    'memory-rules',
    'Engine rules',
    'memory',
    '.loop/memory/rules.md',
    rulesEngineRaw,
    'Engine-level mandatory rules distilled from mistakes.nav (R-001, R-002, …).',
  ),
  makeDoc(
    'memory-patterns',
    'Patterns',
    'memory',
    '.loop/memory/patterns.md',
    patternsRaw,
    'Narrative patterns observed across goals (P-001, …).',
  ),
  makeDoc(
    'memory-mistakes',
    'Mistakes ledger (mistakes.nav)',
    'memory',
    '.loop/memory/mistakes.nav',
    mistakesRaw,
    'Append-only JSON-per-line mistake ledger. Each entry has id, kind, goal_id, tags.',
  ),
  makeDoc(
    'memory-debt',
    'Debt ledger (debt.nav)',
    'memory',
    '.loop/memory/debt.nav',
    debtLedgerRaw,
    'Append-only ledger of deliberate ponytail: shortcuts harvested by /debt.',
  ),

  // Project entry-point
  makeDoc(
    'claude-md',
    'CLAUDE.md',
    'entrypoint',
    'CLAUDE.md',
    claudeMdRaw,
    'Project entry-point. References the KB and engine memory layers.',
  ),
];

export const docsByKind: Record<DocKind, Doc[]> = {
  skill: docs.filter((d) => d.kind === 'skill'),
  kb: docs.filter((d) => d.kind === 'kb'),
  memory: docs.filter((d) => d.kind === 'memory'),
  entrypoint: docs.filter((d) => d.kind === 'entrypoint'),
  'plan-template': docs.filter((d) => d.kind === 'plan-template'),
  doc: docs.filter((d) => d.kind === 'doc'),
};

export function findDoc(id: string): Doc | undefined {
  return docs.find((d) => d.id === id);
}
