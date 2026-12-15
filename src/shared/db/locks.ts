import { sql } from "drizzle-orm";
import type { Tx } from "./client";

/**
 * Serializa las escrituras de agenda de una misma persona dentro de la transacción.
 * Sin esto, dos reservas simultáneas de la misma hora pueden terminar en deadlock (40P01)
 * en vez de en el 23P01 limpio del EXCLUDE. Se libera solo al cerrar la transacción.
 */
export async function bloquearAgendaDe(tx: Tx, personaId: string): Promise<void> {
  await tx.execute(sql`select pg_advisory_xact_lock(hashtextextended(${"agenda:" + personaId}, 0))`);
}
