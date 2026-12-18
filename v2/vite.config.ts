import { defineConfig } from "vite";
export default defineConfig({
  base: "./",
  build: {
    outDir: "out",
    target: "es2022",
    assetsInlineLimit: 80000,
    chunkSizeWarningLimit: 1800,
  },
});
