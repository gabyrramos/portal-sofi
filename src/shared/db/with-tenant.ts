import { sql } from "drizzle-orm";
import type { Ctx } from "../ctx";
import { dbBackend, type Tx } from "./client";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Abre una transacción con app.negocio_id fijado (local a la transacción).
 * La política RLS lee ese valor: sin él, no se ve ninguna fila.
 */
export async function withTenant<T>(ctx: Ctx, fn: (tx: Tx) => Promise<T>): Promise<T> {
  if (!UUID.test(ctx.negocioId)) throw new Error("negocioId inválido");
  return dbBackend().transaction(async (tx) => {
    await tx.execute(sql`select set_config('app.negocio_id', ${ctx.negocioId}, true)`);
    return fn(tx);
  });
}
