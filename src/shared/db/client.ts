import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";
import * as schema from "./schema";

function crear(url: string | undefined, nombre: string) {
  if (!url) throw new Error(`${nombre} no está definida`);
  // Pooler de Supabase en modo transacción: sin sentencias preparadas.
  return drizzle(postgres(url, { prepare: false, max: 5 }), { schema });
}

let backend: ReturnType<typeof crear> | undefined;
let admin: ReturnType<typeof crear> | undefined;

/** Rol app_backend: sin BYPASSRLS. Es el que usan portal, webhooks y tareas. */
export const dbBackend = () => (backend ??= crear(process.env.DATABASE_URL, "DATABASE_URL"));

/**
 * Rol app_admin: BYPASSRLS. Solo para barridos entre negocios y el portal G2I.
 * Importar solo desde módulos de admin (regla de ESLint).
 */
export const dbAdmin = () => (admin ??= crear(process.env.ADMIN_DATABASE_URL, "ADMIN_DATABASE_URL"));

export type Db = ReturnType<typeof crear>;
export type Tx = Parameters<Parameters<Db["transaction"]>[0]>[0];
