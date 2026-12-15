import { sql } from "drizzle-orm";
import { boolean, jsonb, pgSchema, text, timestamp, uuid } from "drizzle-orm/pg-core";

export const core = pgSchema("core");

export const estadoNegocio = core.enum("estado_negocio", [
  "registrado", // cuenta creada, sin WhatsApp
  "conectado", // WhatsApp verificado
  "pausado", // interruptor "SOFI en pausa" o prueba vencida sin pago
  "baja",
]);
export const rolMiembro = core.enum("rol_miembro", [
  "dueno",
  "encargado",
  "g2i_admin",
  "g2i_soporte",
]);
export const estadoDominio = core.enum("estado_dominio", ["pendiente", "activo", "error"]);
export const estadoCanal = core.enum("estado_canal", ["pendiente", "conectado", "desconectado"]);

export const negocios = core.table("negocios", {
  id: uuid("id").primaryKey().default(sql`gen_random_uuid()`),
  /** Único e inmutable al publicar. No puede ser una palabra reservada. */
  slug: text("slug").notNull().unique(),
  nombre: text("nombre").notNull(),
  rubro: text("rubro").notNull(), // salon | estetica | dental
  estado: estadoNegocio("estado").notNull().default("registrado"),
  slugPublicado: boolean("slug_publicado").notNull().default(false),
  zonaHoraria: text("zona_horaria").notNull().default("America/Lima"),
  /** Nombre, tono y mensajes del asistente. */
  configAsistente: jsonb("config_asistente").notNull().default({}),
  /** Reglas copiadas de plantillas_rubro (derivar_sintomas, etc.). */
  reglas: jsonb("reglas").notNull().default({}),
  /** Marca del link de reservas: logo, color, portada. */
  marca: jsonb("marca").notNull().default({}),
  asistentePausado: boolean("asistente_pausado").notNull().default(false),
  linkPausado: boolean("link_pausado").notNull().default(false),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const miembros = core.table("miembros", {
  id: uuid("id").primaryKey().default(sql`gen_random_uuid()`),
  negocioId: uuid("negocio_id").notNull().references(() => negocios.id, { onDelete: "cascade" }),
  /** auth.users.id de Supabase Auth. En el MVP: un usuario, un negocio. */
  usuarioId: uuid("usuario_id").notNull().unique(),
  rol: rolMiembro("rol").notNull().default("dueno"),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const dominios = core.table("dominios", {
  id: uuid("id").primaryKey().default(sql`gen_random_uuid()`),
  negocioId: uuid("negocio_id").notNull().references(() => negocios.id, { onDelete: "cascade" }),
  host: text("host").notNull().unique(),
  estado: estadoDominio("estado").notNull().default("pendiente"),
  verificadoEn: timestamp("verificado_en", { withTimezone: true }),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const canalesWhatsapp = core.table("canales_whatsapp", {
  id: uuid("id").primaryKey().default(sql`gen_random_uuid()`),
  negocioId: uuid("negocio_id").notNull().references(() => negocios.id, { onDelete: "cascade" }),
  wabaId: text("waba_id").notNull(),
  phoneNumberId: text("phone_number_id").notNull().unique(),
  /** Referencia al secreto en Supabase Vault. El token nunca va en claro. */
  tokenSecretId: uuid("token_secret_id"),
  estado: estadoCanal("estado").notNull().default("pendiente"),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});

export const auditoriaAcceso = core.table("auditoria_acceso", {
  id: uuid("id").primaryKey().default(sql`gen_random_uuid()`),
  negocioId: uuid("negocio_id").notNull().references(() => negocios.id, { onDelete: "cascade" }),
  /** Quién de G2I abrió "Ver su portal". */
  actorId: uuid("actor_id").notNull(),
  motivo: text("motivo"),
  creadoEn: timestamp("creado_en", { withTimezone: true }).notNull().defaultNow(),
});
