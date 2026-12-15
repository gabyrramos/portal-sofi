import { afterAll, describe, expect, it } from "vitest";
import { sql } from "drizzle-orm";
import { bloquearAgendaDe } from "@/shared/db/locks";
import { withTenant } from "@/shared/db/with-tenant";
import { crearNegocio, sqlAdmin } from "./helpers";

const actor = { tipo: "sistema", tarea: "test" } as const;
afterAll(() => sqlAdmin.end());

const reservar = (n: { id: string; personaId: string; clienteId: string }, ini: string, fin: string, estado = "confirmada") =>
  withTenant({ negocioId: n.id, actor }, async (tx) => {
    await bloquearAgendaDe(tx, n.personaId);
    return tx.execute(sql`insert into agenda.citas (negocio_id, persona_id, cliente_id, inicio, fin, estado)
                          values (${n.id}, ${n.personaId}, ${n.clienteId}, ${ini}, ${fin}, ${estado})`);
  });

describe("anti doble reserva (EXCLUDE)", () => {
  it("dos reservas simultáneas de la misma hora: una gana y la otra recibe 23P01", async () => {
    const n = await crearNegocio("d");
    const res = await Promise.allSettled([
      reservar(n, "2027-01-04T15:00:00Z", "2027-01-04T16:00:00Z"),
      reservar(n, "2027-01-04T15:00:00Z", "2027-01-04T16:00:00Z"),
    ]);
    expect(res.filter((r) => r.status === "fulfilled")).toHaveLength(1);
    const fallo = res.find((r) => r.status === "rejected") as PromiseRejectedResult;
    expect((fallo.reason.cause ?? fallo.reason).code).toBe("23P01");
  });

  it("citas pegadas (fin = inicio siguiente) no chocan", async () => {
    const n = await crearNegocio("d");
    await reservar(n, "2027-01-05T15:00:00Z", "2027-01-05T16:00:00Z");
    await expect(reservar(n, "2027-01-05T16:00:00Z", "2027-01-05T17:00:00Z")).resolves.toBeDefined();
  });

  it("una cita cancelada libera la hora", async () => {
    const n = await crearNegocio("d");
    await reservar(n, "2027-01-06T15:00:00Z", "2027-01-06T16:00:00Z", "cancelada");
    await expect(reservar(n, "2027-01-06T15:00:00Z", "2027-01-06T16:00:00Z")).resolves.toBeDefined();
  });

  it("una hora apartada también bloquea", async () => {
    const n = await crearNegocio("d");
    await reservar(n, "2027-01-07T15:00:00Z", "2027-01-07T16:00:00Z", "apartada");
    await expect(reservar(n, "2027-01-07T15:30:00Z", "2027-01-07T16:30:00Z")).rejects.toThrow();
  });
});
