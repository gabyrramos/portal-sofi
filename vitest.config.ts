import { defineConfig } from "vitest/config";
import path from "node:path";

export default defineConfig({
  resolve: { alias: { "@": path.resolve(__dirname, "src") } },
  test: {
    include: ["src/**/*.test.ts", "tests/**/*.test.ts"],
    // Los tests de integración comparten una base: se corren en serie.
    fileParallelism: false,
    testTimeout: 20000,
  },
});
