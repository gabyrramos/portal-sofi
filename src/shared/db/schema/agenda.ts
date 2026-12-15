import { sql } from "drizzle-orm";
import { boolean, date, integer, numeric, pgSchema, smallint, text, time, timestamp, uuid } from "drizzle-orm/pg-core";
import { servicios } from "./catalogo";
import { negocios } from "./core";

export const agenda = pgSchema("agenda");

/** 'apartada' = hora retenida mientras el cliente confirma (vence en 15 min). */
export const estadoCita = agenda.enum("estado_cita", [
  "apartada",
  "confirmada",
  "cancelada",
  "vencida",
  "completada",
  "no_asistio",
]);

const id = () => uuid("id").primaryKey().default(sql`gen_random_uuid()`);
const negocioId = () =>
  uuid("negocio_id").notNull().references(() => negocios.id, { onDelete: "cascade" });

export const personas = agenda.table("personas", {
  id: id(),
  negocioId: negocioId(),
  nombre: text("nombre").notNull(),
  activo: boolean("activo").notNull().default(true),
});

export const horarios = agenda.table("horarios", {
  id: id(),
  negocioId: negocioId(),
  personaId: uuid("persona_id").notNull().references(() => personas.id, { onDelete: "cascade" }),
  diaSemana: smallint("dia_semana").notNull(), // 0 = domingo … 6 = sábado
  desde: time("desde").notNull(), // hora local del negocio
  hasta: time("hasta").notNull(),
});

export const feriados = agenda.table("feriados", {
  id: id(),
  negocioId: negocioId(),
  fecha: date("fecha").notNull(),
  motivo: text("motivo"),
});

export const bloqueos = agenda.table("bloqueos", {
  id: id(),
  negocioId: negocioId(),
  personaId: uuid("persona_id").references(() => personas.id, { onDelete: "cascade" }),
  inicio: timestamp("inicio", { withTimezone: true }).notNull(),
  fin: timestamp("fin", { withTimezone: true }).notNull(),
  motivo: text("motivo"),
});

export const citas = agenda.table("citas", {
  id: id(),
  negocioId: negocioId(),
  personaId: uuid("persona_id").notNull().references(() => personas.id),
  clienteId: uuid("cliente_id").notNull(), // FK a chat.clientes (ver SQL propio)
  inicio: timestamp("inicio", { withTimezone: true }).notNull(),
  fin: timestamp("fin", { withTimezone: true }).notNull(),
  estado: estadoCita("estado").notNull().default("apartada"),
  /** Solo para 'apartada'. Inngest la pasa a 'vencida' al llegar esta hora. */
  apartadaHasta: timestamp("apartada_hasta", { withTimezone: true }),
  origen: text("origen").notNull().default("whatsapp"), // whatsapp | link | portal
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const citaServicios = agenda.table("cita_servicios", {
  id: id(),
  negocioId: negocioId(),
  citaId: uuid("cita_id").notNull().references(() => citas.id, { onDelete: "cascade" }),
  servicioId: uuid("servicio_id").notNull().references(() => servicios.id),
  duracionMin: integer("duracion_min").notNull(),
  /** Precio vigente al reservar (la oferta puede vencer después). */
  precio: numeric("precio", { precision: 10, scale: 2 }),
});
