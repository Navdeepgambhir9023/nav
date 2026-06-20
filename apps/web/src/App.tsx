import { Routes, Route, NavLink, Navigate } from 'react-router-dom';
import { useTheme } from './lib/useTheme';
import { OverviewPage } from './pages/OverviewPage';
import { FlowchartsPage } from './pages/FlowchartsPage';
import { WalkthroughPage } from './pages/WalkthroughPage';
import { PromptsPage } from './pages/PromptsPage';

function Nav() {
  const { dark, toggle } = useTheme();

  return (
    <header className="sticky top-0 z-50 backdrop-blur bg-ink-50/80 dark:bg-ink-950/80 border-b border-ink-200 dark:border-ink-800">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between gap-4">
        <NavLink
          to="/"
          className="flex items-center gap-2 font-bold text-lg no-underline"
        >
          <span className="w-7 h-7 rounded-md bg-accent-500 text-white flex items-center justify-center font-mono text-sm">
            ↻
          </span>
          <span className="text-ink-900 dark:text-ink-50">Loop Engine</span>
        </NavLink>

        <nav className="hidden md:flex items-center gap-1">
          {[
            { to: '/', label: 'Overview', end: true },
            { to: '/flowcharts', label: 'Flowcharts' },
            { to: '/walkthrough', label: 'Walkthrough' },
            { to: '/prompts', label: 'Prompts' },
          ].map((link) => (
            <NavLink
              key={link.to}
              to={link.to}
              end={link.end}
              className={({ isActive }) =>
                [
                  'px-3 py-1.5 rounded-md text-sm font-medium no-underline transition-colors',
                  isActive
                    ? 'bg-accent-500 text-white'
                    : 'text-ink-700 dark:text-ink-300 hover:bg-ink-200 dark:hover:bg-ink-800',
                ].join(' ')
              }
            >
              {link.label}
            </NavLink>
          ))}
        </nav>

        <div className="flex items-center gap-2">
          <a
            href="https://github.com/DietrichGebert/ponytail"
            target="_blank"
            rel="noreferrer"
            className="text-xs text-ink-500 dark:text-ink-400 hover:text-accent-600 dark:hover:text-accent-400 no-underline hidden sm:inline"
          >
            inspired by Ponytail
          </a>
          <button
            onClick={toggle}
            aria-label="Toggle theme"
            className="w-9 h-9 rounded-md border border-ink-200 dark:border-ink-800 bg-white dark:bg-ink-900 hover:bg-ink-100 dark:hover:bg-ink-800 transition-colors flex items-center justify-center text-sm"
          >
            {dark ? '☀' : '☾'}
          </button>
        </div>
      </div>

      {/* Mobile nav */}
      <nav className="md:hidden border-t border-ink-200 dark:border-ink-800 px-4 py-2 flex gap-1 overflow-x-auto">
        {[
          { to: '/', label: 'Overview', end: true },
          { to: '/flowcharts', label: 'Flowcharts' },
          { to: '/walkthrough', label: 'Walkthrough' },
          { to: '/prompts', label: 'Prompts' },
        ].map((link) => (
          <NavLink
            key={link.to}
            to={link.to}
            end={link.end}
            className={({ isActive }) =>
              [
                'px-3 py-1.5 rounded-md text-sm font-medium no-underline whitespace-nowrap transition-colors',
                isActive
                  ? 'bg-accent-500 text-white'
                  : 'text-ink-700 dark:text-ink-300 hover:bg-ink-200 dark:hover:bg-ink-800',
              ].join(' ')
            }
          >
            {link.label}
          </NavLink>
        ))}
      </nav>
    </header>
  );
}

function Footer() {
  return (
    <footer className="border-t border-ink-200 dark:border-ink-800 mt-16 py-8 text-center text-sm text-ink-500 dark:text-ink-400">
      <div className="max-w-7xl mx-auto px-4">
        <p>
          Loop Engine · A self-improving execution framework ·{' '}
          <a
            href="https://github.com/DietrichGebert/ponytail"
            target="_blank"
            rel="noreferrer"
          >
            Ladder adapted from Ponytail
          </a>{' '}
          (MIT)
        </p>
      </div>
    </footer>
  );
}

export default function App() {
  return (
    <div className="min-h-screen flex flex-col">
      <Nav />
      <main className="flex-1 max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8 md:py-12 w-full">
        <Routes>
          <Route path="/" element={<OverviewPage />} />
          <Route path="/flowcharts" element={<FlowchartsPage />} />
          <Route path="/walkthrough" element={<WalkthroughPage />} />
          <Route path="/prompts" element={<PromptsPage />} />
          <Route path="/prompts/:id" element={<PromptsPage />} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </main>
      <Footer />
    </div>
  );
}
