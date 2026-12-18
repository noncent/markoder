const {
  app,
  BrowserWindow,
  Menu,
  dialog,
  ipcMain,
  shell,
} = require("electron");
const fs = require("node:fs/promises"),
  path = require("node:path"),
  os = require("node:os");
const { randomUUID, createHash } = require("node:crypto");
const { printOptions } = require("./printing.cjs");
const smoke = !!process.env.MARKODER_TEST && !app.isPackaged;
app.setName("Markoder 2");
app.setAppUserModelId("com.markoder.studio");
app.setPath(
  "userData",
  smoke
    ? process.env.MARKODER_TEST
    : path.join(app.getPath("appData"), "com.markoder.studio"),
);
if (!app.requestSingleInstanceLock()) {
  app.quit();
  return;
}
app.on("second-instance", () => {
  if (win) {
    if (win.isMinimized()) win.restore();
    win.show();
    win.focus();
  }
});
const storage = path.join(app.getPath("userData"), "session.json");
let win,
  workspace = null,
  quitting = false,
  writing = Promise.resolve();
const archive = new Map();
const grants = new Set(),
  extensions = ["md", "markdown", "mdown", "txt", "mdx"];
const allowed = (file) =>
  extensions.includes(path.extname(file).slice(1).toLowerCase());
const digest = (text) => createHash("sha256").update(text).digest("hex");
const status = (s) => win?.webContents.send("status", s);
function handle(name, fn) {
  ipcMain.handle(name, async (e, ...args) => {
    if (
      e.sender !== win.webContents ||
      e.senderFrame !== win.webContents.mainFrame
    )
      throw Error("Unknown window");
    return fn(...args);
  });
}
async function list(root) {
  let files = [];
  async function walk(dir, depth) {
    if (depth > 12 || files.length >= 3000) return;
    for (const item of await fs
      .readdir(dir, { withFileTypes: true })
      .catch(() => [])) {
      if (
        item.name.startsWith(".") ||
        ["node_modules", "target", "build"].includes(item.name) ||
        files.length >= 3000
      )
        continue;
      const file = path.join(dir, item.name);
      if (item.isDirectory()) await walk(file, depth + 1);
      else if (item.isFile() && allowed(file)) {
        grants.add(file);
        files.push({ path: file, name: path.relative(root, file) });
      }
    }
  }
  await walk(root, 0);
  return { root, files: files.sort((a, b) => a.name.localeCompare(b.name)) };
}
async function read(file) {
  if (!grants.has(file) || !allowed(file))
    throw Error("Open this document first.");
  const stat = await fs.lstat(file);
  if (!stat.isFile() || stat.size > 20 * 1024 * 1024)
    throw Error("Select a text file under 20 MB.");
  const text = await fs.readFile(file, "utf8");
  if (text.includes("\uFFFD") || text.includes("\0"))
    throw Error("Use UTF-8 text for this document.");
  return {
    path: file,
    name: path.basename(file),
    text,
    version: digest(text),
    ...archive.get(file),
  };
}
async function atomic(file, data) {
  const tmp = path.join(path.dirname(file), ".markoder-" + randomUUID());
  try {
    const mode = (await fs.stat(file).catch(() => null))?.mode ?? 0o600;
    await fs.writeFile(tmp, data, { flag: "wx", mode });
    await fs.rename(tmp, file);
  } finally {
    await fs.rm(tmp, { force: true });
  }
}
handle("folder", async () => {
  const r = await dialog.showOpenDialog(win, { properties: ["openDirectory"] });
  if (r.canceled) return;
  workspace = r.filePaths[0];
  return list(workspace);
});
handle("read", read);
handle("open", async () => {
  const r = await dialog.showOpenDialog(win, {
    properties: ["openFile", "multiSelections"],
    filters: [{ name: "Markdown and text", extensions }],
  });
  return Promise.all(
    r.filePaths.map((file) => {
      grants.add(file);
      return read(file);
    }),
  );
});
handle("save", async ({ file, name, text, version }) => {
  if (file) {
    if (!grants.has(file) || !allowed(file))
      throw Error("Use Save As to grant access.");
    const current = await read(file).catch(() => null);
    if (!current || current.version !== version)
      throw Error(
        "File changed on disk or moved. Use Save As to preserve your edits.",
      );
  } else {
    const r = await dialog.showSaveDialog(win, {
      defaultPath: path.basename(name),
      filters: [{ name: "Markdown", extensions }],
    });
    if (r.canceled) return;
    file = r.filePath;
    if (!allowed(file)) throw Error("Choose a Markdown or text extension.");
  }
  await atomic(file, text);
  grants.add(file);
  return { name: path.basename(file), path: file, version: digest(text) };
});
handle("exportFile", async (name, format, bytes) => {
  if (!["pdf", "html"].includes(format)) throw Error("Invalid format");
  const r = await dialog.showSaveDialog(win, {
    defaultPath: path.basename(name, path.extname(name)) + "." + format,
    filters: [{ name: format.toUpperCase(), extensions: [format] }],
  });
  if (r.canceled) return false;
  if (!r.filePath.toLowerCase().endsWith("." + format))
    throw Error("Use the selected file type.");
  await atomic(r.filePath, bytes);
  return true;
});
handle("image", async (file, rel) => {
  if (!grants.has(file) || path.isAbsolute(rel)) return;
  const root = await fs.realpath(
    workspace && file.startsWith(workspace + path.sep)
      ? workspace
      : path.dirname(file),
  );
  const target = await fs.realpath(path.resolve(path.dirname(file), rel));
  const ext = path.extname(target).slice(1).toLowerCase();
  if (
    !target.startsWith(root + path.sep) ||
    !["png", "jpeg", "jpg", "gif", "webp", "avif"].includes(ext) ||
    (await fs.stat(target)).size > 12e6
  )
    return;
  return (
    "data:image/" +
    ext.replace("jpg", "jpeg") +
    ";base64," +
    (await fs.readFile(target)).toString("base64")
  );
});
handle("external", async (url) => {
  if (/^https?:$/.test(new URL(url).protocol)) await shell.openExternal(url);
});
handle("remember", (data) => {
  for (const d of data.docs)
    if (grants.has(d.path)) {
      archive.delete(d.path);
      archive.set(d.path, { history: d.history, widths: d.widths });
    }
  while (archive.size > 30) archive.delete(archive.keys().next().value);
  const state = JSON.stringify({
    data,
    workspace,
    archive: [...archive].filter(
      ([file]) => !data.docs.some((d) => d.path === file),
    ),
    paths: data.docs.map((d) => d.path).filter((p) => grants.has(p)),
  });
  writing = writing.catch(() => {}).then(() => atomic(storage, state));
  return writing;
});
handle("restore", async () => {
  const saved = await fs
    .readFile(storage, "utf8")
    .then(JSON.parse)
    .catch((err) => {
      if (err.code === "ENOENT") return null;
      throw err;
    });
  if (!saved) return null;
  saved.paths.forEach((p) => grants.add(p));
  for (const [file, record] of saved.archive ?? []) archive.set(file, record);
  for (const d of saved.data.docs) {
    if (!grants.has(d.path)) continue;
    archive.set(d.path, { history: d.history, widths: d.widths });
    if (d.text === d.saved) {
      const disk = await read(d.path).catch(() => null);
      if (disk) Object.assign(d, disk, { saved: disk.text });
    }
  }
  workspace = saved.workspace;
  return { data: saved.data, folder: workspace ? await list(workspace) : null };
});
handle("pdf", async (html, settings) => {
  const opts = printOptions(settings);
  const tmp = await fs.mkdtemp(path.join(os.tmpdir(), "markoder-"));
  const page = new BrowserWindow({
    show: false,
    webPreferences: {
      sandbox: true,
      contextIsolation: true,
      nodeIntegration: false,
      backgroundThrottling: false,
    },
  });
  try {
    const file = path.join(tmp, "paper.html");
    await fs.writeFile(file, html);
    page.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
    await page.loadFile(file);
    await page.webContents.executeJavaScript(
      "document.fonts.ready.then(()=>true)",
    );
    return await page.webContents.printToPDF(opts);
  } finally {
    page.destroy();
    await fs.rm(tmp, { recursive: true, force: true });
  }
});
let updater,
  downloaded = false,
  timer;
handle("updates", async (enabled) => {
  clearInterval(timer);
  if (!enabled) return "Automatic checks off";
  if (!app.isPackaged) return "Available in packaged releases";
  if (!updater) {
    updater = require("electron-updater").autoUpdater;
    updater.autoDownload = true;
    updater.autoInstallOnAppQuit = false;
    updater.on("error", () => status("Update feed unavailable"));
    updater.on("update-available", () => status("Downloading update…"));
    updater.on("update-not-available", () => status("Up to date"));
    updater.on("update-downloaded", () => {
      downloaded = true;
      status("Restart to update");
    });
  }
  const check = () =>
    updater.checkForUpdates().catch(() => status("Update feed unavailable"));
  timer = setInterval(check, 86400000);
  check();
  return "Checking for updates…";
});
handle("install", async () => {
  if (downloaded) {
    await writing;
    quitting = true;
    updater.quitAndInstall();
  }
});
app.whenReady().then(() => {
  win = new BrowserWindow({
    width: 1460,
    height: 940,
    minWidth: 920,
    minHeight: 640,
    show: false,
    title: "Markoder 2",
    backgroundColor: "#f6f7f7",
    icon: path.join(__dirname, "../assets/icon.png"),
    webPreferences: {
      preload: path.join(__dirname, "preload.cjs"),
      sandbox: true,
      contextIsolation: true,
      nodeIntegration: false,
    },
  });
  win.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
  win.webContents.on("will-navigate", (e) => e.preventDefault());
  win.webContents.session.setPermissionRequestHandler((_wc, _perm, cb) =>
    cb(false),
  );
  const item = (label, accelerator, id) => ({
    label,
    accelerator,
    click: () => win.webContents.send("command", id),
  });
  Menu.setApplicationMenu(
    Menu.buildFromTemplate([
      ...(process.platform === "darwin" ? [{ role: "appMenu" }] : []),
      {
        label: "File",
        submenu: [
          item("New tab", "CmdOrCtrl+N", "new"),
          item("Open…", "CmdOrCtrl+O", "open"),
          item("Open folder…", "CmdOrCtrl+Shift+O", "folder"),
          item("Save", "CmdOrCtrl+S", "save"),
          item("Save As…", "CmdOrCtrl+Shift+S", "as"),
          item("Page setup and PDF", "CmdOrCtrl+Shift+E", "pdf"),
          item("Close tab", "CmdOrCtrl+W", "close"),
          { role: "quit" },
        ],
      },
      { role: "editMenu" },
      {
        label: "View",
        submenu: [
          item("Commands", "CmdOrCtrl+Shift+P", "commands"),
          item("Focus", "CmdOrCtrl+Shift+F", "focus"),
          { role: "resetZoom" },
          { role: "zoomIn" },
          { role: "zoomOut" },
          { role: "togglefullscreen" },
        ],
      },
    ]),
  );
  win.on("close", (e) => {
    if (!quitting && !win.webContents.isCrashed()) {
      e.preventDefault();
      win.webContents.send("command", "quit");
    }
  });
  ipcMain.on("finish", (e) => {
    if (e.sender === win.webContents) {
      quitting = true;
      app.quit();
    }
  });
  win.once("ready-to-show", () => {
    if (!smoke) win.show();
  });
  win.loadFile(path.join(__dirname, "../out/index.html"));
});
app.on("window-all-closed", () => app.quit());
