import { sql } from "drizzle-orm";
import { boolean, integer, jsonb, pgSchema, text, timestamp, uniqueIndex, uuid } from "drizzle-orm/pg-core";
import { negocios } from "./core";

export const chat = pgSchema("chat");

export const atiende = chat.enum("atiende", ["sofi", "persona"]);
export const direccion = chat.enum("direccion", ["entrante", "saliente"]);
export const autorMensaje = chat.enum("autor_mensaje", ["cliente", "sofi", "persona", "sistema"]);

const id = () => uuid("id").primaryKey().default(sql`gen_random_uuid()`);
const negocioId = () =>
  uuid("negocio_id").notNull().references(() => negocios.id, { onDelete: "cascade" });

/** El cliente es la entidad central (base del ARM futuro). */
export const clientes = chat.table(
  "clientes",
  {
    id: id(),
    negocioId: negocioId(),
    telefono: text("telefono").notNull(), // E.164
    nombre: text("nombre"), // es el único dato personal que se pide
    creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [uniqueIndex("clientes_negocio_telefono_uq").on(t.negocioId, t.telefono)],
);

export const eventosCliente = chat.table("eventos_cliente", {
  id: id(),
  negocioId: negocioId(),
  clienteId: uuid("cliente_id").notNull().references(() => clientes.id, { onDelete: "cascade" }),
  tipo: text("tipo").notNull(), // cita_creada, cita_cancelada, derivado, …
  datos: jsonb("datos").notNull().default({}),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const conversaciones = chat.table("conversaciones", {
  id: id(),
  negocioId: negocioId(),
  clienteId: uuid("cliente_id").notNull().references(() => clientes.id, { onDelete: "cascade" }),
  atiende: atiende("atiende").notNull().default("sofi"),
  necesitaPersona: boolean("necesita_persona").notNull().default(false),
  intentosFallidos: integer("intentos_fallidos").notNull().default(0),
  ultimoMensajeEn: timestamp("ultimo_mensaje_en", { withTimezone: true }),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const mensajes = chat.table(
  "mensajes",
  {
    id: id(),
    negocioId: negocioId(),
    conversacionId: uuid("conversacion_id").notNull().references(() => conversaciones.id, { onDelete: "cascade" }),
    /** ID de Meta. Único por negocio: deduplica reintentos del webhook. */
    wamid: text("wamid"),
    direccion: direccion("direccion").notNull(),
    autor: autorMensaje("autor").notNull(),
    contenido: text("contenido"),
    creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [uniqueIndex("mensajes_negocio_wamid_uq").on(t.negocioId, t.wamid)],
);

export const accionesAgente = chat.table("acciones_agente", {
  id: id(),
  negocioId: negocioId(),
  conversacionId: uuid("conversacion_id").notNull().references(() => conversaciones.id, { onDelete: "cascade" }),
  herramienta: text("herramienta").notNull(),
  entrada: jsonb("entrada").notNull().default({}),
  resultado: jsonb("resultado"),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const consentimientos = chat.table("consentimientos", {
  id: id(),
  negocioId: negocioId(),
  clienteId: uuid("cliente_id").notNull().references(() => clientes.id, { onDelete: "cascade" }),
  tipo: text("tipo").notNull(), // tratamiento_datos, recordatorios, marketing
  otorgado: boolean("otorgado").notNull(),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});
