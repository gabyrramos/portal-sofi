import { sql } from "drizzle-orm";
import { boolean, integer, jsonb, numeric, pgSchema, text, uniqueIndex, uuid } from "drizzle-orm/pg-core";
import { tstzrange } from "./_tipos";
import { negocios } from "./core";

export const catalogo = pgSchema("catalogo");

export const precioTipo = catalogo.enum("precio_tipo", ["fijo", "desde", "segun_evaluacion"]);

const id = () => uuid("id").primaryKey().default(sql`gen_random_uuid()`);
const negocioId = () =>
  uuid("negocio_id").notNull().references(() => negocios.id, { onDelete: "cascade" });

// ---- Globales de G2I (sin negocio_id, sin RLS, solo lectura para el backend) ----
export const rubros = catalogo.table("rubros", {
  codigo: text("codigo").primaryKey(), // salon | estetica | dental
  nombre: text("nombre").notNull(),
});

export const plantillasRubro = catalogo.table("plantillas_rubro", {
  id: id(),
  rubro: text("rubro").notNull().references(() => rubros.codigo),
  servicios: jsonb("servicios").notNull().default([]),
  preguntasFrecuentes: jsonb("preguntas_frecuentes").notNull().default([]),
  reglas: jsonb("reglas").notNull().default({}),
});

// ---- Por negocio ----
export const categorias = catalogo.table("categorias", {
  id: id(),
  negocioId: negocioId(),
  nombre: text("nombre").notNull(),
  orden: integer("orden").notNull().default(0),
});

export const servicios = catalogo.table("servicios", {
  id: id(),
  negocioId: negocioId(),
  categoriaId: uuid("categoria_id").references(() => categorias.id, { onDelete: "set null" }),
  nombre: text("nombre").notNull(),
  nombrePanel: text("nombre_panel"), // genérico en rubros de salud
  duracionMin: integer("duracion_min").notNull(),
  precioTipo: precioTipo("precio_tipo").notNull().default("desde"),
  precio: numeric("precio", { precision: 10, scale: 2 }), // nulo si es según evaluación
  requiereEvaluacion: boolean("requiere_evaluacion").notNull().default(false),
  indicacionesPrevias: text("indicaciones_previas"),
  visibleEnLink: boolean("visible_en_link").notNull().default(true),
  activo: boolean("activo").notNull().default(true),
});

export const personaServicio = catalogo.table(
  "persona_servicio",
  {
    id: id(),
    negocioId: negocioId(),
    personaId: uuid("persona_id").notNull(), // FK a agenda.personas (ver SQL propio)
    servicioId: uuid("servicio_id").notNull().references(() => servicios.id, { onDelete: "cascade" }),
  },
  (t) => [uniqueIndex("persona_servicio_uq").on(t.personaId, t.servicioId)],
);

export const servicioCombinable = catalogo.table(
  "servicio_combinable",
  {
    id: id(),
    negocioId: negocioId(),
    servicioId: uuid("servicio_id").notNull().references(() => servicios.id, { onDelete: "cascade" }),
    conServicioId: uuid("con_servicio_id").notNull().references(() => servicios.id, { onDelete: "cascade" }),
  },
  (t) => [uniqueIndex("servicio_combinable_uq").on(t.servicioId, t.conServicioId)],
);

export const ofertas = catalogo.table("ofertas", {
  id: id(),
  negocioId: negocioId(),
  servicioId: uuid("servicio_id").notNull().references(() => servicios.id, { onDelete: "cascade" }),
  precioOferta: numeric("precio_oferta", { precision: 10, scale: 2 }).notNull(),
  /** Vencida: el agente no la ofrece ni la extiende. */
  vigente: tstzrange("vigente").notNull(),
});

export const baseConocimiento = catalogo.table("base_conocimiento", {
  id: id(),
  negocioId: negocioId(),
  tema: text("tema").notNull(), // direccion | pagos | estacionamiento | faq
  pregunta: text("pregunta"),
  respuesta: text("respuesta").notNull(),
});

/** Previsto para v2 (venta de productos físicos). No se usa en el MVP. */
export const productos = catalogo.table("productos", {
  id: id(),
  negocioId: negocioId(),
  nombre: text("nombre").notNull(),
  precio: numeric("precio", { precision: 10, scale: 2 }),
  activo: boolean("activo").notNull().default(false),
});
