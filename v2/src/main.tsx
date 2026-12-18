import React, {
  useEffect,
  useRef,
  useState,
  useMemo,
  lazy,
  Suspense,
} from "react";
import { createRoot } from "react-dom/client";
import {
  FileText,
  FolderOpen,
  Plus,
  PanelLeft,
  Columns2,
  Eye,
  Maximize2,
  PencilLine,
  Download,
  Save,
  Settings2,
  History,
  Command,
  Search,
  X,
  Bold,
  Italic,
  Strikethrough,
  Heading2,
  Code2,
  Link2,
  List,
  ListChecks,
  Quote,
  Table2,
  Workflow,
  Sigma,
  ArrowUpDown,
  FileOutput,
  SquarePen,
  Check,
  BookOpen,
  FilePlus2,
  ChevronDown,
  Image as ImageIcon,
  Undo2,
  Redo2,
  FileCode2,
  ArrowLeft,
  PanelTop,
  AlignLeft,
  Folder,
  NotebookPen,
  TextCursorInput,
  LockKeyhole,
} from "lucide-react";
import { undo, redo } from "@codemirror/commands";
import { openSearchPanel } from "@codemirror/search";
import {
  type Doc,
  type Folder as Workspace,
  type Mode,
  type FileData,
  type Session,
  create,
  checkpoint,
  initial,
  standard,
  sample,
  themes,
} from "./model";
import { Editor, Preview, type Bridge, insert, snippets } from "./editor";
import { parse, standalone } from "./render";
import "katex/dist/katex.min.css";
import "highlight.js/styles/github.css";
import "./page.css";
import "./ui.css";
const Print = lazy(() => import("./print"));
const api = window.studio,
  mod = api.mac ? "⌘" : "Ctrl+";
const modes = [
  ["Editor", PencilLine],
  ["Split", Columns2],
  ["Read", Eye],
  ["Focus", Maximize2],
] as const;
const tools = [
  ["bold", Bold, "Bold"],
  ["italic", Italic, "Italic"],
  ["strike", Strikethrough, "Strikethrough"],
  ["heading", Heading2, "Heading"],
  ["list", List, "List"],
  ["checklist", ListChecks, "Checklist"],
  ["quote", Quote, "Quote"],
  ["link", Link2, "Link"],
  ["image", ImageIcon, "Image"],
  ["table", Table2, "Table"],
  ["code", Code2, "Code block"],
  ["diagram", Workflow, "Mermaid"],
  ["math", Sigma, "Equation"],
] as const;
const actions = [
  ["new", "New tab", "N"],
  ["open", "Open files", "O"],
  ["folder", "Open folder", "Shift+O"],
  ["save", "Save", "S"],
  ["as", "Save as", "Shift+S"],
  ["pdf", "Page setup & export PDF", "Shift+E"],
  ["html", "Export HTML", ""],
  ["copy", "Copy HTML", ""],
  ["find", "Find and replace", "F"],
  ["history", "Document history", ""],
  ["settings", "Appearance & preferences", ""],
  ["sync", "Toggle synchronized scrolling", ""],
  ["paper", "Toggle paper width", ""],
  ["focus", "Toggle focus mode", "Shift+F"],
  ["close", "Close tab", "W"],
];
function App({
  restored,
}: {
  restored: Awaited<ReturnType<typeof api.restore>>;
}) {
  const first = useMemo(() => create({ name: "Welcome.md", text: sample }), []);
  const [docs, setDocs] = useState<Doc[]>(
    restored?.data.docs.length ? restored.data.docs : [first],
  );
  const [active, activate] = useState(restored?.data.active || first.id);
  const [folder, setFolder] = useState<Workspace | null>(
    restored?.folder ?? null,
  );
  const [prefs, setPrefs] = useState({ ...initial, ...restored?.data.prefs });
  const [layout, setLayout] = useState({
    ...standard,
    ...restored?.data.layout,
  });
  const [mode, setMode] = useState<Mode>("Split"),
    [side, sidebar] = useState(true);
  const [panel, show] = useState(""),
    [query, search] = useState(""),
    [cursor, select] = useState(0);
  const [update, status] = useState("Automatic checks off"),
    [notice, notify] = useState(""),
    [filter, filterBy] = useState("");
  const [store, storage] = useState("Local drafts"),
    [split, resize] = useState(49);
  const bridge = useMemo<Bridge>(
    () => ({
      states: new Map(),
      editor: null,
      preview: null,
      lock: null,
      sync: true,
    }),
    [],
  );
  bridge.sync = prefs.sync && mode === "Split";
  const doc = docs.find((d) => d.id === active) ?? docs[0];
  const [delayed, delay] = useState(doc.text);
  useEffect(() => {
    const t = setTimeout(() => delay(doc.text), 105);
    return () => clearTimeout(t);
  }, [doc.text]);
  const currentDoc = useRef(doc.id);
  const currentText = currentDoc.current === doc.id ? delayed : doc.text;
  const parsed = useMemo(() => parse(currentText), [currentText]);
  const words = useMemo(() => delayed.match(/\S+/g)?.length || 0, [delayed]);
  const session = useRef<Session>({ docs, active, prefs, layout });
  session.current = { docs, active, prefs, layout };
  const latest = useRef<(cmd: string) => void>(() => {});
  const errors = (e: unknown) =>
    notify(
      String(e).replace(/^Error: Error invoking remote method .*?Error: /, ""),
    );
  const replace = (d: Doc) =>
    setDocs((all) => all.map((it) => (it.id === d.id ? d : it)));
  const edit = (text: string) =>
    setDocs((all) => all.map((d) => (d.id === doc.id ? { ...d, text } : d)));
  const dirty = (d: Doc) =>
    d.text !== d.saved || (!d.path && !!d.text && d.text !== sample);
  const remember = () => api.remember(session.current);
  useEffect(() => {
    storage("Backing up…");
    const timer = setTimeout(
      () =>
        remember()
          .then(() => storage("Draft backed up"))
          .catch((e) => {
            storage("Backup failed");
            errors(e);
          }),
      450,
    );
    return () => clearTimeout(timer);
  }, [docs, active, prefs, layout, folder]);
  useEffect(() => {
    const timer = setInterval(
      () =>
        setDocs((list) =>
          list.some((d) => dirty(d) && d.history[0]?.text !== d.text)
            ? list.map((d) => (dirty(d) ? checkpoint(d) : d))
            : list,
        ),
      30000,
    );
    api.onCommand((c) => latest.current(c));
    api.onUpdate(status);
    return () => clearInterval(timer);
  }, []);
  useEffect(() => {
    api.updates(prefs.updates).then(status).catch(errors);
  }, [prefs.updates]);
  useEffect(() => {
    if (notice) {
      const t = setTimeout(() => notify(""), 5800);
      return () => clearTimeout(t);
    }
  }, [notice]);
  useEffect(() => {
    search("");
    select(0);
  }, [panel]);
  useEffect(() => {
    currentDoc.current = doc.id;
    delay(doc.text);
    document
      .querySelector(".tab.selected")
      ?.scrollIntoView({ block: "nearest", inline: "nearest" });
  }, [doc.id]);
  function add(files: FileData[]) {
    if (!files.length) return;
    const all = [...docs];
    let last = doc;
    for (const file of files) {
      const opened = file.path && all.find((d) => d.path === file.path);
      last = opened || create(file);
      if (!opened) all.push(last);
    }
    setDocs(all);
    activate(last.id);
  }
  async function save(d: Doc, as = false) {
    const file = await api.save({
      file: as ? undefined : d.path,
      name: d.name,
      text: d.text,
      version: d.version,
    });
    if (!file) return false;
    setDocs((all) =>
      all.map((item) =>
        item.id === d.id
          ? { ...checkpoint(item, d.saved), ...file, saved: d.text }
          : item,
      ),
    );
    notify("Saved " + file.name);
    return true;
  }
  function remove(id: string) {
    const rest = docs.filter((d) => d.id !== id);
    if (!rest.length) rest.push(create());
    setDocs(rest);
    if (id === doc.id) activate(rest.at(-1)!.id);
    show("");
    setTimeout(() => bridge.states.delete(id), 100);
  }
  function jump(line: number) {
    const v = bridge.editor;
    if (!v) return;
    const pos = v.state.doc.line(Math.min(line, v.state.doc.lines)).from;
    v.dispatch({ selection: { anchor: pos }, scrollIntoView: true });
    if (mode !== "Read") v.focus();
    bridge.preview
      ?.querySelector("#section-" + line)
      ?.scrollIntoView({ block: "start" });
  }
  async function run(id: string) {
    if (id === "quit") {
      try {
        await remember();
        api.finish();
      } catch (e) {
        errors(e);
        show("failed");
      }
      return;
    }
    if (
      panel &&
      panel !== "commands" &&
      panel !== "exports" &&
      id !== "dismiss"
    )
      return;
    show("");
    switch (id) {
      case "new":
        add([
          {
            name:
              "Untitled" + (docs.length ? " " + (docs.length + 1) : "") + ".md",
            text: "",
          },
        ]);
        break;
      case "open":
        add(await api.open());
        break;
      case "folder": {
        const space = await api.folder();
        if (space) {
          setFolder(space);
          filterBy("");
          sidebar(true);
        }
        break;
      }
      case "save":
      case "as":
        await save(doc, id === "as");
        break;
      case "close":
        dirty(doc) ? show("close") : remove(doc.id);
        break;
      case "focus":
        setMode(mode === "Focus" ? "Split" : "Focus");
        break;
      case "settings":
      case "pdf":
      case "history":
      case "commands":
        show(id);
        break;
      case "sync":
      case "paper":
        setPrefs({ ...prefs, [id]: !prefs[id] });
        break;
      case "html":
      case "copy": {
        const html = await standalone(doc, layout, prefs);
        if (id === "copy") {
          await navigator.clipboard.writeText(html);
          notify("Copied self-contained HTML");
        } else if (await api.exportFile(doc.name, "html", html))
          notify("HTML saved");
        break;
      }
      case "find":
        if (mode === "Read") setMode("Split");
        if (bridge.editor) openSearchPanel(bridge.editor);
        break;
      default:
        if (id.startsWith("goto:")) jump(Number(id.slice(5)));
        else if (id.startsWith("tool:")) {
          if (mode === "Read") setMode("Split");
          if (bridge.editor) insert(bridge.editor, id.slice(5));
        } else if (id.startsWith("mode:")) setMode(id.slice(5) as Mode);
    }
  }
  const act = (id: string) => run(id).catch(errors);
  latest.current = act;
  useEffect(() => {
    const handler = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        if (panel) show("");
        else if (mode === "Focus") setMode("Split");
      }
      if ((e.metaKey || e.ctrlKey) && e.key === ",") {
        e.preventDefault();
        act("settings");
      }
      if (e.ctrlKey && e.key === "Tab" && !panel) {
        e.preventDefault();
        activate(
          docs[
            (docs.indexOf(doc) + (e.shiftKey ? -1 : 1) + docs.length) %
              docs.length
          ].id,
        );
      }
    };
    window.addEventListener("keydown", handler);
    return () => window.removeEventListener("keydown", handler);
  });
  const matches = [
    ...actions,
    ...modes.map(([m]) => ["mode:" + m, m + " mode", ""]),
    ...tools.map(([id, , name]) => ["tool:" + id, "Insert " + name, ""]),
    ...parsed.headings.map((h) => ["goto:" + h.line, "Go to " + h.title, ""]),
  ].filter(([, name]) => name.toLowerCase().includes(query.toLowerCase()));
  const icon = (
    id: string,
    Icon: typeof FileText,
    label: string,
    selected = false,
  ) => (
    <button
      title={label}
      aria-label={label}
      className={selected ? "tinted" : ""}
      onClick={() => act(id)}
    >
      <Icon />
    </button>
  );
  const toggle = (
    name: "wrap" | "lines" | "sync" | "paper" | "updates",
    label: string,
  ) => (
    <label>
      <input
        type="checkbox"
        checked={prefs[name]}
        onChange={() => setPrefs({ ...prefs, [name]: !prefs[name] })}
      />
      {label}
    </label>
  );
  const focus = mode === "Focus";
  return (
    <div className={"app " + (focus ? "focus" : "")} data-theme={prefs.theme}>
      {!focus && (
        <header className="bar">
          <div className="brand">
            <span className="logo">
              M<span>↓</span>
            </span>
            Markoder <small>2</small>
          </div>
          <button title="Toggle sidebar" onClick={() => sidebar(!side)}>
            <PanelLeft />
          </button>
          {icon("open", FolderOpen, "Open document")}
          {icon("save", Save, "Save")}
          <i />
          <div className="segment">
            {modes.map(([name, I]) => (
              <button
                key={name}
                title={name}
                className={name === mode ? "active" : ""}
                onClick={() => setMode(name)}
              >
                <I />
                {name}
              </button>
            ))}
          </div>
          <i />
          {icon("commands", Command, "Command palette")}
          {icon("history", History, "Document history")}
          {icon("settings", Settings2, "Preferences")}
          <div className="export">
            <button className="primary" onClick={() => act("pdf")}>
              <Download />
              Export PDF
            </button>
            <button
              className="primary"
              title="More export options"
              onClick={() => show("exports")}
            >
              <ChevronDown />
            </button>
          </div>
        </header>
      )}
      <div className="main">
        {side && !focus && (
          <aside>
            <div className="asidehead">
              <h4>Workspace</h4>
              <i />
              {icon("folder", FolderOpen, "Open folder")}
              {icon("new", Plus, "New tab")}
            </div>
            {folder ? (
              <>
                <div className="root" title={folder.root}>
                  <Folder />
                  {folder.root.split(/[\\/]/).at(-1)}
                </div>
                <input
                  placeholder="Filter files…"
                  value={filter}
                  onChange={(e) => filterBy(e.target.value)}
                />
                <div className="files">
                  {folder.files
                    .filter((f) =>
                      f.name.toLowerCase().includes(filter.toLowerCase()),
                    )
                    .map((f) => (
                      <button
                        title={f.name}
                        key={f.path}
                        className={doc.path === f.path ? "tinted" : ""}
                        onClick={() =>
                          api
                            .read(f.path)
                            .then((d) => add([d]))
                            .catch(errors)
                        }
                      >
                        <FileText />
                        <span className="truncate">{f.name}</span>
                      </button>
                    ))}
                </div>
              </>
            ) : (
              <button className="openfolder" onClick={() => act("folder")}>
                <FolderOpen />
                Open a folder
              </button>
            )}
            <h4>Open documents</h4>
            <div className="files">
              {docs.map((d) => (
                <button
                  key={d.id}
                  onClick={() => activate(d.id)}
                  className={doc === d ? "tinted" : ""}
                >
                  <FileText />
                  <span className="truncate">{d.name}</span>
                  {dirty(d) && <b>•</b>}
                </button>
              ))}
            </div>
            <div className="asidehead outline">
              <h4>Outline</h4>
              <i />
              <small>{parsed.headings.length}</small>
            </div>
            <nav>
              {parsed.headings.map((h) => (
                <button
                  key={h.line}
                  title={h.title}
                  onClick={() => jump(h.line)}
                  style={{ paddingLeft: Math.min(h.depth - 1, 4) * 11 + 7 }}
                >
                  <small>H{h.depth}</small>
                  <span className="truncate">{h.title}</span>
                </button>
              ))}
              {!parsed.headings.length && (
                <p className="muted">Add a heading with # to start.</p>
              )}
            </nav>
            <i />
            <div className="credit">Markoder 2.0 · Nono (Noncent)</div>
          </aside>
        )}
        <main>
          {!focus && (
            <div className="tabs">
              {docs.map((d) => (
                <div
                  key={d.id}
                  className={"tab " + (d === doc ? "selected" : "")}
                >
                  <button
                    title={d.path || d.name}
                    onClick={() => activate(d.id)}
                  >
                    <FileCode2 />
                    <span className="truncate">{d.name}</span>
                    {dirty(d) && <b>•</b>}
                  </button>
                  <button
                    title="Close tab"
                    onClick={() => {
                      activate(d.id);
                      if (dirty(d)) show("close");
                      else remove(d.id);
                    }}
                  >
                    <X />
                  </button>
                </div>
              ))}
              {icon("new", Plus, "New tab")}
            </div>
          )}
          {!focus && (
            <div className="tools">
              {mode !== "Read" && (
                <>
                  <button
                    title="Undo"
                    onClick={() => bridge.editor && undo(bridge.editor)}
                  >
                    <Undo2 />
                  </button>
                  <button
                    title="Redo"
                    onClick={() => bridge.editor && redo(bridge.editor)}
                  >
                    <Redo2 />
                  </button>
                  {tools.map(([id, I, label], i) => (
                    <React.Fragment key={id}>
                      {[0, 3, 7, 10].includes(i) && <em />}
                      {icon("tool:" + id, I, label)}
                    </React.Fragment>
                  ))}
                  {icon("find", Search, "Find and replace")}
                </>
              )}
              <i />
              {mode === "Split" && (
                <button
                  title="Synchronize scrolling"
                  className={prefs.sync ? "tinted" : ""}
                  onClick={() => act("sync")}
                >
                  <ArrowUpDown />
                  Sync
                </button>
              )}
              {mode !== "Editor" && (
                <button
                  title="Toggle paper width"
                  className={prefs.paper ? "tinted" : ""}
                  onClick={() => act("paper")}
                >
                  <PanelTop />
                  {layout.size}
                </button>
              )}
            </div>
          )}
          {focus && (
            <button className="leave" onClick={() => setMode("Split")}>
              <ArrowLeft />
              Exit focus
            </button>
          )}
          <section
            className="workspace"
            data-mode={mode}
            style={{ "--split": split + "%" } as React.CSSProperties}
          >
            <Editor doc={doc} prefs={prefs} bridge={bridge} onText={edit} />
            <div
              className="divider"
              onPointerDown={(e) => {
                const el = e.currentTarget,
                  r = el.parentElement!.getBoundingClientRect();
                el.setPointerCapture(e.pointerId);
                el.onpointermove = (ev) =>
                  resize(
                    Math.min(
                      73,
                      Math.max(27, (100 * (ev.clientX - r.left)) / r.width),
                    ),
                  );
                el.onlostpointercapture = () => (el.onpointermove = null);
              }}
              onDoubleClick={() => resize(49)}
            />
            <Preview
              doc={doc}
              prefs={prefs}
              bridge={bridge}
              layout={layout}
              html={parsed.html}
              update={replace}
            />
          </section>
        </main>
      </div>
      {!focus && (
        <footer className="bottom">
          <span>
            <Check />
            {store}
          </span>
          <span>
            {dirty(doc)
              ? "Unsaved edits"
              : doc.path
                ? "Saved file"
                : "Local document"}
          </span>
          <i />
          <span>{words.toLocaleString()} words</span>
          <span>{delayed.length.toLocaleString()} characters</span>
          <span>{Math.ceil(words / 220)} min read</span>
          <button onClick={() => act("settings")}>
            {prefs.theme}
            <ChevronDown />
          </button>
        </footer>
      )}
      {panel && (
        <div
          className="overlay"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) show("");
          }}
        >
          {panel === "pdf" ? (
            <Suspense fallback={<div className="dialog">Loading…</div>}>
              <Print
                doc={doc}
                prefs={prefs}
                p={layout}
                set={setLayout}
                close={() => show("")}
              />
            </Suspense>
          ) : (
            <section className={"dialog compact " + panel}>
              <header>
                <strong>
                  {
                    (
                      {
                        commands: "Command palette",
                        settings: "Preferences",
                        history: "Document history",
                        close: "Unsaved changes",
                        failed: "Backup failed",
                        exports: "Export document",
                      } as Record<string, string>
                    )[panel]
                  }
                </strong>
                <i />
                <button onClick={() => show("")}>
                  <X />
                </button>
              </header>
              <div className="content">
                {panel === "commands" && (
                  <>
                    <input
                      autoFocus
                      placeholder="Search commands or headings…"
                      value={query}
                      onChange={(e) => {
                        search(e.target.value);
                        select(0);
                      }}
                      onKeyDown={(e) => {
                        if (e.key === "Enter" && matches[cursor])
                          act(matches[cursor][0]);
                        if (["ArrowDown", "ArrowUp"].includes(e.key)) {
                          e.preventDefault();
                          const next = Math.max(
                            0,
                            Math.min(
                              matches.length - 1,
                              cursor + (e.key === "ArrowDown" ? 1 : -1),
                            ),
                          );
                          select(next);
                          document
                            .getElementById("choice" + next)
                            ?.scrollIntoView({ block: "nearest" });
                        }
                      }}
                    />
                    <div className="choices">
                      {matches.map(([id, name, k], i) => (
                        <button
                          id={"choice" + i}
                          key={id}
                          className={cursor === i ? "tinted" : ""}
                          onClick={() => act(id)}
                        >
                          {name}
                          <i />
                          {k && <kbd>{mod + k}</kbd>}
                        </button>
                      ))}
                    </div>
                  </>
                )}
                {panel === "exports" &&
                  [
                    ["pdf", "PDF with page setup"],
                    ["html", "Self-contained HTML"],
                    ["copy", "Copy HTML source"],
                  ].map(([id, name]) => (
                    <button
                      key={id}
                      onClick={() => {
                        act(id);
                      }}
                    >
                      <FileOutput />
                      {name}
                    </button>
                  ))}
                {panel === "history" && (
                  <>
                    <p>
                      Snapshots every 30 seconds while editing and before
                      saving. Restoring keeps a copy of the current draft.
                    </p>
                    <button
                      className="tinted"
                      onClick={() => replace(checkpoint(doc))}
                    >
                      Save snapshot
                    </button>
                    {doc.history.map((item, i) => (
                      <button
                        key={i}
                        className="snapshot"
                        onClick={() => {
                          replace({ ...checkpoint(doc), text: item.text });
                          show("");
                        }}
                      >
                        <History />
                        <span>
                          {new Date(item.at).toLocaleString()}
                          <small>
                            {item.text.slice(0, 65) || "Empty document"}
                          </small>
                        </span>
                        <i />
                        Restore
                      </button>
                    ))}
                  </>
                )}
                {panel === "settings" && (
                  <>
                    <h4>Appearance</h4>
                    <div className="swatches">
                      {themes.map((name) => (
                        <button
                          key={name}
                          data-theme={name}
                          onClick={() => setPrefs({ ...prefs, theme: name })}
                        >
                          {prefs.theme === name && <Check />}
                          {name}
                        </button>
                      ))}
                    </div>
                    <label>
                      Reading font
                      <select
                        value={prefs.face}
                        onChange={(e) =>
                          setPrefs({ ...prefs, face: e.target.value })
                        }
                      >
                        <option>Serif</option>
                        <option>Sans serif</option>
                      </select>
                    </label>
                    {(["font", "leading", "width"] as const).map((k, i) => (
                      <label key={k}>
                        {["Editor size", "Line height", "Reading width"][i]}
                        <input
                          type="range"
                          min={[11, 1.2, 450][i]}
                          max={[24, 2.2, 1250][i]}
                          step={[1, 0.05, 10][i]}
                          value={prefs[k]}
                          onChange={(e) =>
                            setPrefs({ ...prefs, [k]: +e.target.value })
                          }
                        />
                        {prefs[k]}
                      </label>
                    ))}
                    {toggle("wrap", "Wrap long lines")}
                    {toggle("lines", "Line numbers and folding")}
                    {toggle("sync", "Synchronize scrolling")}
                    {toggle("paper", "Preview at paper width")}
                    <h4>Updates</h4>
                    {toggle(
                      "updates",
                      "Check & download updates automatically",
                    )}
                    <small>{update}</small>
                    {update === "Restart to update" && (
                      <button
                        onClick={() =>
                          remember()
                            .then(() => api.install())
                            .catch(errors)
                        }
                      >
                        Restart to update
                      </button>
                    )}
                    <small>
                      Markoder 2.0.0 · Nono (Noncent) · Fair Use License
                    </small>
                  </>
                )}
                {panel === "close" && (
                  <>
                    <p>
                      Save changes to <strong>{doc.name}</strong> before
                      closing?
                    </p>
                    <div className="row">
                      <button onClick={() => remove(doc.id)}>Discard</button>
                      <i />
                      <button onClick={() => show("")}>Cancel</button>
                      <button
                        className="primary"
                        onClick={() =>
                          save(doc)
                            .then((ok) => ok && remove(doc.id))
                            .catch(errors)
                        }
                      >
                        Save
                      </button>
                    </div>
                  </>
                )}
                {panel === "failed" && (
                  <>
                    <p>
                      Local recovery failed. Save your open documents before
                      quitting.
                    </p>
                    <button onClick={() => show("")}>Keep editing</button>
                    <button onClick={() => api.finish()}>
                      Quit without backup
                    </button>
                  </>
                )}
              </div>
            </section>
          )}
        </div>
      )}
      {notice && (
        <button className="toast" role="status" onClick={() => notify("")}>
          {notice}
          <X />
        </button>
      )}
    </div>
  );
}
api
  .restore()
  .then((restored) =>
    createRoot(document.getElementById("root")!).render(
      <App restored={restored} />,
    ),
  )
  .catch((e) => {
    document.body.textContent = "Recovery unavailable: " + String(e);
  });
