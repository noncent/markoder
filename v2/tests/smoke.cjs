const { app, dialog, BrowserWindow } = require("electron");
const fs = require("node:fs"),
  path = require("node:path"),
  assert = require("node:assert/strict");
const dest = path.resolve(".cache");
fs.mkdirSync(dest, { recursive: true });
process.env.MARKODER_TEST = fs.mkdtempSync(path.join(dest, "test-"));
const delay = (t) => new Promise((r) => setTimeout(r, t));
const until = async (fn, label) => {
  for (let i = 0; i < 125; i++) {
    if (await fn()) return;
    await delay(100);
  }
  throw Error("Timeout " + label);
};
let win;
app.on("web-contents-created", (_, wc) =>
  wc.on("console-message", (detail) => {
    if (detail.level !== "info")
      console.log(
        String(detail.message).slice(0, 350),
        detail.sourceId,
        detail.lineNumber,
      );
  }),
);
require("../desktop/main.cjs");
app
  .whenReady()
  .then(async () => {
    win = BrowserWindow.getAllWindows()[0];
    const js = (code) => win.webContents.executeJavaScript(code, true);
    const click = (sel) =>
      js("document.querySelector(" + JSON.stringify(sel) + ").click()");
    const shot = async (name) => {
      await delay(250);
      const image = await win.webContents.capturePage();
      fs.writeFileSync(
        path.join(dest, name + ".png"),
        image.resize({ width: 1080 }).toPNG(),
      );
    };
    const command = (id) => win.webContents.send("command", id);
    const wait = (sel) =>
      until(
        () => js("!!document.querySelector(" + JSON.stringify(sel) + ")"),
        sel,
      );
    await wait(".preview table");
    await shot("editor");
    await wait(".diagram img");
    await wait(".katex");
    assert.equal(await js("document.querySelectorAll('.grip').length"), 2);
    win.show();
    win.focus();
    await delay(350);
    const grip = await js(
      "(()=>{const r=document.querySelector('.grip').getBoundingClientRect();return {x:Math.round(r.left+2),y:Math.round(r.top+5)}})()",
    );
    await js(
      "document.querySelector('.grip').scrollIntoView({block:'center'})",
    );
    await delay(150);
    grip.y = await js(
      "Math.round(document.querySelector('.grip').getBoundingClientRect().top+5)",
    );
    for (const [type, offset] of [
      ["mouseDown", 0],
      ["mouseMove", 28],
      ["mouseUp", 28],
    ]) {
      win.webContents.sendInputEvent({
        type,
        x: grip.x + offset,
        y: grip.y,
        button: "left",
        clickCount: 1,
        modifiers: type === "mouseMove" ? ["leftButtonDown"] : [],
      });
      await delay(60);
    }
    await until(
      () =>
        js("document.querySelector('.preview th')?.style.width.endsWith('%')"),
      "resized column",
    );
    await click('button[title="Toggle paper width"]');
    await wait(".preview.sheet");
    command("pdf");
    await wait(".proof canvas");
    await until(
      () => js('document.querySelector(".proof canvas")?.width>100'),
      "Canvas",
    );
    await shot("proof");
    await click(".controls .tinted");
    await wait(".proof canvas");
    await until(
      () => js('document.querySelector(".proof canvas")?.width>100'),
      "Canvas",
    );
    await shot("landscape");
    dialog.showSaveDialog = async () => ({
      canceled: false,
      filePath: path.join(dest, "sample.pdf"),
    });
    await click(".print footer .primary");
    await until(() => js('!document.querySelector(".print")'), "Saved PDF");
    assert.equal(
      fs.readFileSync(path.join(dest, "sample.pdf")).subarray(0, 4).toString(),
      "%PDF",
    );
    const file = path.join(process.env.MARKODER_TEST, "example.md");
    const lines = Array.from(
      { length: 90 },
      (_, i) =>
        "| " +
        (i + 1) +
        " | A glossary of terms and descriptions | Team | Complete | Right" +
        (i + 1) +
        " |",
    ).join("\n");
    fs.writeFileSync(
      file,
      "# Results\n\n| ID | Description | Team | Status | Owner |\n|---|---|---|---|---|\n" +
        lines,
    );
    dialog.showOpenDialog = async () => ({
      filePaths: [file],
      canceled: false,
    });
    command("open");
    await until(
      () => js("document.querySelectorAll('.preview tbody tr').length===90"),
      "Open",
    );
    await js("document.querySelector('.cm-scroller').scrollTop=600");
    await until(
      () => js("document.querySelector('.preview').scrollTop>0"),
      "editor to preview",
    );
    await js("document.querySelector('.preview').scrollTop=0");
    await until(
      () => js("document.querySelector('.cm-scroller').scrollTop<3"),
      "preview to editor",
    );
    command("pdf");
    await wait(".proof canvas");
    dialog.showSaveDialog = async () => ({
      canceled: false,
      filePath: path.join(dest, "wide.pdf"),
    });
    await click(".print footer .primary");
    await until(
      () => js('!document.querySelector(".print")'),
      "Saved wide PDF",
    );
    command("new");
    await until(
      () => js("document.querySelectorAll('.tab').length===3"),
      "New tab",
    );
    await click('button[title="Table"]');
    await wait(".preview table");
    dialog.showSaveDialog = async () => ({
      canceled: false,
      filePath: path.join(process.env.MARKODER_TEST, "created.md"),
    });
    command("save");
    await until(
      () => fs.existsSync(path.join(process.env.MARKODER_TEST, "created.md")),
      "Save",
    );
    command("history");
    await wait(".history");
    await click(".history .tinted");
    await wait(".snapshot");
    await until(
      () =>
        js(
          'document.querySelector(".bottom").innerText.includes("Draft backed up")',
        ),
      "Recovery",
    );
    await delay(550);
    const state = JSON.parse(
      fs.readFileSync(path.join(process.env.MARKODER_TEST, "session.json")),
    );
    assert.equal(state.data.docs.length, 3);
    assert.ok(state.data.docs[2].history.length);
    assert.ok(state.data.docs[0].widths[0].length === 3);
    await click(".history header button");
    await click('button[title="Quote"]');
    await until(
      () => js("!!document.querySelector('.preview blockquote')"),
      "Unsaved quote",
    );
    await delay(750);
    const reloaded = new Promise((resolve) =>
      win.webContents.once("did-finish-load", resolve),
    );
    win.webContents.reload();
    await reloaded;
    await wait(".preview blockquote");
    assert.equal(await js("document.querySelectorAll('.tab').length"), 3);
    command("commands");
    await wait(".choices button");
    await click(".commands header button");
    command("settings");
    await wait(".swatches");
    await click(".swatches button:last-child");
    await click(".settings header button");
    await wait("[data-theme=Midnight]");
    dialog.showOpenDialog = async () => ({
      filePaths: [process.env.MARKODER_TEST],
      canceled: false,
    });
    command("folder");
    await wait(".root");
    await wait('button[title="example.md"]');
    command("focus");
    await wait(".focus");
    command("focus");
    await wait("[data-mode=Split]");
    dialog.showSaveDialog = async () => ({
      filePath: path.join(process.env.MARKODER_TEST, "page.html"),
      canceled: false,
    });
    command("html");
    await until(
      () => fs.existsSync(path.join(process.env.MARKODER_TEST, "page.html")),
      "HTML",
    );
    console.log(
      "PASS column drag, restored unsaved tab, palette, theme, folder, focus and HTML",
    );
    console.log(
      "PASS editing, tabs, file I/O, snapshots, local recovery, bidirectional sync, math, Mermaid, PDF generation and preview",
    );
    app.exit(0);
  })
  .catch(async (error) => {
    console.error(error);
    if (win)
      console.log(
        await win.webContents
          .executeJavaScript("document.body.innerText.slice(-650)")
          .catch(() => ""),
      );
    app.exit(1);
  });
