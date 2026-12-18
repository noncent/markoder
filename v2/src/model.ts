export type FileData = {
  name: string;
  path?: string;
  text: string;
  version?: string;
};
export type Snapshot = { at: number; text: string };
export type Doc = FileData & {
  id: string;
  saved: string;
  history: Snapshot[];
  widths: Record<number, number[]>;
};
export type Folder = { root: string; files: { path: string; name: string }[] };
export type Mode = "Split" | "Editor" | "Read" | "Focus";
export type Paper = {
  size: string;
  w: number;
  h: number;
  landscape: boolean;
  x: number;
  y: number;
  gap: number;
  pad: number;
  font: number;
  header: string;
  footer: string;
  numbers: boolean;
  equal: boolean;
  toc: boolean;
};
export const sizes: Record<string, number[]> = {
  A3: [297, 420],
  A4: [210, 297],
  A5: [148, 210],
  Letter: [215.9, 279.4],
  Legal: [215.9, 355.6],
  Tabloid: [279.4, 431.8],
};
export const standard: Paper = {
  size: "A4",
  w: 210,
  h: 297,
  landscape: false,
  x: 16,
  y: 17,
  gap: 14,
  pad: 6,
  font: 11,
  header: "",
  footer: "",
  numbers: true,
  equal: false,
  toc: false,
};
export function geometry(p: Paper) {
  const [a, b] = sizes[p.size] ?? [p.w, p.h];
  const [width, height] = p.landscape ? [b, a] : [a, b];
  return {
    ...p,
    width,
    height,
    x: Math.min(p.x, (width - 35) / 2),
    y: Math.min(
      Math.max(p.y, p.header || p.footer || p.numbers ? 12 : 0),
      (height - 35) / 2,
    ),
  };
}
export const themes = [
  "Linen",
  "Glacier",
  "Rose",
  "Forest",
  "Dusk",
  "Midnight",
];
export const initial = {
  theme: "Linen",
  font: 15,
  leading: 1.72,
  wrap: true,
  lines: true,
  sync: true,
  paper: false,
  updates: false,
  face: "Serif",
  width: 800,
};
export type Prefs = typeof initial;
export type Session = {
  docs: Doc[];
  active: string;
  prefs: Prefs;
  layout: Paper;
};
export const create = (file?: FileData): Doc => ({
  id: crypto.randomUUID(),
  text: "",
  name: "Untitled.md",
  history: [],
  widths: {},
  ...file,
  saved: file?.text ?? "",
});
export function checkpoint(doc: Doc, text = doc.text) {
  if (doc.history[0]?.text === text) return doc;
  return {
    ...doc,
    history: [{ at: Date.now(), text }, ...doc.history].slice(0, 25),
  };
}
export const sample = `# A field guide to writing

A clear document starts with a simple structure. Write in **Markdown** on the left and see the finished page on the right.

## Build your outline

Use headings to organize ideas. Select a section in the outline to jump to it, or type \`/\` on a new line for a shortcut.

> Good editing starts with a question. What should the reader remember?

## Plan the next edition

| Section | Owner | Status |
| :--- | :--- | :--- |
| Introduction | Maya | Ready |
| Field notes | Alex | In review |
| Illustrations | June | In progress |

Drag a column divider in the preview to resize it. For wider tables, open **Export PDF** and choose **Wide table**.

## Review checklist

- [x] Write the introduction
- [ ] Review the field notes
- [ ] Export a reading copy

## Diagrams and equations

\`\`\`mermaid
flowchart LR
  A[Draft] --> B[Review] --> C[Publish]
\`\`\`

Inline math works too. The area of a circle is $A = \\pi r^2$.

\`\`\`js
const words = draft.trim().split(/\\s+/).length
\`\`\`
`;
declare global {
  interface Window {
    studio: {
      mac: boolean;
      open(): Promise<FileData[]>;
      folder(): Promise<Folder | undefined>;
      read(path: string): Promise<FileData>;
      save(args: {
        file?: string;
        name: string;
        text: string;
        version?: string;
      }): Promise<Omit<FileData, "text"> | undefined>;
      exportFile(
        name: string,
        format: string,
        data: string | Uint8Array,
      ): Promise<boolean>;
      image(path: string, src: string): Promise<string | undefined>;
      external(url: string): Promise<void>;
      pdf(html: string, p: ReturnType<typeof geometry>): Promise<Uint8Array>;
      remember(data: Session): Promise<void>;
      restore(): Promise<{ data: Session; folder: Folder | null } | null>;
      updates(enabled: boolean): Promise<string>;
      install(): Promise<void>;
      finish(): void;
      onCommand(cb: (id: string) => void): void;
      onUpdate(cb: (value: string) => void): void;
    };
    mermaid: {
      initialize(opts: object): void;
      render(id: string, code: string): Promise<{ svg: string }>;
    };
  }
}
