-- Migración propia: lo que Drizzle no modela (extensiones, EXCLUDE, roles, permisos, RLS).
-- Se corre con un rol dueño del esquema (MIGRATION_DATABASE_URL), nunca con app_backend.

create extension if not exists btree_gist;

-- ============ Claves foráneas entre esquemas que el esquema de Drizzle no declara ============
alter table catalogo.persona_servicio
  add constraint persona_servicio_persona_fk foreign key (persona_id) references agenda.personas(id) on delete cascade;
alter table agenda.citas
  add constraint citas_cliente_fk foreign key (cliente_id) references chat.clientes(id);

-- ============ Reglas de integridad ============
alter table catalogo.servicios add constraint servicios_duracion_ck check (duracion_min > 0);
alter table catalogo.servicios add constraint servicios_precio_ck
  check ((precio_tipo = 'segun_evaluacion' and precio is null) or (precio_tipo <> 'segun_evaluacion' and precio is not null));
alter table agenda.horarios add constraint horarios_dia_ck check (dia_semana between 0 and 6);
alter table agenda.horarios add constraint horarios_rango_ck check (desde < hasta);
alter table agenda.citas add constraint citas_rango_ck check (fin > inicio);
alter table agenda.bloqueos add constraint bloqueos_rango_ck check (fin > inicio);
alter table core.negocios add constraint negocios_slug_formato_ck check (slug ~ '^[a-z0-9]([a-z0-9-]{1,38})[a-z0-9]$');
alter table core.negocios add constraint negocios_slug_reservado_ck
  check (slug not in ('admin','portal','api','www','app','login','registro','static','_next','soporte','ayuda'));

-- ============ Anti doble reserva, por profesional ============
-- Guardar todo en UTC; mostrar en America/Lima.
alter table agenda.citas
  add constraint sin_cruce exclude using gist (
    persona_id with =,
    tstzrange(inicio, fin, '[)') with &&
  ) where (estado in ('confirmada', 'apartada'));

-- ============ Roles ============
do $$ begin
  -- En Supabase ya existen; en un Postgres común se crean para que las migraciones corran igual.
  if not exists (select from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
  if not exists (select from pg_roles where rolname = 'app_backend') then create role app_backend login nobypassrls; end if;
  if not exists (select from pg_roles where rolname = 'app_admin') then create role app_admin login bypassrls; end if;
end $$;
-- Las contraseñas se fijan fuera de las migraciones (scripts/db-local.sh en local, panel en producción).

-- ============ Nadie entra por la API pública ============
revoke all on all tables in schema core, agenda, catalogo, chat, billing from anon, authenticated;
revoke usage on schema core, agenda, catalogo, chat, billing from anon, authenticated;
alter default privileges in schema core, agenda, catalogo, chat, billing revoke all on tables from anon, authenticated;

-- ============ Permisos del backend ============
grant usage on schema core, agenda, catalogo, chat, billing to app_backend, app_admin;
grant select, insert, update, delete on all tables in schema core, agenda, catalogo, chat, billing to app_backend, app_admin;
-- Globales de G2I: el backend solo lee; los edita app_admin.
revoke insert, update, delete on catalogo.rubros, catalogo.plantillas_rubro from app_backend;
-- La auditoría no se edita ni se borra.
revoke update, delete on core.auditoria_acceso from app_backend, app_admin;
-- Tablas futuras reciben los mismos permisos.
alter default privileges in schema core, agenda, catalogo, chat, billing
  grant select, insert, update, delete on tables to app_backend, app_admin;

-- ============ RLS en toda tabla con negocio_id ============
-- Sin app.negocio_id fijado, current_setting devuelve null y no se ve ninguna fila.
do $$
declare t record;
begin
  for t in
    select c.table_schema as s, c.table_name as n, (c.table_schema = 'core' and c.table_name = 'negocios') as es_negocios
    from information_schema.columns c
    join information_schema.tables tb
      on tb.table_schema = c.table_schema and tb.table_name = c.table_name and tb.table_type = 'BASE TABLE'
    where c.table_schema in ('core', 'agenda', 'catalogo', 'chat', 'billing')
      and ((c.column_name = 'negocio_id') or (c.table_schema = 'core' and c.table_name = 'negocios' and c.column_name = 'id'))
  loop
    execute format('alter table %I.%I enable row level security', t.s, t.n);
    execute format('alter table %I.%I force row level security', t.s, t.n);
    execute format(
      'create policy aislar_por_negocio on %I.%I for all to app_backend
         using (%I = nullif(current_setting(''app.negocio_id'', true), '''')::uuid)
         with check (%I = nullif(current_setting(''app.negocio_id'', true), '''')::uuid)',
      t.s, t.n,
      case when t.es_negocios then 'id' else 'negocio_id' end,
      case when t.es_negocios then 'id' else 'negocio_id' end);
  end loop;
end $$;

-- ============ Resolver el negocio ANTES de conocerlo ============
-- El middleware y el webhook solo tienen slug, host, phone_number_id o usuario. Con RLS, app_backend
-- no puede leer esas tablas sin negocio_id, así que lo hacen estas funciones (dueño app_admin, que
-- se salta RLS) y devuelven lo mínimo.
create function core.negocio_por_slug(p_slug text) returns table (id uuid, estado core.estado_negocio, link_pausado boolean)
  language sql stable security definer set search_path = '' as
  $$ select n.id, n.estado, n.link_pausado from core.negocios n where n.slug = p_slug $$;

create function core.negocio_por_host(p_host text) returns table (id uuid, estado core.estado_negocio, link_pausado boolean)
  language sql stable security definer set search_path = '' as
  $$ select n.id, n.estado, n.link_pausado from core.dominios d join core.negocios n on n.id = d.negocio_id
     where d.host = lower(p_host) and d.estado = 'activo' $$;

create function core.negocio_por_phone_number_id(p_phone text) returns table (id uuid, estado core.estado_negocio)
  language sql stable security definer set search_path = '' as
  $$ select n.id, n.estado from core.canales_whatsapp c join core.negocios n on n.id = c.negocio_id
     where c.phone_number_id = p_phone $$;

create function core.negocio_de_usuario(p_usuario uuid) returns table (negocio_id uuid, rol core.rol_miembro)
  language sql stable security definer set search_path = '' as
  $$ select m.negocio_id, m.rol from core.miembros m where m.usuario_id = p_usuario $$;

do $$ begin
  -- Si el rol de migraciones no es superusuario, necesita ser miembro de app_admin para cederle las funciones.
  execute format('grant app_admin to %I', current_user);
end $$;
-- Cambiar el dueño de una función exige CREATE sobre el esquema (se devuelve justo después).
grant create on schema core to app_admin;
alter function core.negocio_por_slug(text) owner to app_admin;
alter function core.negocio_por_host(text) owner to app_admin;
alter function core.negocio_por_phone_number_id(text) owner to app_admin;
alter function core.negocio_de_usuario(uuid) owner to app_admin;
revoke create on schema core from app_admin;
revoke all on function core.negocio_por_slug(text), core.negocio_por_host(text),
  core.negocio_por_phone_number_id(text), core.negocio_de_usuario(uuid) from public;
grant execute on function core.negocio_por_slug(text), core.negocio_por_host(text),
  core.negocio_por_phone_number_id(text), core.negocio_de_usuario(uuid) to app_backend;
