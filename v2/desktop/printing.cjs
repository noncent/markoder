const esc = (s) =>
  String(s).replace(
    /[&<>"']/g,
    (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[
        c
      ],
  );
const valid = (value, min, max) => {
  if (!Number.isFinite(value) || value < min || value > max)
    throw Error("Invalid paper dimensions or margins");
  return value;
};
function printOptions(p) {
  const width = valid(p.width, 70, 600),
    height = valid(p.height, 70, 600);
  const x = valid(p.x, 0, (width - 35) / 2),
    y = valid(p.y, 0, (height - 35) / 2);
  const band = (s, numbers = false) =>
    `<div style="width:100%;display:flex;justify-content:space-between;font:9px sans-serif;color:#526171;padding:0 ${x}mm"><span>${esc(s)}</span>${numbers ? '<span><span class="pageNumber"></span> / <span class="totalPages"></span></span>' : ""}</div>`;
  return {
    printBackground: true,
    preferCSSPageSize: false,
    pageSize: { width: width / 25.4, height: height / 25.4 },
    margins: {
      left: x / 25.4,
      right: x / 25.4,
      top: y / 25.4,
      bottom: y / 25.4,
    },
    displayHeaderFooter: !!(p.header || p.footer || p.numbers),
    headerTemplate: band(p.header),
    footerTemplate: band(p.footer, p.numbers),
  };
}
module.exports = { printOptions };
