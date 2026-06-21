import { useState } from 'react';
import { Markdown } from '../components/Markdown';
import { Card } from '../components/Card';
import { Mermaid } from '../components/Mermaid';

interface Diagram {
  id: string;
  title: string;
  blurb: string;
  source: string;
}

const DIAGRAMS: Diagram[] = [
  {
    id: 'goal',
    title: '/goal — intake to contract',
    blurb:
      'Surface every unclear assumption before writing a contract. The contract is the only trust boundary between the human and the engine.',
    source: `flowchart TD
      Start([Vague request]) --> Q1{What is this?}
      Q1 -->|feature| Q2{Success criteria?}
      Q1 -->|bug| Q2
      Q1 -->|refactor| Q2
      Q1 -->|research| End_R([DECLINED: research goals<br/>don't fit the loop])
      Q2 --> Q3{Verifiable?}
      Q3 -->|no| Clarify[Push back:<br/>define completion]
      Q3 -->|yes| Class{Classify}
      Class -->|trivial| Direct[Plan as 1 task,<br/>skip /plan]
      Class -->|standard| Plan[Hand to /plan]
      Class -->|prototype| Plan2[Hand to /plan with<br/>prototype-mode flag]
      Clarify --> Q2
      Plan --> Write[Write contract.json<br/>+ contract.md]
      Plan2 --> Write
      Write --> Approve{Founder approves?}
      Approve -->|no| Q2
      Approve -->|yes| Active([ACTIVE goal])`,
  },
  {
    id: 'plan',
    title: '/plan — contract to DAG (folder shape)',
    blurb:
      'Decompose the contract into a foldered plan: 00-overview.md holds the DAG, one phase file per task holds TDD steps, tracking.md is the live ledger the executor updates. The wave-analyzer groups tasks into parallel-eligible waves.',
    source: `flowchart TD
      Start([ACTIVE contract]) --> Load[Load contract<br/>+ completion_mode]
      Load --> Tasks[Enumerate tasks from<br/>contract.criteria]
      Tasks --> For1[For each task:<br/>define scope_paths,<br/>produces, consumes]
      For1 --> Dep[Set depends_on<br/>from produces/consumes<br/>edge]
      Dep --> Arch{Architecture<br/>approval required?}
      Arch -->|yes| Rev[Architecture review]
      Arch -->|no| Write
      Rev --> Write
      Write[Write plan/<br/>00-overview.md<br/>+ phase files<br/>+ tracking.md] --> Self{Self-review:<br/>all criteria covered,<br/>cycle-free,<br/>disjoint scope,<br/>no file > 300 LOC}
      Self -->|fail| Tasks
      Self -->|pass| Out([plan/ ready<br/>for /loop])`,
  },
  {
    id: 'loop',
    title: '/loop — execute waves, gate, close',
    blurb:
      'The engine. Load state, analyze waves, dispatch, review, verify. At CLOSE, three passes run in order: KB UPDATE → DEBT HARVEST → META-REVIEW.',
    source: `flowchart TD
      Start([ACTIVE goal]) --> Load[Load state + contract + plan/<br/>schema 2 folder or<br/>legacy plan.md]
      Load --> Wave[Wave analyzer:<br/>group tasks by<br/>produces/consumes,<br/>depends_on, scope_paths]
      Wave --> Build{Build wave}
      Build --> Worktree[git worktree per task]
      Worktree --> Dispatch[Dispatch executors in parallel:<br/>phase_file + tracking_file<br/>+ discipline reminder]
      Dispatch --> Track[Executor flips<br/>tracking.md per step]
      Track --> Review[Reviewer per task:<br/>PASS / CHANGES<br/>+ cross-check<br/>steps_completed]
      Review -->|CHANGES| Retry{Retries left?}
      Retry -->|yes| Dispatch
      Retry -->|no| Escalate[ESCALATED]
      Review -->|PASS| Mech[Mechanical verification:<br/>run contract commands]
      Mech --> Whole[Call /verify<br/>whole-contract gate]
      Whole --> Gate{Verdict}
      Gate -->|COMPLETE| KB[step 24b<br/>KB UPDATE]
      Gate -->|INCOMPLETE| Rem[Remediate, loop back]
      Gate -->|UNVERIFIED| Human[Route to founder<br/>or evidence task]
      Rem --> Wave
      Human --> Wave
      KB --> Debt[step 24a-pre<br/>DEBT HARVEST]
      Debt --> Meta[step 24a<br/>META-REVIEW]
      Meta --> Close([CLOSED])
      Escalate --> Close

      classDef step fill:#ccfbf1,stroke:#0d9488,color:#134e4a
      classDef gate fill:#fef3c7,stroke:#d97706,color:#7c2d12
      class KB,Debt,Meta,Track step
      class Gate,Retry gate`,
  },
  {
    id: 'verify',
    title: '/verify — whole-contract gate',
    blurb:
      'Impartial. Reads the contract, runs the verifier subagent, judges each criterion against its declared verification method. Three terminal verdicts.',
    source: `flowchart TD
      Start([Goal with evidence bundle]) --> Load[Load contract.criteria]
      Load --> Prep[Prep per-criterion notes:<br/>freshness, scope,<br/>contamination]
      Prep --> Run[For each criterion:<br/>run verification_method]
      Run --> Judge{Judge}
      Judge -->|PASS| Score[Score against<br/>confidence_threshold]
      Judge -->|FAIL| Incomplete
      Judge -->|unverifiable| Unverified
      Score --> Sum{Sum verdict}
      Sum -->|all mandatory PASS,<br/>score >= threshold| Comp([COMPLETE])
      Sum -->|any mandatory FAIL| Incomplete([INCOMPLETE])
      Sum -->|no evidence,<br/>score < threshold| Unverified([UNVERIFIED])
      Incomplete --> Emit[Write evidence/verification.md]
      Comp --> Emit
      Unverified --> Emit`,
  },
  {
    id: 'meta-review',
    title: 'meta-review (S16) — engine memory',
    blurb:
      'Reads journal.nav, evidence/verification.md, state.json. Appends to mistakes.nav, patterns.md, rules.md. Promotion criteria: 2+ matches, or founder approval, or high recurrence + multi-stage.',
    source: `flowchart TD
      Start([Goal closed, dispatched<br/>from /loop step 24a]) --> Gather[Gather: journal.nav,<br/>evidence/verification.md,<br/>state.json]
      Gather --> Read[Read mistakes.nav<br/>in full]
      Read --> Per[Per mistake this goal]
      Per --> Q{Already<br/>tagged?}
      Q -->|yes, 2+ matches| Promote[Promote to rules.md<br/>or patterns.md]
      Q -->|no| New[Append to mistakes.nav]
      Q -->|recurring but<br/>single instance| Pattern[Append to patterns.md]
      New --> Idx[Update index.json]
      Promote --> Idx
      Pattern --> Idx
      Idx --> Out([Return summary:<br/>new mistakes,<br/>new patterns,<br/>new rules])`,
  },
  {
    id: 'debt',
    title: '/debt — harvest ponytail: shortcuts',
    blurb:
      'Idempotent. Greps the repo for ponytail: comments, parses ceiling + upgrade path, appends new entries to debt.nav. No-trigger markers (missing ceiling OR upgrade) flagged as rot risk.',
    source: `flowchart TD
      Start([Goal closed, dispatched<br/>from /loop step 24a-pre]) --> Scan[grep -rn ponytail:<br/>in source, excluding<br/>.loop/memory and build dirs]
      Scan --> Parse[Parse each hit:<br/>ceiling + upgrade path]
      Parse --> Dedup{Already in<br/>debt.nav?}
      Dedup -->|yes| Skip[Skip — idempotent]
      Dedup -->|no| Class[Classify no_trigger:<br/>ceiling OR upgrade empty?]
      Class -->|yes| Flag[Flag as rot risk]
      Class -->|no| Append[Append to debt.nav<br/>with id, file, line,<br/>ceiling, upgrade, raw]
      Flag --> Append
      Skip --> More
      Append --> More{More hits?}
      More -->|yes| Parse
      More -->|no| Idx[Update index.json]
      Idx --> Report([Report:<br/>scanned, new,<br/>already-tracked,<br/>no_trigger count])`,
  },
  {
    id: 'kb-init',
    title: '/kb-init — idempotent scaffolding',
    blurb:
      'Creates kb/ + 5 canonical MDs + README. Creates CLAUDE.md if missing, or updates the KB reference section if CLAUDE.md already exists.',
    source: `flowchart TD
      Start([Founder invokes /kb-init]) --> Root[Detect repo root:<br/>walk up looking for<br/>.git / .claude]
      Root --> Mkdir[Create kb/ if missing]
      Mkdir --> Scaffolds[Copy 5 canonical MDs<br/>+ README from scaffolds/<br/>skip if founder content exists]
      Scaffolds --> Check{CLAUDE.md<br/>or AGENT.md exists?}
      Check -->|neither| Create[Create CLAUDE.md<br/>from scratch with KB ref]
      Check -->|CLAUDE.md| Update1[Find or create<br/>## Knowledge Base section,<br/>replace contents idempotently]
      Check -->|AGENT.md| Update2[Same, in AGENT.md]
      Create --> Summary([Print summary:<br/>created, skipped,<br/>updated])
      Update1 --> Summary
      Update2 --> Summary`,
  },
  {
    id: 'kb-re-structure',
    title: '/kb-re-structure — organizer of dumped notes',
    blurb:
      'Founder dumps free-form notes; this classifies each chunk into the right kb/ file, archives originals to kb/.archive/, marks imported content with date and source attribution.',
    source: `flowchart TD
      Start([Founder dumps notes]) --> Locate[Locate dump folder:<br/>arg or scan dump/, notes/,<br/>inbox/, kb-dump/]
      Locate --> Inv[Inventory:<br/>file, lines, format]
      Inv --> Class[Classify each chunk:<br/>product / arch / rules /<br/>glossary / decisions]
      Class --> Approve{Founder approves<br/>classification?}
      Approve -->|changes| Class
      Approve -->|yes| Archive[Move sources to<br/>kb/.archive/&lt;TS&gt;-&lt;name&gt;/<br/>+ write ARCHIVE_INDEX.md]
      Archive --> Merge[Append to each target<br/>kb/*.md under<br/>'## Imported DATE from FILE'<br/>with attribution]
      Merge --> Report([Final report:<br/>archived count,<br/>merge map,<br/>unclassified])`,
  },
];

export function FlowchartsPage() {
  const [activeId, setActiveId] = useState(DIAGRAMS[0].id);
  const active = DIAGRAMS.find((d) => d.id === activeId)!;

  return (
    <div className="space-y-8">
      <header className="text-center max-w-3xl mx-auto pt-6 pb-2">
        <h1 className="text-4xl md:text-5xl mb-3">Flowcharts</h1>
        <p className="text-ink-600 dark:text-ink-400">
          One process diagram per skill. Click a node description to
          jump to the full prompt on the Prompts page.
        </p>
      </header>

      <nav className="flex flex-wrap gap-2 justify-center">
        {DIAGRAMS.map((d) => (
          <button
            key={d.id}
            onClick={() => setActiveId(d.id)}
            className={[
              'px-4 py-2 rounded-full text-sm font-medium transition-colors',
              activeId === d.id
                ? 'bg-accent-500 text-white shadow-md'
                : 'bg-white dark:bg-ink-900 border border-ink-200 dark:border-ink-800 text-ink-700 dark:text-ink-300 hover:bg-ink-100 dark:hover:bg-ink-800',
            ].join(' ')}
          >
            {d.title.split(' — ')[0]}
          </button>
        ))}
      </nav>

      <section>
        <Card>
          <h2 className="mt-0">{active.title}</h2>
          <p className="text-ink-600 dark:text-ink-400 mb-4">
            {active.blurb}
          </p>
          <Mermaid chart={active.source} />
        </Card>
      </section>

      <section>
        <h2>Source</h2>
        <p className="text-ink-600 dark:text-ink-400 mb-3">
          Each diagram is hand-written Mermaid. If a skill changes,
          update the diagram source here.
        </p>
        <pre className="text-xs">{active.source}</pre>
      </section>
    </div>
  );
}
