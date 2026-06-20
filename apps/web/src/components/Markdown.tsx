import { useEffect, useRef } from 'react';
import ReactMarkdown from 'react-markdown';
import remarkGfm from 'remark-gfm';
import mermaid from 'mermaid';
import { useTheme } from '../lib/useTheme';

/**
 * Renders markdown content with full GFM support + Mermaid diagrams.
 * Code blocks tagged `mermaid` are passed through Mermaid's renderer.
 */
export function Markdown({ content }: { content: string }) {
  const containerRef = useRef<HTMLDivElement>(null);
  const { dark } = useTheme();

  useEffect(() => {
    if (!containerRef.current) return;
    // Initialize Mermaid once per theme change
    mermaid.initialize({
      startOnLoad: false,
      theme: dark ? 'dark' : 'default',
      securityLevel: 'loose',
      fontFamily: 'Inter, system-ui, sans-serif',
      themeVariables: dark
        ? {
            primaryColor: '#1e293b',
            primaryTextColor: '#f1f5f9',
            primaryBorderColor: '#334155',
            lineColor: '#64748b',
            secondaryColor: '#0f172a',
            tertiaryColor: '#0f172a',
          }
        : {
            primaryColor: '#f1f5f9',
            primaryTextColor: '#0f172a',
            primaryBorderColor: '#cbd5e1',
            lineColor: '#475569',
          },
    });

    const blocks = containerRef.current.querySelectorAll('code.language-mermaid');
    let cancelled = false;
    blocks.forEach((el, i) => {
      const source = el.textContent || '';
      const wrapper = document.createElement('div');
      wrapper.className = 'mermaid';
      wrapper.id = `mermaid-${Date.now()}-${i}`;
      el.replaceWith(wrapper);
      if (!cancelled) {
        mermaid
          .render(wrapper.id, source)
          .then(({ svg }) => {
            wrapper.innerHTML = svg;
          })
          .catch((err) => {
            wrapper.innerHTML = `<pre style="color:#ef4444">Mermaid error: ${err.message}\n\n${source}</pre>`;
          });
      }
    });

    return () => {
      cancelled = true;
    };
  }, [content, dark]);

  return (
    <div ref={containerRef} className="markdown-body">
      <ReactMarkdown
        remarkPlugins={[remarkGfm]}
        components={{
          // Strip the leading H1 if it's just the title — the page header already shows it.
          // (Keep it if there's no surrounding card header.)
          h1: ({ node, ...props }) => (
            <h1 className="text-3xl md:text-4xl font-bold tracking-tight mt-0 mb-6" {...props} />
          ),
          a: ({ node, ...props }) => (
            <a className="text-accent-600 dark:text-accent-400 hover:underline" {...props} />
          ),
          // Tables get the styling from index.css
          // Code blocks with language-mermaid are intercepted in the effect above
          pre: ({ children }) => <pre>{children}</pre>,
          code: ({ className, children, ...props }) => {
            if (className === 'language-mermaid') {
              return (
                <code className={className} {...props}>
                  {children}
                </code>
              );
            }
            return (
              <code className={className} {...props}>
                {children}
              </code>
            );
          },
        }}
      >
        {content}
      </ReactMarkdown>
    </div>
  );
}
