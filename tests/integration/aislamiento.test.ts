import { afterAll, describe, expect, it } from "vitest";
import postgres from "postgres";
import { sql } from "drizzle-orm";
import { withTenant } from "@/shared/db/with-tenant";
import { crearNegocio, sqlAdmin } from "./helpers";

const actor = { tipo: "sistema", tarea: "test" } as const;
afterAll(() => sqlAdmin.end());

describe("aislamiento por negocio (RLS)", () => {
  it("un negocio no ve los datos de otro", async () => {
    const a = await crearNegocio("a");
    const b = await crearNegocio("b");

    const vistoPorA = await withTenant({ negocioId: a.id, actor }, (tx) =>
      tx.execute(sql`select id, negocio_id from agenda.personas`),
    );
    expect(vistoPorA.map((r) => r.negocio_id)).toEqual(expect.arrayContaining([a.id]));
    expect(vistoPorA.some((r) => r.negocio_id === b.id)).toBe(false);

    const negociosVistos = await withTenant({ negocioId: a.id, actor }, (tx) => tx.execute(sql`select id from core.negocios`));
    expect(negociosVistos.map((r) => r.id)).toEqual([a.id]);
  });

  it("no puede insertar filas con el negocio_id de otro", async () => {
    const a = await crearNegocio("a");
    const b = await crearNegocio("b");
    await expect(
      withTenant({ negocioId: a.id, actor }, (tx) =>
        tx.execute(sql`insert into agenda.personas (negocio_id, nombre) values (${b.id}, 'intruso')`),
      ),
    ).rejects.toThrow();
  });

  it("sin negocio fijado no se ve ninguna fila", async () => {
    await crearNegocio("c");
    const sinCtx = postgres(process.env.DATABASE_URL!, { max: 1 });
    const filas = await sinCtx`select id from core.negocios`;
    expect(filas).toHaveLength(0);
    await sinCtx.end();
  });

  it("app_backend no se salta RLS", async () => {
    const [r] = await sqlAdmin`select rolbypassrls from pg_roles where rolname = 'app_backend'`;
    expect(r.rolbypassrls).toBe(false);
  });

  it("anon y authenticated no pueden leer ninguna tabla de la app", async () => {
    const tablas = await sqlAdmin`
      select table_schema, table_name from information_schema.tables
      where table_schema in ('core','agenda','catalogo','chat','billing') and table_type = 'BASE TABLE'`;
    for (const rol of ["anon", "authenticated"]) {
      for (const t of tablas) {
        const [r] = await sqlAdmin`select has_table_privilege(${rol}, ${t.table_schema + "." + t.table_name}, 'select') as ok`;
        expect(r.ok, `${rol} no debería leer ${t.table_schema}.${t.table_name}`).toBe(false);
      }
    }
  });

  it("toda tabla con negocio_id tiene RLS activa y forzada", async () => {
    const sinRls = await sqlAdmin`
      select c.table_schema, c.table_name from information_schema.columns c
      join pg_class k on k.oid = (c.table_schema || '.' || c.table_name)::regclass
      where c.table_schema in ('core','agenda','catalogo','chat','billing') and c.column_name = 'negocio_id'
        and not (k.relrowsecurity and k.relforcerowsecurity)`;
    expect(sinRls).toEqual([]);
  });
});

describe("resolución del negocio antes de conocerlo", () => {
  it("encuentra por slug, host y phone_number_id sin leer las tablas", async () => {
    const a = await crearNegocio("r");
    await sqlAdmin`update core.negocios set estado = 'conectado' where id = ${a.id}`;
    const host = `${a.slug}.ejemplo.com`;
    await sqlAdmin`insert into core.dominios (negocio_id, host, estado) values (${a.id}, ${host}, 'activo')`;
    const phone = "pn-" + a.slug;
    await sqlAdmin`insert into core.canales_whatsapp (negocio_id, waba_id, phone_number_id) values (${a.id}, 'w1', ${phone})`;

    const be = postgres(process.env.DATABASE_URL!, { max: 1 });
    expect((await be`select id from core.negocio_por_slug(${a.slug})`)[0]?.id).toBe(a.id);
    expect((await be`select id from core.negocio_por_host(${host})`)[0]?.id).toBe(a.id);
    expect((await be`select id from core.negocio_por_phone_number_id(${phone})`)[0]?.id).toBe(a.id);
    expect(await be`select id from core.negocio_por_slug('no-existe')`).toHaveLength(0);
    await be.end();
  });
});
