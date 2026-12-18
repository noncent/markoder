import MarkdownIt from "markdown-it";
import katexPlugin from "@traptitech/markdown-it-katex";
import katex from "katex";
import hljs from "highlight.js/lib/common";
import styles from "./page.css?inline";
import math from "katex/dist/katex.min.css?inline";
import code from "highlight.js/styles/github.css?inline";
import { geometry, type Paper, type Doc, type Prefs } from "./model";
export const esc = (text: string) => MarkdownIt().utils.escapeHtml(text);
const md = new MarkdownIt({
  html: false,
  linkify: true,
  highlight: (src, lang) =>
    lang && hljs.getLanguage(lang)
      ? hljs.highlight(src, { language: lang }).value
      : "",
});
md.use(katexPlugin, {
  katex,
  throwOnError: false,
  trust: false,
  maxExpand: 500,
});
window.mermaid.initialize({
  startOnLoad: false,
  securityLevel: "strict",
  theme: "neutral",
  flowchart: { htmlLabels: false },
  suppressErrorRendering: true,
});
const fence = md.renderer.rules.fence!;
md.renderer.rules.fence = (ts, i, ...args) =>
  ts[i].info.trim() === "mermaid"
    ? '<div class="diagram">' + md.utils.escapeHtml(ts[i].content) + "</div>"
    : fence(ts, i, ...args);
md.renderer.rules.image = (ts, i) =>
  '<img alt="' +
  md.utils.escapeHtml(ts[i].content) +
  '" data-source="' +
  md.utils.escapeHtml(String(ts[i].attrGet("src") ?? "")) +
  '">';
export function parse(text: string) {
  const tokens = md.parse(text, {}),
    headings: { title: string; line: number; depth: number }[] = [];
  tokens.forEach((t, i) => {
    if (t.map && t.level === 0) t.attrSet("data-line", String(t.map[0] + 1));
    if (t.type === "heading_open") {
      const title = tokens[i + 1].content,
        line = t.map![0] + 1,
        depth = Number(t.tag[1]);
      t.attrSet("id", "section-" + line);
      headings.push({ title, line, depth });
    }
  });
  return { html: md.renderer.render(tokens, md.options, {}), headings };
}
let seq = 0;
const diagrams = new Map<string, string>();
export async function decorate(root: HTMLElement, doc: Doc, live = false) {
  root.querySelectorAll("li").forEach((li) => {
    const node = li.firstChild;
    if (node?.nodeType !== 3 || !/^\[[ xX]\] /.test(node.textContent ?? ""))
      return;
    const input = document.createElement("input");
    input.type = "checkbox";
    input.disabled = true;
    input.checked = node.textContent![1] !== " ";
    node.textContent = node.textContent!.slice(4);
    li.prepend(input);
    li.classList.add("task");
  });
  root.querySelectorAll("table").forEach((table, index) => {
    const row = table.rows[0];
    if (!row) return;
    const widths = doc.widths[index];
    if (widths?.length === row.cells.length) {
      table.style.tableLayout = "fixed";
      Array.from(row.cells).forEach(
        (cell, i) => (cell.style.width = widths[i] + "%"),
      );
    }
    if (live)
      Array.from(row.cells)
        .slice(0, -1)
        .forEach((cell, i) => {
          const handle = document.createElement("span");
          handle.className = "grip";
          handle.title = "Drag to resize · Double-click to reset";
          handle.dataset.table = String(index);
          handle.dataset.column = String(i);
          cell.append(handle);
        });
  });
  await Promise.all(
    Array.from(root.querySelectorAll("img")).map(async (img) => {
      const src = img.dataset.source ?? "";
      if (/^data:image\/(png|gif|jpeg|webp);base64,/i.test(src)) img.src = src;
      else if (doc.path && !/^[a-z]+:|^\/\//i.test(src)) {
        try {
          const url = await window.studio.image(
            doc.path,
            decodeURIComponent(src),
          );
          if (url) img.src = url;
        } catch {}
      }
      if (!img.hasAttribute("src"))
        img.replaceWith(
          document.createTextNode("[Image: " + (img.alt || src) + "]"),
        );
    }),
  );
  for (const el of root.querySelectorAll<HTMLElement>(".diagram")) {
    const source = el.textContent ?? "";
    try {
      let svg = diagrams.get(source);
      if (!svg) {
        svg = (await window.mermaid.render("flow" + ++seq, source)).svg;
        if (diagrams.size > 35) diagrams.clear();
        diagrams.set(source, svg);
      }
      const image = document.createElement("img");
      image.alt = "Mermaid diagram";
      image.src = "data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg);
      el.replaceChildren(image);
    } catch {
      el.textContent = "Diagram needs attention\n" + source;
    }
  }
}
export function paperVars(p: Paper, prefs: Prefs) {
  return {
    "--body": prefs.face === "Serif" ? "Georgia,serif" : "system-ui,sans-serif",
    "--pt": p.font + "pt",
    "--pad": p.pad + "px",
    "--gap": p.gap + "px",
    "--table": p.equal ? "fixed" : "auto",
  };
}
export async function standalone(doc: Doc, p: Paper, prefs: Prefs) {
  const root = document.createElement("article"),
    parsed = parse(doc.text);
  root.className = "paper";
  root.innerHTML = parsed.html;
  await decorate(root, doc);
  if (p.toc && parsed.headings.length)
    root.insertAdjacentHTML(
      "afterbegin",
      '<nav class="toc"><strong>Contents</strong>' +
        parsed.headings
          .map(
            (h) =>
              '<a style="padding-left:' +
              (h.depth - 1) * 12 +
              'px" href="#section-' +
              h.line +
              '">' +
              esc(h.title) +
              "</a>",
          )
          .join("") +
        "</nav>",
    );
  const g = geometry(p);
  const vars = Object.entries(paperVars(g, prefs))
    .map(([k, v]) => k + ":" + v)
    .join(";");
  return `<!doctype html><html><head><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src data:; font-src data:"><title>${esc(doc.name)}</title><style>${math}\n${code}\n${styles}\n.paper{${vars}}@media screen{body{background:#eef1f3;margin:24px auto}.paper{max-width:${g.width}mm;padding:${g.y}mm ${g.x}mm;background:white;margin:auto}}</style></head><body>${root.outerHTML}</body></html>`;
}
