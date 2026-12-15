import { randomUUID } from "node:crypto";
import postgres from "postgres";

const base = process.env.DATABASE_URL ?? "postgres://app_backend:app_backend@localhost:54322/sofi_dev";
const admin = process.env.ADMIN_DATABASE_URL ?? "postgres://app_admin:app_admin@localhost:54322/sofi_dev";
process.env.DATABASE_URL = base;
process.env.ADMIN_DATABASE_URL = admin;

/** Conexión con BYPASSRLS, solo para preparar datos de prueba. */
export const sqlAdmin = postgres(admin, { max: 2 });

export async function crearNegocio(prefijo = "t") {
  const slug = `${prefijo}-${randomUUID().slice(0, 8)}`;
  const [n] = await sqlAdmin`insert into core.negocios (slug, nombre, rubro) values (${slug}, ${slug}, 'salon') returning id`;
  const [p] = await sqlAdmin`insert into agenda.personas (negocio_id, nombre) values (${n.id}, 'Ana') returning id`;
  const [c] = await sqlAdmin`insert into chat.clientes (negocio_id, telefono) values (${n.id}, ${"+51" + Math.floor(Math.random() * 1e9)}) returning id`;
  return { id: n.id as string, slug, personaId: p.id as string, clienteId: c.id as string };
}
