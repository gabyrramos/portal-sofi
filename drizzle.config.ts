import { defineConfig } from "drizzle-kit";

export default defineConfig({
  dialect: "postgresql",
  schema: "./src/shared/db/schema/index.ts",
  out: "./drizzle",
  schemaFilter: ["core", "agenda", "catalogo", "chat", "billing"],
  // Las migraciones corren con un rol dueño del esquema, nunca con app_backend.
  dbCredentials: { url: process.env.MIGRATION_DATABASE_URL ?? "" },
});
