import { useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { docs, docsByKind, type DocKind } from '../lib/manifest';
import { Markdown } from '../components/Markdown';

const KIND_LABELS: Record<DocKind, string> = {
  skill: 'Skills',
  kb: 'Knowledge Base',
  memory: 'Engine memory',
  entrypoint: 'Entry point',
  'plan-template': 'Plan folder templates',
  doc: 'Reference docs',
};

const KIND_ORDER: DocKind[] = [
  'skill',
  'plan-template',
  'doc',
  'kb',
  'memory',
  'entrypoint',
];

export function PromptsPage() {
  const { id } = useParams<{ id?: string }>();
  const navigate = useNavigate();
  const [query, setQuery] = useState('');

  const selected = id ? docs.find((d) => d.id === id) : docs[0];

  // Filter docs by query
  const filtered = query.trim()
    ? docs.filter((d) => {
        const q = query.toLowerCase();
        return (
          d.title.toLowerCase().includes(q) ||
          (d.description || '').toLowerCase().includes(q) ||
          d.path.toLowerCase().includes(q) ||
          d.content.toLowerCase().includes(q)
        );
      })
    : docs;

  const grouped = KIND_ORDER.map((kind) => ({
    kind,
    items: filtered.filter((d) => d.kind === kind),
  })).filter((g) => g.items.length > 0);

  return (
    <div className="grid grid-cols-1 lg:grid-cols-[18rem_1fr] gap-8">
      {/* Sidebar */}
      <aside className="lg:sticky lg:top-20 lg:self-start lg:max-h-[calc(100vh-6rem)] lg:overflow-y-auto pr-2">
        <div className="mb-4">
          <input
            type="search"
            placeholder="Filter prompts…"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            className="w-full px-3 py-2 rounded-lg border border-ink-200 dark:border-ink-800 bg-white dark:bg-ink-900 text-sm placeholder:text-ink-400 focus:outline-none focus:ring-2 focus:ring-accent-500"
          />
        </div>

        <nav className="space-y-6">
          {grouped.map(({ kind, items }) => (
            <div key={kind}>
              <h3 className="text-[11px] font-bold tracking-widest uppercase text-ink-500 dark:text-ink-400 mb-2 px-2">
                {KIND_LABELS[kind]}
              </h3>
              <ul className="space-y-0.5">
                {items.map((doc) => {
                  const active = selected?.id === doc.id;
                  return (
                    <li key={doc.id}>
                      <button
                        onClick={() => navigate(`/prompts/${doc.id}`)}
                        className={[
                          'w-full text-left px-2 py-1.5 rounded-md text-sm transition-colors',
                          active
                            ? 'bg-accent-500 text-white font-medium'
                            : 'hover:bg-ink-200 dark:hover:bg-ink-800 text-ink-700 dark:text-ink-300',
                        ].join(' ')}
                      >
                        <div className="font-mono text-[13px] truncate">
                          {doc.title}
                        </div>
                        {doc.description && (
                          <div
                            className={[
                              'text-[11px] truncate mt-0.5',
                              active ? 'text-accent-50' : 'text-ink-500 dark:text-ink-400',
                            ].join(' ')}
                          >
                            {doc.description}
                          </div>
                        )}
                      </button>
                    </li>
                  );
                })}
              </ul>
            </div>
          ))}
        </nav>
      </aside>

      {/* Main panel */}
      <main className="min-w-0">
        {selected ? (
          <article className="rounded-xl border border-ink-200 dark:border-ink-800 bg-white dark:bg-ink-900 p-6 md:p-10 shadow-sm">
            <header className="mb-6 pb-4 border-b border-ink-200 dark:border-ink-800">
              <div className="flex items-baseline gap-3 flex-wrap">
                <h2 className="font-mono text-2xl md:text-3xl font-bold tracking-tight m-0">
                  {selected.title}
                </h2>
                <span className="text-[11px] font-medium tracking-wider uppercase px-2 py-0.5 rounded bg-ink-200 dark:bg-ink-800 text-ink-600 dark:text-ink-400">
                  {selected.kind}
                </span>
              </div>
              {selected.description && (
                <p className="mt-2 text-ink-600 dark:text-ink-400 text-sm">
                  {selected.description}
                </p>
              )}
              <div className="mt-3 flex items-center gap-2 text-xs text-ink-500 dark:text-ink-400 font-mono">
                <span>📄</span>
                <code>{selected.path}</code>
              </div>
            </header>

            <Markdown content={selected.content} />
          </article>
        ) : (
          <div className="rounded-xl border border-dashed border-ink-300 dark:border-ink-700 p-12 text-center text-ink-500">
            Select a prompt from the sidebar.
          </div>
        )}
      </main>
    </div>
  );
}
