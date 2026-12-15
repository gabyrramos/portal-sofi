import { sql } from "drizzle-orm";
import { integer, jsonb, numeric, pgSchema, text, timestamp, uniqueIndex, uuid } from "drizzle-orm/pg-core";
import { negocios } from "./core";

export const billing = pgSchema("billing");

export const estadoSuscripcion = billing.enum("estado_suscripcion", [
  "prueba",
  "activa",
  "vencida", // cobro fallido, en reintento
  "pausada",
  "cancelada",
]);
export const estadoCobro = billing.enum("estado_cobro", ["pendiente", "pagado", "rechazado"]);

const id = () => uuid("id").primaryKey().default(sql`gen_random_uuid()`);
const negocioId = () =>
  uuid("negocio_id").notNull().references(() => negocios.id, { onDelete: "cascade" });

export const suscripciones = billing.table("suscripciones", {
  id: id(),
  negocioId: negocioId().unique(),
  estado: estadoSuscripcion("estado").notNull().default("prueba"),
  pruebaHasta: timestamp("prueba_hasta", { withTimezone: true }),
  proximoCobro: timestamp("proximo_cobro", { withTimezone: true }),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const cobros = billing.table(
  "cobros",
  {
    id: id(),
    negocioId: negocioId(),
    suscripcionId: uuid("suscripcion_id").notNull().references(() => suscripciones.id),
    monto: numeric("monto", { precision: 10, scale: 2 }).notNull(), // S/
    estado: estadoCobro("estado").notNull().default("pendiente"),
    /** ID del evento de la pasarela. Único: el pago se registra una sola vez. */
    referenciaPasarela: text("referencia_pasarela"),
    intento: integer("intento").notNull().default(1),
    creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [uniqueIndex("cobros_ref_uq").on(t.referenciaPasarela)],
);

export const comprobantes = billing.table("comprobantes", {
  id: id(),
  negocioId: negocioId(),
  cobroId: uuid("cobro_id").notNull().references(() => cobros.id),
  tipo: text("tipo").notNull(), // boleta | factura
  serieNumero: text("serie_numero"),
  urlPdf: text("url_pdf"),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const usoMensajes = billing.table(
  "uso_mensajes",
  {
    id: id(),
    negocioId: negocioId(),
    mes: text("mes").notNull(), // 2026-12
    categoria: text("categoria").notNull(), // servicio | utilidad | marketing
    cantidad: integer("cantidad").notNull().default(0),
  },
  (t) => [uniqueIndex("uso_mensajes_uq").on(t.negocioId, t.mes, t.categoria)],
);

export const costoLlm = billing.table("costo_llm", {
  id: id(),
  negocioId: negocioId(),
  conversacionId: uuid("conversacion_id"),
  modelo: text("modelo").notNull(),
  tokensEntrada: integer("tokens_entrada").notNull().default(0),
  tokensSalida: integer("tokens_salida").notNull().default(0),
  costoUsd: numeric("costo_usd", { precision: 12, scale: 6 }).notNull().default("0"),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const plantillasMeta = billing.table("plantillas_meta", {
  id: id(),
  negocioId: negocioId(),
  nombre: text("nombre").notNull(),
  categoria: text("categoria").notNull(), // utilidad | marketing
  estado: text("estado").notNull().default("pendiente"),
  cuerpo: jsonb("cuerpo").notNull().default({}),
});
