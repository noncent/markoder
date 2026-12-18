import { getDocument } from "pdfjs-dist/legacy/build/pdf.mjs";
import { readFile } from "node:fs/promises";
import assert from "node:assert/strict";
const pdf = await getDocument({
  data: new Uint8Array(await readFile(".cache/wide.pdf")),
}).promise;
assert.ok(pdf.numPages >= 2);
const rows = [];
for (let i = 1; i <= pdf.numPages; i++) {
  const page = await pdf.getPage(i);
  const { width, height } = page.getViewport({ scale: 1 });
  assert.ok(Math.abs(width - 842) < 2 && Math.abs(height - 595) < 2);
  const text = (await page.getTextContent()).items
    .map((it) => it.str)
    .join(" ");
  assert.ok(text.includes("Description") && text.includes("Owner"));
  rows.push(...Array.from(text.matchAll(/Right(\d+)/g), (m) => +m[1]));
}
assert.deepEqual(
  rows,
  Array.from({ length: 90 }, (_, i) => i + 1),
);
console.log(
  "Validated all 90 rows, repeated column headings and landscape A4 dimensions across",
  pdf.numPages,
  "pages",
);
await pdf.loadingTask.destroy();
