const { contextBridge, ipcRenderer } = require("electron");
const methods = [
  "open",
  "folder",
  "read",
  "save",
  "exportFile",
  "pdf",
  "image",
  "external",
  "restore",
  "remember",
  "updates",
  "install",
];
contextBridge.exposeInMainWorld("studio", {
  ...Object.fromEntries(
    methods.map((name) => [
      name,
      (...args) => ipcRenderer.invoke(name, ...args),
    ]),
  ),
  onUpdate: (fn) => ipcRenderer.on("status", (_, value) => fn(value)),
  onCommand: (fn) => ipcRenderer.on("command", (_, value) => fn(value)),
  finish: () => ipcRenderer.send("finish"),
  mac: process.platform === "darwin",
});
