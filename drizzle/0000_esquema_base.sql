CREATE SCHEMA "core";
--> statement-breakpoint
CREATE SCHEMA "agenda";
--> statement-breakpoint
CREATE SCHEMA "catalogo";
--> statement-breakpoint
CREATE SCHEMA "chat";
--> statement-breakpoint
CREATE SCHEMA "billing";
--> statement-breakpoint
CREATE TYPE "core"."estado_canal" AS ENUM('pendiente', 'conectado', 'desconectado');--> statement-breakpoint
CREATE TYPE "core"."estado_dominio" AS ENUM('pendiente', 'activo', 'error');--> statement-breakpoint
CREATE TYPE "core"."estado_negocio" AS ENUM('registrado', 'conectado', 'pausado', 'baja');--> statement-breakpoint
CREATE TYPE "core"."rol_miembro" AS ENUM('dueno', 'encargado', 'g2i_admin', 'g2i_soporte');--> statement-breakpoint
CREATE TYPE "agenda"."estado_cita" AS ENUM('apartada', 'confirmada', 'cancelada', 'vencida', 'completada', 'no_asistio');--> statement-breakpoint
CREATE TYPE "catalogo"."precio_tipo" AS ENUM('fijo', 'desde', 'segun_evaluacion');--> statement-breakpoint
CREATE TYPE "chat"."atiende" AS ENUM('sofi', 'persona');--> statement-breakpoint
CREATE TYPE "chat"."autor_mensaje" AS ENUM('cliente', 'sofi', 'persona', 'sistema');--> statement-breakpoint
CREATE TYPE "chat"."direccion" AS ENUM('entrante', 'saliente');--> statement-breakpoint
CREATE TYPE "billing"."estado_cobro" AS ENUM('pendiente', 'pagado', 'rechazado');--> statement-breakpoint
CREATE TYPE "billing"."estado_suscripcion" AS ENUM('prueba', 'activa', 'vencida', 'pausada', 'cancelada');--> statement-breakpoint
CREATE TABLE "core"."auditoria_acceso" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"actor_id" uuid NOT NULL,
	"motivo" text,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "core"."canales_whatsapp" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"waba_id" text NOT NULL,
	"phone_number_id" text NOT NULL,
	"token_secret_id" uuid,
	"estado" "core"."estado_canal" DEFAULT 'pendiente' NOT NULL,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "canales_whatsapp_phone_number_id_unique" UNIQUE("phone_number_id")
);
--> statement-breakpoint
CREATE TABLE "core"."dominios" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"host" text NOT NULL,
	"estado" "core"."estado_dominio" DEFAULT 'pendiente' NOT NULL,
	"verificado_en" timestamp with time zone,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "dominios_host_unique" UNIQUE("host")
);
--> statement-breakpoint
CREATE TABLE "core"."miembros" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"usuario_id" uuid NOT NULL,
	"rol" "core"."rol_miembro" DEFAULT 'dueno' NOT NULL,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "miembros_usuario_id_unique" UNIQUE("usuario_id")
);
--> statement-breakpoint
CREATE TABLE "core"."negocios" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"slug" text NOT NULL,
	"nombre" text NOT NULL,
	"rubro" text NOT NULL,
	"estado" "core"."estado_negocio" DEFAULT 'registrado' NOT NULL,
	"slug_publicado" boolean DEFAULT false NOT NULL,
	"zona_horaria" text DEFAULT 'America/Lima' NOT NULL,
	"config_asistente" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"reglas" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"marca" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"asistente_pausado" boolean DEFAULT false NOT NULL,
	"link_pausado" boolean DEFAULT false NOT NULL,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "negocios_slug_unique" UNIQUE("slug")
);
--> statement-breakpoint
CREATE TABLE "agenda"."bloqueos" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"persona_id" uuid,
	"inicio" timestamp with time zone NOT NULL,
	"fin" timestamp with time zone NOT NULL,
	"motivo" text
);
--> statement-breakpoint
CREATE TABLE "agenda"."cita_servicios" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"cita_id" uuid NOT NULL,
	"servicio_id" uuid NOT NULL,
	"duracion_min" integer NOT NULL,
	"precio" numeric(10, 2)
);
--> statement-breakpoint
CREATE TABLE "agenda"."citas" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"persona_id" uuid NOT NULL,
	"cliente_id" uuid NOT NULL,
	"inicio" timestamp with time zone NOT NULL,
	"fin" timestamp with time zone NOT NULL,
	"estado" "agenda"."estado_cita" DEFAULT 'apartada' NOT NULL,
	"apartada_hasta" timestamp with time zone,
	"origen" text DEFAULT 'whatsapp' NOT NULL,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "agenda"."feriados" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"fecha" date NOT NULL,
	"motivo" text
);
--> statement-breakpoint
CREATE TABLE "agenda"."horarios" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"persona_id" uuid NOT NULL,
	"dia_semana" smallint NOT NULL,
	"desde" time NOT NULL,
	"hasta" time NOT NULL
);
--> statement-breakpoint
CREATE TABLE "agenda"."personas" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"nombre" text NOT NULL,
	"activo" boolean DEFAULT true NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."base_conocimiento" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"tema" text NOT NULL,
	"pregunta" text,
	"respuesta" text NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."categorias" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"nombre" text NOT NULL,
	"orden" integer DEFAULT 0 NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."ofertas" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"servicio_id" uuid NOT NULL,
	"precio_oferta" numeric(10, 2) NOT NULL,
	"vigente" "tstzrange" NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."persona_servicio" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"persona_id" uuid NOT NULL,
	"servicio_id" uuid NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."plantillas_rubro" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"rubro" text NOT NULL,
	"servicios" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"preguntas_frecuentes" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"reglas" jsonb DEFAULT '{}'::jsonb NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."productos" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"nombre" text NOT NULL,
	"precio" numeric(10, 2),
	"activo" boolean DEFAULT false NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."rubros" (
	"codigo" text PRIMARY KEY NOT NULL,
	"nombre" text NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."servicio_combinable" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"servicio_id" uuid NOT NULL,
	"con_servicio_id" uuid NOT NULL
);
--> statement-breakpoint
CREATE TABLE "catalogo"."servicios" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"categoria_id" uuid,
	"nombre" text NOT NULL,
	"nombre_panel" text,
	"duracion_min" integer NOT NULL,
	"precio_tipo" "catalogo"."precio_tipo" DEFAULT 'desde' NOT NULL,
	"precio" numeric(10, 2),
	"requiere_evaluacion" boolean DEFAULT false NOT NULL,
	"indicaciones_previas" text,
	"visible_en_link" boolean DEFAULT true NOT NULL,
	"activo" boolean DEFAULT true NOT NULL
);
--> statement-breakpoint
CREATE TABLE "chat"."acciones_agente" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"conversacion_id" uuid NOT NULL,
	"herramienta" text NOT NULL,
	"entrada" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"resultado" jsonb,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "chat"."clientes" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"telefono" text NOT NULL,
	"nombre" text,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "chat"."consentimientos" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"cliente_id" uuid NOT NULL,
	"tipo" text NOT NULL,
	"otorgado" boolean NOT NULL,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "chat"."conversaciones" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"cliente_id" uuid NOT NULL,
	"atiende" "chat"."atiende" DEFAULT 'sofi' NOT NULL,
	"necesita_persona" boolean DEFAULT false NOT NULL,
	"intentos_fallidos" integer DEFAULT 0 NOT NULL,
	"ultimo_mensaje_en" timestamp with time zone,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "chat"."eventos_cliente" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"cliente_id" uuid NOT NULL,
	"tipo" text NOT NULL,
	"datos" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "chat"."mensajes" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"conversacion_id" uuid NOT NULL,
	"wamid" text,
	"direccion" "chat"."direccion" NOT NULL,
	"autor" "chat"."autor_mensaje" NOT NULL,
	"contenido" text,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "billing"."cobros" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"suscripcion_id" uuid NOT NULL,
	"monto" numeric(10, 2) NOT NULL,
	"estado" "billing"."estado_cobro" DEFAULT 'pendiente' NOT NULL,
	"referencia_pasarela" text,
	"intento" integer DEFAULT 1 NOT NULL,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "billing"."comprobantes" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"cobro_id" uuid NOT NULL,
	"tipo" text NOT NULL,
	"serie_numero" text,
	"url_pdf" text,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "billing"."costo_llm" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"conversacion_id" uuid,
	"modelo" text NOT NULL,
	"tokens_entrada" integer DEFAULT 0 NOT NULL,
	"tokens_salida" integer DEFAULT 0 NOT NULL,
	"costo_usd" numeric(12, 6) DEFAULT '0' NOT NULL,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "billing"."plantillas_meta" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"nombre" text NOT NULL,
	"categoria" text NOT NULL,
	"estado" text DEFAULT 'pendiente' NOT NULL,
	"cuerpo" jsonb DEFAULT '{}'::jsonb NOT NULL
);
--> statement-breakpoint
CREATE TABLE "billing"."suscripciones" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"estado" "billing"."estado_suscripcion" DEFAULT 'prueba' NOT NULL,
	"prueba_hasta" timestamp with time zone,
	"proximo_cobro" timestamp with time zone,
	"creado_en" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "suscripciones_negocio_id_unique" UNIQUE("negocio_id")
);
--> statement-breakpoint
CREATE TABLE "billing"."uso_mensajes" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"negocio_id" uuid NOT NULL,
	"mes" text NOT NULL,
	"categoria" text NOT NULL,
	"cantidad" integer DEFAULT 0 NOT NULL
);
--> statement-breakpoint
ALTER TABLE "core"."auditoria_acceso" ADD CONSTRAINT "auditoria_acceso_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "core"."canales_whatsapp" ADD CONSTRAINT "canales_whatsapp_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "core"."dominios" ADD CONSTRAINT "dominios_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "core"."miembros" ADD CONSTRAINT "miembros_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."bloqueos" ADD CONSTRAINT "bloqueos_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."bloqueos" ADD CONSTRAINT "bloqueos_persona_id_personas_id_fk" FOREIGN KEY ("persona_id") REFERENCES "agenda"."personas"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."cita_servicios" ADD CONSTRAINT "cita_servicios_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."cita_servicios" ADD CONSTRAINT "cita_servicios_cita_id_citas_id_fk" FOREIGN KEY ("cita_id") REFERENCES "agenda"."citas"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."cita_servicios" ADD CONSTRAINT "cita_servicios_servicio_id_servicios_id_fk" FOREIGN KEY ("servicio_id") REFERENCES "catalogo"."servicios"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."citas" ADD CONSTRAINT "citas_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."citas" ADD CONSTRAINT "citas_persona_id_personas_id_fk" FOREIGN KEY ("persona_id") REFERENCES "agenda"."personas"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."feriados" ADD CONSTRAINT "feriados_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."horarios" ADD CONSTRAINT "horarios_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."horarios" ADD CONSTRAINT "horarios_persona_id_personas_id_fk" FOREIGN KEY ("persona_id") REFERENCES "agenda"."personas"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "agenda"."personas" ADD CONSTRAINT "personas_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."base_conocimiento" ADD CONSTRAINT "base_conocimiento_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."categorias" ADD CONSTRAINT "categorias_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."ofertas" ADD CONSTRAINT "ofertas_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."ofertas" ADD CONSTRAINT "ofertas_servicio_id_servicios_id_fk" FOREIGN KEY ("servicio_id") REFERENCES "catalogo"."servicios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."persona_servicio" ADD CONSTRAINT "persona_servicio_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."persona_servicio" ADD CONSTRAINT "persona_servicio_servicio_id_servicios_id_fk" FOREIGN KEY ("servicio_id") REFERENCES "catalogo"."servicios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."plantillas_rubro" ADD CONSTRAINT "plantillas_rubro_rubro_rubros_codigo_fk" FOREIGN KEY ("rubro") REFERENCES "catalogo"."rubros"("codigo") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."productos" ADD CONSTRAINT "productos_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."servicio_combinable" ADD CONSTRAINT "servicio_combinable_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."servicio_combinable" ADD CONSTRAINT "servicio_combinable_servicio_id_servicios_id_fk" FOREIGN KEY ("servicio_id") REFERENCES "catalogo"."servicios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."servicio_combinable" ADD CONSTRAINT "servicio_combinable_con_servicio_id_servicios_id_fk" FOREIGN KEY ("con_servicio_id") REFERENCES "catalogo"."servicios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."servicios" ADD CONSTRAINT "servicios_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "catalogo"."servicios" ADD CONSTRAINT "servicios_categoria_id_categorias_id_fk" FOREIGN KEY ("categoria_id") REFERENCES "catalogo"."categorias"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."acciones_agente" ADD CONSTRAINT "acciones_agente_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."acciones_agente" ADD CONSTRAINT "acciones_agente_conversacion_id_conversaciones_id_fk" FOREIGN KEY ("conversacion_id") REFERENCES "chat"."conversaciones"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."clientes" ADD CONSTRAINT "clientes_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."consentimientos" ADD CONSTRAINT "consentimientos_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."consentimientos" ADD CONSTRAINT "consentimientos_cliente_id_clientes_id_fk" FOREIGN KEY ("cliente_id") REFERENCES "chat"."clientes"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."conversaciones" ADD CONSTRAINT "conversaciones_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."conversaciones" ADD CONSTRAINT "conversaciones_cliente_id_clientes_id_fk" FOREIGN KEY ("cliente_id") REFERENCES "chat"."clientes"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."eventos_cliente" ADD CONSTRAINT "eventos_cliente_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."eventos_cliente" ADD CONSTRAINT "eventos_cliente_cliente_id_clientes_id_fk" FOREIGN KEY ("cliente_id") REFERENCES "chat"."clientes"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."mensajes" ADD CONSTRAINT "mensajes_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "chat"."mensajes" ADD CONSTRAINT "mensajes_conversacion_id_conversaciones_id_fk" FOREIGN KEY ("conversacion_id") REFERENCES "chat"."conversaciones"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "billing"."cobros" ADD CONSTRAINT "cobros_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "billing"."cobros" ADD CONSTRAINT "cobros_suscripcion_id_suscripciones_id_fk" FOREIGN KEY ("suscripcion_id") REFERENCES "billing"."suscripciones"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "billing"."comprobantes" ADD CONSTRAINT "comprobantes_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "billing"."comprobantes" ADD CONSTRAINT "comprobantes_cobro_id_cobros_id_fk" FOREIGN KEY ("cobro_id") REFERENCES "billing"."cobros"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "billing"."costo_llm" ADD CONSTRAINT "costo_llm_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "billing"."plantillas_meta" ADD CONSTRAINT "plantillas_meta_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "billing"."suscripciones" ADD CONSTRAINT "suscripciones_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "billing"."uso_mensajes" ADD CONSTRAINT "uso_mensajes_negocio_id_negocios_id_fk" FOREIGN KEY ("negocio_id") REFERENCES "core"."negocios"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "persona_servicio_uq" ON "catalogo"."persona_servicio" USING btree ("persona_id","servicio_id");--> statement-breakpoint
CREATE UNIQUE INDEX "servicio_combinable_uq" ON "catalogo"."servicio_combinable" USING btree ("servicio_id","con_servicio_id");--> statement-breakpoint
CREATE UNIQUE INDEX "clientes_negocio_telefono_uq" ON "chat"."clientes" USING btree ("negocio_id","telefono");--> statement-breakpoint
CREATE UNIQUE INDEX "mensajes_negocio_wamid_uq" ON "chat"."mensajes" USING btree ("negocio_id","wamid");--> statement-breakpoint
CREATE UNIQUE INDEX "cobros_ref_uq" ON "billing"."cobros" USING btree ("referencia_pasarela");--> statement-breakpoint
CREATE UNIQUE INDEX "uso_mensajes_uq" ON "billing"."uso_mensajes" USING btree ("negocio_id","mes","categoria");