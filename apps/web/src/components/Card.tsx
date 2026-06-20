import type { ReactNode } from 'react';

type Tone = 'default' | 'accent' | 'amber' | 'violet';

const TONE_CLASSES: Record<Tone, string> = {
  default: 'bg-white dark:bg-ink-900 border-ink-200 dark:border-ink-800',
  accent:
    'bg-accent-50 dark:bg-accent-700/10 border-accent-200 dark:border-accent-700/30',
  amber: 'bg-amber-50 dark:bg-amber-700/10 border-amber-200 dark:border-amber-700/30',
  violet:
    'bg-violet-50 dark:bg-violet-700/10 border-violet-200 dark:border-violet-700/30',
};

export function Card({
  children,
  tone = 'default',
  className = '',
}: {
  children: ReactNode;
  tone?: Tone;
  className?: string;
}) {
  return (
    <div
      className={[
        'rounded-xl border p-6 shadow-sm',
        TONE_CLASSES[tone],
        className,
      ].join(' ')}
    >
      {children}
    </div>
  );
}
