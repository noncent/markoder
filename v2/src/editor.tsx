import { useLayoutEffect, useRef } from "react";

import {
  EditorView,
  keymap,
  lineNumbers,
  highlightActiveLineGutter,
} from "@codemirror/view";
import { EditorState, Compartment } from "@codemirror/state";
import { markdown } from "@codemirror/lang-markdown";
import { languages } from "@codemirror/language-data";
import { oneDark } from "@codemirror/theme-one-dark";
import {
  autocompletion,
  acceptCompletion,
  type CompletionContext,
} from "@codemirror/autocomplete";
import {
  defaultKeymap,
  history,
  historyKeymap,
  indentWithTab,
} from "@codemirror/commands";
import {
  syntaxHighlighting,
  defaultHighlightStyle,
  bracketMatching,
  foldGutter,
  foldKeymap,
} from "@codemirror/language";
import { searchKeymap } from "@codemirror/search";
import { closeBrackets, closeBracketsKeymap } from "@codemirror/autocomplete";
import { type Prefs, type Doc, geometry, type Paper } from "./model";
import { decorate, paperVars } from "./render";
export const snippets: Record<string, string> = {
  heading: "## Section title",
  table:
    "| Item | Details | Status |\n| --- | --- | --- |\n| First | Description | Ready |\n| Second | Description | Draft |",
  checklist: "- [ ] First task\n- [ ] Next task",
  quote: "> A useful thought",
  code: "```js\n// Write code here\n```",
  diagram: "```mermaid\nflowchart LR\n  A[Start] --> B[Finish]\n```",
  math: "$$\nE = mc^2\n$$",
  image: "![Alt text](image.png)",
  rule: "\n---\n",
  list: "- List item",
};
function complete(ctx: CompletionContext) {
  const token = ctx.matchBefore(/\/[\w-]*$/);
  if (
    token &&
    (!token.from || /\s/.test(ctx.state.sliceDoc(token.from - 1, token.from)))
  )
    return {
      from: token.from,
      options: Object.entries(snippets).map(([key, apply]) => ({
        label: "/" + key,
        apply,
        type: "keyword",
        detail: "Insert " + key,
      })),
    };
  const word = ctx.matchBefore(/[\p{L}\d_]+/u);
  if (!word || (!ctx.explicit && word.text.length < 3)) return null;
  const words = new Set(
    ctx.state.doc.toString().match(/[\p{L}][\p{L}\d_-]{3,}/gu),
  );
  words.delete(word.text);
  return {
    from: word.from,
    options: [...words]
      .slice(0, 3000)
      .map((label) => ({ label, type: "text" })),
  };
}
export function insert(view: EditorView, key: string) {
  const { from, to } = view.state.selection.main;
  const selected = view.state.sliceDoc(from, to);
  const wraps: Record<string, string[]> = {
    bold: ["**", "**", "bold"],
    italic: ["_", "_", "italic"],
    link: ["[", "](https://)", "label"],
    inline: ["`", "`", "code"],
    strike: ["~~", "~~", "text"],
  };
  const spec = wraps[key];
  const value = spec
    ? spec[0] + (selected || spec[2]) + spec[1]
    : (view.state.doc.lineAt(from).from === from ? "" : "\n") + snippets[key];
  const anchor = from + (spec ? spec[0].length : value.length);
  view.dispatch({
    changes: { from, to, insert: value },
    selection: {
      anchor,
      head: anchor + (spec ? (selected || spec[2]).length : 0),
    },
    scrollIntoView: true,
  });
  view.focus();
}
const adjustable = new Compartment();
function config(p: Prefs) {
  return [
    p.wrap ? EditorView.lineWrapping : [],
    p.lines ? [lineNumbers(), highlightActiveLineGutter(), foldGutter()] : [],
    ["Dusk", "Midnight"].includes(p.theme) ? oneDark : [],
    EditorView.theme({
      "&": {
        height: "100%",
        backgroundColor: "transparent",
        fontSize: p.font + "px",
      },
      ".cm-content": { padding: "28px 14px" },
      ".cm-scroller": {
        lineHeight: String(p.leading),
        fontFamily: '"SFMono-Regular",Consolas,"Liberation Mono",monospace',
      },
      ".cm-gutters": {
        background: "transparent",
        border: "none",
        color: "var(--muted)",
      },
      ".cm-lineNumbers .cm-gutterElement": { paddingLeft: "16px" },
      "&.cm-focused": { outline: "none" },
    }),
  ];
}
export type Bridge = {
  editor: EditorView | null;
  preview: HTMLDivElement | null;
  lock: { target: HTMLElement; top: number } | null;
  sync: boolean;
  states: Map<string, { state: EditorState; top: number; preview: number }>;
};
export function sync(b: Bridge, source: HTMLElement) {
  const v = b.editor,
    p = b.preview;
  if (!b.sync || !p || !v || !p.clientHeight || !v.scrollDOM.clientHeight)
    return;
  if (b.lock?.target === source) {
    const expected = b.lock.top;
    b.lock = null;
    if (Math.abs(expected - source.scrollTop) < 1) return;
  }
  const e = v.scrollDOM,
    target = source === e ? p : e;
  const maxE = e.scrollHeight - e.clientHeight,
    maxP = p.scrollHeight - p.clientHeight;
  if (maxE < 1 || maxP < 1) return;
  const points = [[0, 0]];
  const top = p.getBoundingClientRect().top - p.scrollTop;
  for (const block of p.querySelectorAll<HTMLElement>("[data-line]")) {
    const n = Number(block.dataset.line);
    if (!n || n > v.state.doc.lines) continue;
    const y = v.lineBlockAt(v.state.doc.line(n).from).top;
    const z = block.getBoundingClientRect().top - top - 18;
    const prev = points.at(-1)!;
    if (y > prev[0] && z > prev[1] && y < maxE && z < maxP) points.push([y, z]);
  }
  points.push([maxE, maxP]);
  const a = source === e ? 0 : 1,
    d = 1 - a,
    pos = Math.max(0, source.scrollTop);
  let i = 1;
  while (i < points.length - 1 && points[i][a] < pos) i++;
  const left = points[i - 1],
    right = points[i];
  const next =
    left[d] + ((right[d] - left[d]) * (pos - left[a])) / (right[a] - left[a]);
  if (Math.abs(next - target.scrollTop) > 0.8) {
    target.scrollTop = next;
    b.lock = { target, top: target.scrollTop };
  }
}
export function Editor({
  doc,
  prefs,
  bridge,
  onText,
}: {
  doc: Doc;
  prefs: Prefs;
  bridge: Bridge;
  onText: (text: string) => void;
}) {
  const ref = useRef<HTMLDivElement>(null),
    callback = useRef(onText);
  callback.current = onText;
  useLayoutEffect(() => {
    const cached = bridge.states.get(doc.id);
    const state =
      cached?.state.doc.toString() === doc.text
        ? cached.state
        : EditorState.create({
            doc: doc.text,
            extensions: [
              markdown({ codeLanguages: languages }),
              syntaxHighlighting(defaultHighlightStyle, { fallback: true }),
              history(),
              bracketMatching(),
              closeBrackets(),
              autocompletion({ override: [complete] }),
              keymap.of([
                { key: "Tab", run: acceptCompletion },
                indentWithTab,
                ...defaultKeymap,
                ...historyKeymap,
                ...searchKeymap,
                ...foldKeymap,
                ...closeBracketsKeymap,
                ...["bold", "italic", "link"].map((key, i) => ({
                  key: "Mod-" + ["b", "i", "k"][i],
                  run: (v: EditorView) => {
                    insert(v, key);
                    return true;
                  },
                })),
              ]),
              adjustable.of(config(prefs)),
              EditorView.updateListener.of((u) => {
                if (u.docChanged) callback.current(u.state.doc.toString());
              }),
            ],
          });
    const v = new EditorView({ parent: ref.current!, state });
    bridge.editor = v;
    const scroll = () => sync(bridge, v.scrollDOM);
    v.scrollDOM.addEventListener("scroll", scroll);
    if (cached) v.scrollDOM.scrollTop = cached.top;
    v.focus();
    return () => {
      bridge.states.set(doc.id, {
        state: v.state,
        top: v.scrollDOM.scrollTop,
        preview: bridge.preview?.scrollTop ?? 0,
      });
      v.destroy();
      bridge.editor = null;
    };
  }, [doc.id]);
  useLayoutEffect(() => {
    bridge.editor?.dispatch({ effects: adjustable.reconfigure(config(prefs)) });
  }, [prefs, doc.id]);
  useLayoutEffect(() => {
    const v = bridge.editor;
    if (v && v.state.doc.toString() !== doc.text)
      v.dispatch({
        changes: { from: 0, to: v.state.doc.length, insert: doc.text },
      });
  }, [doc.text]);
  return <div ref={ref} className="editor" />;
}
export function Preview({
  doc,
  prefs,
  layout,
  html,
  bridge,
  update,
}: {
  doc: Doc;
  prefs: Prefs;
  layout: Paper;
  html: string;
  bridge: Bridge;
  update: (d: Doc) => void;
}) {
  const ref = useRef<HTMLElement>(null),
    container = useRef<HTMLDivElement>(null);
  const g = geometry(layout);
  useLayoutEffect(() => {
    const node = container.current!;
    bridge.preview = node;
    node.scrollTop = bridge.states.get(doc.id)?.preview ?? 0;
    const scroll = () => sync(bridge, node);
    node.addEventListener("scroll", scroll);
    return () => {
      node.removeEventListener("scroll", scroll);
    };
  }, [doc.id]);
  useLayoutEffect(() => {
    const page = ref.current!,
      el = document.createElement("div");
    el.innerHTML = html;
    let current = true;
    decorate(el, doc, true).then(() => {
      if (current) {
        page.replaceChildren(...Array.from(el.childNodes));
        if (bridge.editor?.hasFocus) sync(bridge, bridge.editor.scrollDOM);
      }
    });
    return () => {
      current = false;
    };
  }, [html, doc.path, doc.id, doc.widths]);
  useLayoutEffect(() => {
    const page = ref.current!,
      node = container.current!;
    const fit = () => {
      page.style.zoom = prefs.paper
        ? String(Math.min(1, (node.clientWidth - 34) / ((g.width * 96) / 25.4)))
        : "1";
    };
    const observer = new ResizeObserver(fit);
    observer.observe(node);
    fit();
    return () => observer.disconnect();
  }, [prefs.paper, g.width]);
  const style = {
    ...paperVars(g, prefs),
    ...(prefs.paper
      ? {
          width: g.width + "mm",
          minHeight: g.height + "mm",
          padding: g.y + "mm " + g.x + "mm",
        }
      : { maxWidth: prefs.width, "--pt": "12pt" }),
  };
  return (
    <div ref={container} className={"preview " + (prefs.paper ? "sheet" : "")}>
      <article
        ref={ref}
        className="paper"
        style={style}
        onClick={(event) => {
          const link = (event.target as HTMLElement).closest("a");
          if (link) {
            event.preventDefault();
            const href = link.getAttribute("href") || "";
            if (/^https?:/i.test(href)) void window.studio.external(href);
            else if (href.startsWith("#"))
              document.getElementById(href.slice(1))?.scrollIntoView();
          }
        }}
        onDoubleClick={(e) => {
          const el = e.target as HTMLElement;
          if (el.classList.contains("grip")) {
            const widths = { ...doc.widths };
            delete widths[Number(el.dataset.table)];
            update({ ...doc, widths });
          }
        }}
        onPointerDown={(e) => {
          const el = e.target as HTMLElement;
          if (!el.classList.contains("grip")) return;
          e.preventDefault();
          el.setPointerCapture(e.pointerId);
          const table = el.closest("table")!,
            cells = Array.from(table.rows[0].cells),
            i = Number(el.dataset.column),
            index = Number(el.dataset.table),
            total = table.getBoundingClientRect().width;
          const widths = cells.map(
              (c) => (100 * c.getBoundingClientRect().width) / total,
            ),
            start = e.clientX,
            left = widths[i],
            sum = left + widths[i + 1],
            min = Math.min(6, sum / 3);
          el.onpointermove = (ev) => {
            widths[i] = Math.max(
              min,
              Math.min(sum - min, left + (100 * (ev.clientX - start)) / total),
            );
            widths[i + 1] = sum - widths[i];
            table.style.tableLayout = "fixed";
            cells.forEach((cell, j) => (cell.style.width = widths[j] + "%"));
          };
          el.onlostpointercapture = () => {
            el.onpointermove = null;
            el.onlostpointercapture = null;
            if (widths[i] !== left)
              update({ ...doc, widths: { ...doc.widths, [index]: widths } });
          };
        }}
      />
    </div>
  );
}
