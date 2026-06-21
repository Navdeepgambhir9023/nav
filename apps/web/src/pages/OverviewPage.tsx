import { Markdown } from '../components/Markdown';
import { Card } from '../components/Card';
import { Mermaid } from '../components/Mermaid';

const MEMORY_LAYER_MERMAID = `flowchart LR
    subgraph mistakes[".loop/memory/mistakes.nav (append-only)"]
      M1["M-001<br/>wrong_path"]
      M2["M-002<br/>pre_staged_evidence"]
      M3["M-003<br/>transitive_coupling_undocumented"]
    end

    subgraph patterns[".loop/memory/patterns.md (narrative)"]
      P1["P-001<br/>wave-analyzer<br/>does not check<br/>transitive requires"]
    end

    subgraph rules[".loop/memory/rules.md (imperative)"]
      R1["R-001<br/>Verify parent dir<br/>before writing"]
      R2["R-002<br/>Evidence capture<br/>order is /verify's job"]
    end

    subgraph debt[".loop/memory/debt.nav (parallel track)"]
      D1["D-001<br/>ponytail: this exists<br/>(no_trigger = rot risk)"]
      D2["D-002<br/>ponytail: O(n^2) scan,<br/>switch when n > 10k"]
    end

    M1 -. promoted .-> R1
    M2 -. promoted .-> R2
    M3 -. "2+ matches /<br/>founder approval" .-> P1

    mistakes -->|"meta-review<br/>(S16)"| patterns
    patterns -->|"promote<br/>(append-only)"| rules
    mistakes -->|"promote<br/>(append-only)"| rules

    mistakes -. "orthogonal" .- debt

    classDef mistake fill:#fef3c7,stroke:#d97706,color:#7c2d12
    classDef pattern fill:#dbeafe,stroke:#1d4ed8,color:#1e3a8a
    classDef rule fill:#dcfce7,stroke:#16a34a,color:#14532d
    classDef debt fill:#fae8ff,stroke:#a21caf,color:#581c87

    class M1,M2,M3 mistake
    class P1 pattern
    class R1,R2 rule
    class D1,D2 debt`;

const GOAL_FLOW_MERMAID = `flowchart TD
    Start([Vague request]) --> Goal["/goal<br/>intake + clarify<br/>+ contract"]
    Goal --> Plan["/plan<br/>decompose<br/>folder plan<br/>+ TDD steps"]
    Plan --> Loop["/loop<br/>execute waves<br/>verify + gate"]
    Loop -->|COMPLETE| KB["step 24b<br/>KB UPDATE"]
    Loop -->|INCOMPLETE| Loop
    Loop -->|UNVERIFIED| Loop
    KB --> Debt["step 24a-pre<br/>DEBT HARVEST"]
    Debt --> Meta["step 24a<br/>META-REVIEW"]
    Meta --> Close([CLOSED])

    Goal -. reads .-> KB_Memory["kb/<br/>principles, rules, glossary"]
    Plan -. reads .-> KB_Memory
    Loop -. reads .-> KB_Memory
    Loop -. writes .-> EngineMem[".loop/memory/<br/>mistakes.nav, debt.nav"]
    Meta -. writes .-> EngineMem
    KB -. writes .-> KB_Memory

    classDef skill fill:#ccfbf1,stroke:#0d9488,color:#134e4a
    classDef step fill:#f0fdfa,stroke:#14b8a6,color:#134e4a
    classDef mem fill:#fef3c7,stroke:#d97706,color:#7c2d12
    classDef kb fill:#dbeafe,stroke:#1d4ed8,color:#1e3a8a

    class Goal,Plan,Loop,Meta skill
    class KB,Debt step
    class EngineMem mem
    class KB_Memory kb`;

export function OverviewPage() {
  return (
    <div className="space-y-16">
      {/* Hero */}
      <section className="text-center pt-8 pb-4">
        <div className="inline-block mb-4 px-3 py-1 rounded-full bg-accent-100 dark:bg-accent-700/30 text-accent-700 dark:text-accent-400 text-xs font-semibold tracking-wider uppercase">
          Self-improving execution framework
        </div>
        <h1 className="text-5xl md:text-6xl font-extrabold tracking-tight mb-4">
          Loop Engine
        </h1>
        <p className="text-lg md:text-xl text-ink-600 dark:text-ink-400 max-w-2xl mx-auto leading-relaxed">
          A goal comes in as a vague request. A goal comes out as proof of
          work, with a memory layer that knows not to repeat the mistakes
          of the last run.
        </p>
      </section>

      {/* The five-question summary */}
      <section className="grid md:grid-cols-3 gap-4">
        <Card>
          <div className="text-3xl mb-2">🎯</div>
          <h3 className="m-0 mb-1">What it is</h3>
          <p className="text-sm text-ink-600 dark:text-ink-400 m-0">
            A skill-based framework that takes a vague goal, writes a
            verifiable contract, decomposes it into a DAG, executes the
            DAG in waves, verifies the result, and updates a memory layer
            so future runs don’t repeat the same mistakes.
          </p>
        </Card>
        <Card>
          <div className="text-3xl mb-2">👤</div>
          <h3 className="m-0 mb-1">Who it’s for</h3>
          <p className="text-sm text-ink-600 dark:text-ink-400 m-0">
            Founders of small startups who can’t afford a staff engineer
            but want a structured way to ship software with AI
            assistance. Single trust boundary: the founder writes the
            contract, the engine proves it.
          </p>
        </Card>
        <Card>
          <div className="text-3xl mb-2">⚙️</div>
          <h3 className="m-0 mb-1">How it works</h3>
          <p className="text-sm text-ink-600 dark:text-ink-400 m-0">
            Four user-facing skills (<code>/goal</code>,{' '}
            <code>/plan</code>, <code>/loop</code>, <code>/verify</code>)
            plus three support skills (<code>meta-review</code>,{' '}
            <code>/debt</code>, <code>/kb-init</code>). State machine
            in <code>.loop/</code>, product truth in <code>kb/</code>,
            engine scar tissue in <code>.loop/memory/</code>.
          </p>
        </Card>
      </section>

      {/* High-level flow */}
      <section>
        <h2>How a goal flows</h2>
        <p className="text-ink-600 dark:text-ink-400 max-w-3xl mb-6">
          From a vague request to a closed goal. The engine emits journal
          events, gathers evidence, and at goal close runs three passes
          in order:{' '}
          <strong className="text-ink-900 dark:text-ink-100">
            KB UPDATE (24b)
          </strong>
          ,{' '}
          <strong className="text-ink-900 dark:text-ink-100">
            DEBT HARVEST (24a-pre)
          </strong>
          ,{' '}
          <strong className="text-ink-900 dark:text-ink-100">
            META-REVIEW (24a)
          </strong>
          .
        </p>
        <Card>
          <Mermaid chart={GOAL_FLOW_MERMAID} />
        </Card>
      </section>

      {/* Ladder */}
      <section>
        <h2>The Ladder</h2>
        <p className="text-ink-600 dark:text-ink-400 max-w-3xl mb-6">
          Every executor stops at the first rung that holds. The ladder
          is the reflex for “what we build.” Lazy, not negligent —
          validation, error handling, security, and accessibility are
          off-limits for cuts.
        </p>
        <ol className="grid gap-3 md:grid-cols-2 list-none p-0 m-0">
          {[
            {
              n: 1,
              title: 'Does this need to exist at all?',
              desc: 'Speculative need = skip it, say so in one line. (YAGNI)',
            },
            {
              n: 2,
              title: 'Does the standard library do it?',
              desc: 'Use it. Reimplementing stdlib is debt with interest.',
            },
            {
              n: 3,
              title: 'Does a native platform feature cover it?',
              desc: '<input type="date"> over a picker lib. CSS over JS. A DB constraint over app code.',
            },
            {
              n: 4,
              title: 'Does an already-installed dependency solve it?',
              desc: 'Use it. Never add a new dependency for what a few lines can do.',
            },
            {
              n: 5,
              title: 'Can it be one line?',
              desc: 'One line.',
            },
            {
              n: 6,
              title: 'Only then: the minimum code that works.',
              desc: 'Validate at trust boundaries. Error-handle around data loss. Secure the inputs. Then ship.',
            },
          ].map((rung) => (
            <li
              key={rung.n}
              className="rounded-xl border border-ink-200 dark:border-ink-800 bg-white dark:bg-ink-900 p-4 flex gap-4"
            >
              <div className="shrink-0 w-10 h-10 rounded-full bg-accent-500 text-white font-bold flex items-center justify-center">
                {rung.n}
              </div>
              <div>
                <div className="font-semibold mb-1">{rung.title}</div>
                <div className="text-sm text-ink-600 dark:text-ink-400">
                  {rung.desc}
                </div>
              </div>
            </li>
          ))}
        </ol>
        <p className="mt-4 text-sm text-ink-500 dark:text-ink-400 italic">
          Adapted from{' '}
          <a
            href="https://github.com/DietrichGebert/ponytail"
            target="_blank"
            rel="noreferrer"
          >
            Ponytail
          </a>{' '}
          (Dietrich Gebert, MIT). When you cut a rung below 6, mark the
          code with a <code>ponytail:</code> comment so <code>/debt</code>{' '}
          can harvest it.
        </p>
      </section>

      {/* Memory layer */}
      <section>
        <h2>The memory layer</h2>
        <p className="text-ink-600 dark:text-ink-400 max-w-3xl mb-6">
          Three append-only files in <code>.loop/memory/</code>. Mistakes
          get distilled into patterns, patterns and recurring mistakes
          get promoted to mandatory rules. <code>debt.nav</code> runs in
          parallel — tracking what we knowingly cut, not what broke.
        </p>
        <Card>
          <Mermaid chart={MEMORY_LAYER_MERMAID} />
        </Card>
        <p className="mt-4 text-sm text-ink-500 dark:text-ink-400">
          Read the full memory layer docs in the Prompts tab →
          <code>Engine memory</code>.
        </p>
      </section>

      {/* Layered architecture */}
      <section>
        <h2>Three layers, three audiences</h2>
        <div className="grid md:grid-cols-3 gap-4">
          <Card tone="accent">
            <h3 className="m-0 mb-1">kb/</h3>
            <p className="text-sm text-ink-700 dark:text-ink-300 m-0">
              <strong>Product truth.</strong> Founder-curated. Six
              files: product, architecture, principles (the Ladder),
              rules, glossary, decisions. Agents read these to know what
              the project is.
            </p>
          </Card>
          <Card tone="amber">
            <h3 className="m-0 mb-1">.loop/memory/</h3>
            <p className="text-sm text-ink-700 dark:text-ink-300 m-0">
              <strong>Engine scar tissue.</strong> Append-only.{' '}
              <code>mistakes.nav</code> (what broke),{' '}
              <code>patterns.md</code> (narrative),{' '}
              <code>rules.md</code> (mandatory), <code>debt.nav</code>{' '}
              (what we cut).
            </p>
          </Card>
          <Card tone="violet">
            <h3 className="m-0 mb-1">.loop/goals/&lt;id&gt;/</h3>
            <p className="text-sm text-ink-700 dark:text-ink-300 m-0">
              <strong>Per-goal state.</strong> One folder per active or
              closed goal. Contains <code>contract.json</code>,{' '}
              <code>plan/</code> (folder with <code>00-overview.md</code>,
              {' '}<code>NN-&lt;phase&gt;.md</code>, <code>tracking.md</code>),
              {' '}<code>state.json</code>, <code>journal.nav</code>,{' '}
              <code>evidence/</code>. Goals are isolated — a failure in one
              doesn’t leak into another.
            </p>
          </Card>
        </div>
      </section>

      {/* Footnote */}
      <section className="text-center text-sm text-ink-500 dark:text-ink-400 pt-8 pb-16">
        See the <strong>Prompts</strong> tab for the full source of every
        skill, the <strong>Flowcharts</strong> tab for each skill’s
        process diagram, and the <strong>Walkthrough</strong> tab for an
        interactive tour of a goal flowing through the engine.
      </section>
    </div>
  );
}
