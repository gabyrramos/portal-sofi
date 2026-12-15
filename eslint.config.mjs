import { defineConfig, globalIgnores } from "eslint/config";
import nextVitals from "eslint-config-next/core-web-vitals";
import nextTs from "eslint-config-next/typescript";

const sinSqlCrudo = {
  selector: "CallExpression[callee.object.name='sql'][callee.property.name='raw']",
  message: "Prohibido sql.raw: usa consultas parametrizadas (arquitectura técnica, sección 5).",
};

const eslintConfig = defineConfig([
  ...nextVitals,
  ...nextTs,

  // Regla global: nada de SQL armado con texto.
  { rules: { "no-restricted-syntax": ["error", sinSqlCrudo] } },

  // Un módulo solo importa el index.ts de otro (dentro del mismo módulo se usan rutas relativas).
  {
    files: ["src/**/*.{ts,tsx}"],
    rules: {
      "no-restricted-imports": ["error", {
        patterns: [{
          group: ["@/modules/*/*", "@/modules/*/*/**"],
          message: "Importa solo el index.ts del módulo: '@/modules/<modulo>'.",
        }],
      }],
    },
  },

  // Services: casos de uso. No tocan el ORM ni la conexión; usan repositories dentro de withTenant.
  {
    files: ["src/modules/*/service/**/*.ts"],
    rules: {
      "no-restricted-imports": ["error", {
        paths: [
          { name: "drizzle-orm", message: "Un service no importa el ORM: usa un repository." },
          { name: "drizzle-orm/pg-core", message: "Un service no importa el ORM: usa un repository." },
          { name: "@/shared/db/client", message: "Un service no importa db: usa withTenant y un repository." },
        ],
        patterns: [
          { group: ["@/shared/db/schema", "@/shared/db/schema/*"], message: "Un service no conoce las tablas." },
          { group: ["@/modules/*/*", "@/modules/*/*/**"], message: "Importa solo el index.ts del módulo." },
        ],
      }],
    },
  },

  // Controllers y herramientas del agente: llaman services, nunca repositories ni la base.
  {
    files: ["src/modules/*/controller/**/*.ts", "src/app/**/*.{ts,tsx}", "src/modules/agente/**/*.ts"],
    ignores: ["src/modules/agente/repository/**", "src/modules/agente/service/**"],
    rules: {
      "no-restricted-imports": ["error", {
        paths: [
          { name: "drizzle-orm", message: "Un controller no consulta la base." },
          { name: "@/shared/db/client", message: "Un controller no consulta la base." },
        ],
        patterns: [
          { group: ["**/repository", "**/repository/**"], message: "Un controller no llama repositories: usa un service." },
          { group: ["@/shared/db/schema", "@/shared/db/schema/*"], message: "Un controller no conoce las tablas." },
          { group: ["@/modules/*/*", "@/modules/*/*/**"], message: "Importa solo el index.ts del módulo." },
        ],
      }],
    },
  },

  // El dominio es puro: sin base, sin red.
  {
    files: ["src/modules/*/domain/**/*.ts"],
    rules: {
      "no-restricted-imports": ["error", {
        patterns: [{ group: ["drizzle-orm*", "postgres", "@/shared/db/*", "**/repository/**", "**/adapters/**"],
          message: "El dominio son funciones puras: no toca la base ni la red." }],
      }],
    },
  },

  // dbAdmin (BYPASSRLS) solo en barridos y en el portal G2I.
  {
    files: ["src/**/*.{ts,tsx}"],
    ignores: ["src/shared/**", "src/admin/**", "src/jobs/**"],
    rules: {
      "no-restricted-syntax": ["error", sinSqlCrudo, {
        selector: "ImportSpecifier[imported.name='dbAdmin']",
        message: "dbAdmin se salta RLS: solo para src/admin y src/jobs.",
      }],
    },
  },

  globalIgnores([".next/**", "out/**", "build/**", "next-env.d.ts"]),
]);

export default eslintConfig;
