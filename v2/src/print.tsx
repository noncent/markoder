import { useState, useRef, useEffect } from "react";
import {
  getDocument,
  GlobalWorkerOptions,
  type PDFDocumentProxy,
} from "pdfjs-dist";
import worker from "pdfjs-dist/build/pdf.worker.min.mjs?url";
import {
  Download,
  Columns3,
  RotateCcw,
  X,
  LoaderCircle,
  Printer,
} from "lucide-react";
import {
  type Doc,
  type Prefs,
  type Paper,
  sizes,
  standard,
  geometry,
} from "./model";
import { standalone } from "./render";
GlobalWorkerOptions.workerSrc = worker;
function Page({ pdf, index }: { pdf: PDFDocumentProxy; index: number }) {
  const ref = useRef<HTMLCanvasElement>(null);
  useEffect(() => {
    let stop = false,
      task: { cancel: () => void } | undefined;
    const canvas = ref.current!;
    const observer = new IntersectionObserver(
      (entries) => {
        if (!entries[0].isIntersecting) {
          task?.cancel();
          task = undefined;
          canvas.width = 1;
          canvas.height = 1;
          return;
        }
        pdf.getPage(index).then((page) => {
          if (stop) return;
          const viewport = page.getViewport({
            scale: Math.min(2, 1500 / page.getViewport({ scale: 1 }).width),
          });
          canvas.width = viewport.width;
          canvas.height = viewport.height;
          const render = page.render({ canvas, viewport });
          task = render;
          render.promise.catch(() => {});
        });
      },
      { rootMargin: "500px" },
    );
    observer.observe(canvas);
    return () => {
      stop = true;
      observer.disconnect();
      task?.cancel();
    };
  }, [pdf, index]);
  return <canvas ref={ref} aria-label={"Page " + index} />;
}
function NumberField({
  label,
  value,
  min,
  max,
  set,
}: {
  label: string;
  value: number;
  min: number;
  max: number;
  set: (n: number) => void;
}) {
  const [temp, input] = useState(String(value));
  useEffect(() => input(String(value)), [value]);
  return (
    <label>
      {label}
      <input
        type="number"
        value={temp}
        min={min}
        max={max}
        onChange={(e) => {
          input(e.target.value);
          const n = e.target.valueAsNumber;
          if (n >= min && n <= max) set(n);
        }}
        onBlur={() => input(String(value))}
      />
    </label>
  );
}
export default function Print({
  doc,
  prefs,
  p,
  set,
  close,
}: {
  doc: Doc;
  prefs: Prefs;
  p: Paper;
  set: (p: Paper) => void;
  close: () => void;
}) {
  const [result, display] = useState<{
      pdf: PDFDocumentProxy;
      bytes: Uint8Array;
      key: string;
    }>(),
    [error, fail] = useState(""),
    [zoom, scale] = useState(100);
  const g = geometry(p),
    key = JSON.stringify([g, doc.id, doc.text, prefs.face, doc.widths]);
  const ready = result?.key === key;
  useEffect(() => {
    let canceled = false,
      loaded: PDFDocumentProxy | undefined;
    fail("");
    const timer = setTimeout(async () => {
      try {
        const html = await standalone(doc, p, prefs);
        if (canceled) return;
        const bytes = await window.studio.pdf(html, g);
        if (canceled) return;
        loaded = await getDocument({
          data: bytes.slice(),
          useSystemFonts: true,
        }).promise;
        if (canceled) {
          void loaded.loadingTask.destroy();
          return;
        }
        display({ pdf: loaded, bytes, key });
      } catch (e) {
        if (!canceled) fail(String(e));
      }
    }, 320);
    return () => {
      clearTimeout(timer);
      canceled = true;
      void loaded?.loadingTask.destroy();
    };
  }, [key]);
  const change = (delta: Partial<Paper>) => set({ ...p, ...delta });
  const field = (
    label: string,
    k: "w" | "h" | "x" | "y" | "gap" | "pad" | "font",
    min: number,
    max: number,
  ) => (
    <NumberField
      label={label}
      value={g[k]}
      min={min}
      max={max}
      set={(value) => change({ [k]: value })}
    />
  );
  return (
    <section className="print dialog">
      <header>
        <Printer size={19} />
        <strong>Page setup</strong>
        <span className="muted truncate">{doc.name}</span>
        <i />
        <button onClick={close} title="Close">
          <X />
        </button>
      </header>
      <div className="printbody">
        <div className="controls">
          <div className="row">
            <button
              className="tinted"
              onClick={() =>
                change({
                  landscape: true,
                  x: 9,
                  y: 12,
                  font: 10,
                  gap: 10,
                  pad: 3,
                  equal: false,
                })
              }
            >
              <Columns3 />
              Wide table
            </button>
            <button onClick={() => set(standard)}>
              <RotateCcw />
              Reset
            </button>
          </div>
          <h4>Paper</h4>
          <select
            aria-label="Paper size"
            value={p.size}
            onChange={(e) => change({ size: e.target.value })}
          >
            {[...Object.keys(sizes), "Custom"].map((s) => (
              <option key={s}>{s}</option>
            ))}
          </select>
          {p.size === "Custom" && (
            <div className="pair">
              {field("Width · mm", "w", 70, 600)}
              {field("Height · mm", "h", 70, 600)}
            </div>
          )}
          <div className="segment">
            {["Portrait", "Landscape"].map((s, i) => (
              <button
                key={s}
                className={Number(p.landscape) === i ? "active" : ""}
                onClick={() => change({ landscape: !!i })}
              >
                {s}
              </button>
            ))}
          </div>
          <p className="muted">
            {g.width} × {g.height} mm · {(g.width - 2 * g.x).toFixed(1)} mm text
            width
          </p>
          <h4>Margins & spacing</h4>
          <div className="pair">
            {field("Sides · mm", "x", 0, Math.floor((g.width - 35) / 2))}
            {field(
              "Top / bottom · mm",
              "y",
              p.numbers || p.header || p.footer ? 12 : 0,
              Math.floor((g.height - 35) / 2),
            )}
            {field("Text · pt", "font", 7, 26)}
            {field("Block gap · px", "gap", 0, 48)}
            {field("Cell inset · px", "pad", 0, 18)}
            <label>
              Columns
              <select
                value={+p.equal}
                onChange={(e) => change({ equal: !!Number(e.target.value) })}
              >
                <option value="0">Fit content</option>
                <option value="1">Equal</option>
              </select>
            </label>
          </div>
          <h4>Page details</h4>
          {(["header", "footer"] as const).map((k) => (
            <input
              key={k}
              maxLength={100}
              value={p[k]}
              aria-label={k}
              placeholder={k === "header" ? "Header text" : "Footer text"}
              onChange={(e) => change({ [k]: e.target.value })}
            />
          ))}
          <label>
            <input
              type="checkbox"
              checked={p.numbers}
              onChange={() => change({ numbers: !p.numbers })}
            />{" "}
            Page numbers
          </label>
          <label>
            <input
              type="checkbox"
              checked={p.toc}
              onChange={() => change({ toc: !p.toc })}
            />{" "}
            Table of contents
          </label>
        </div>
        <div className="proof">
          {ready && (
            <div
              style={
                {
                  width: zoom + "%",
                  margin: "auto",
                  "--aspect": g.width / g.height,
                } as React.CSSProperties
              }
            >
              {Array.from({ length: result.pdf.numPages }, (_, i) => (
                <Page key={i} index={i + 1} pdf={result.pdf} />
              ))}
            </div>
          )}
          {error ? (
            <div role="alert">{error}</div>
          ) : (
            !ready && (
              <div className="loading">
                <LoaderCircle />
                Preparing pages…
              </div>
            )
          )}
        </div>
      </div>
      <footer>
        {ready
          ? result.pdf.numPages +
            (result.pdf.numPages === 1 ? " page · " : " pages · ") +
            Math.ceil(result.bytes.length / 1024) +
            " KB"
          : "PDF preview"}
        <i />
        <button onClick={() => scale(Math.max(45, zoom - 15))}>−</button>
        {zoom}%
        <button onClick={() => scale(Math.min(200, zoom + 15))}>+</button>
        <button
          className="primary"
          disabled={!ready}
          onClick={async () => {
            try {
              if (
                ready &&
                (await window.studio.exportFile(doc.name, "pdf", result.bytes))
              )
                close();
            } catch (e) {
              fail(String(e));
            }
          }}
        >
          <Download />
          Save PDF
        </button>
      </footer>
    </section>
  );
}
