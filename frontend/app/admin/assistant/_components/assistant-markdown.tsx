"use client";
import ReactMarkdown, { type Components } from "react-markdown";
import remarkGfm from "remark-gfm";

/**
 * Renders the assistant's answer (Markdown: tables, lists, bold) with the
 * app's own table/list styling. Safe by construction: react-markdown never
 * renders raw HTML from the text, and unsafe link protocols (javascript:)
 * are stripped by its default urlTransform. Images are dropped entirely, so
 * an answer can't make the browser fetch an outside URL.
 */
const components: Components = {
  p: ({ children }) => <p className="leading-relaxed [&:not(:first-child)]:mt-2">{children}</p>,
  strong: ({ children }) => <strong className="font-semibold text-foreground">{children}</strong>,
  ul: ({ children }) => <ul className="mt-2 space-y-1 list-disc pl-5 marker:text-muted-foreground">{children}</ul>,
  ol: ({ children }) => <ol className="mt-2 space-y-1 list-decimal pl-5 marker:text-muted-foreground">{children}</ol>,
  li: ({ children }) => <li className="pl-0.5">{children}</li>,
  h1: ({ children }) => <p className="mt-3 first:mt-0 font-semibold text-foreground">{children}</p>,
  h2: ({ children }) => <p className="mt-3 first:mt-0 font-semibold text-foreground">{children}</p>,
  h3: ({ children }) => <p className="mt-3 first:mt-0 font-semibold text-foreground">{children}</p>,
  a: ({ children, href }) => (
    <a href={href} target="_blank" rel="noopener noreferrer" className="text-primary underline underline-offset-2">
      {children}
    </a>
  ),
  code: ({ children }) => <code className="rounded bg-secondary px-1 py-0.5 text-[0.85em]">{children}</code>,
  hr: () => <hr className="my-3 border-border" />,
  table: ({ children }) => (
    <div className="my-3 overflow-x-auto rounded-xl border border-border">
      <table className="w-full text-left text-[13px]">{children}</table>
    </div>
  ),
  thead: ({ children }) => <thead className="bg-secondary/70 text-xs text-muted-foreground">{children}</thead>,
  tbody: ({ children }) => <tbody className="divide-y divide-border">{children}</tbody>,
  tr: ({ children }) => <tr className="hover:bg-secondary/40">{children}</tr>,
  th: ({ children }) => <th className="whitespace-nowrap px-3 py-2 font-medium">{children}</th>,
  // min-w keeps short cells like "10:00–11:30" or "Room 1" on one line; long names still wrap.
  td: ({ children }) => <td className="min-w-[6.5rem] px-3 py-2 align-top text-foreground">{children}</td>,
};

export function AssistantMarkdown({ text }: { text: string }) {
  return (
    <div className="text-sm text-foreground break-words">
      <ReactMarkdown remarkPlugins={[remarkGfm]} components={components} disallowedElements={["img"]} unwrapDisallowed>
        {text}
      </ReactMarkdown>
    </div>
  );
}
