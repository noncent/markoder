const test = require("node:test");
const assert = require("node:assert/strict");
const { printOptions } = require("../desktop/printing.cjs");
const paper = {
  width: 279.4,
  height: 215.9,
  x: 12.7,
  y: 25.4,
  header: "",
  footer: "",
  numbers: false,
};
test("Landscape US Letter uses physical margins", () => {
  const opts = printOptions(paper);
  assert.deepEqual(opts.pageSize, { width: 11, height: 8.5 });
  assert.deepEqual(opts.margins, { left: 0.5, right: 0.5, top: 1, bottom: 1 });
  assert.equal(opts.displayHeaderFooter, false);
});
test("Rejects unusable page sizes and margins", () => {
  for (const patch of [
    { width: NaN },
    { height: 0 },
    { x: 200 },
    { y: -1 },
    { width: 700 },
  ])
    assert.throws(() => printOptions({ ...paper, ...patch }));
});
test("Escapes literal header and footer markup and inserts print counters", () => {
  const opts = printOptions({
    ...paper,
    numbers: true,
    header: '<img src="x">',
    footer: "a & b",
  });
  assert.ok(!opts.headerTemplate.includes("<img"));
  assert.match(opts.footerTemplate, /a &amp; b/);
  assert.match(opts.footerTemplate, /pageNumber/);
  assert.match(opts.footerTemplate, /totalPages/);
});
