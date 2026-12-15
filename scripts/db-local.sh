#!/usr/bin/env bash
# Recrea la base "sofi_dev" dentro del Postgres de Supabase local (Docker) y aplica las migraciones.
# Requisitos: Docker corriendo y `pnpm supabase:start` ya ejecutado.
# Uso: pnpm db:reset
set -euo pipefail
export PATH="/Applications/Docker.app/Contents/Resources/bin:$PATH"
CONTENEDOR="${DB_CONTAINER:-supabase_db_portal-sofi}"
DB="${DB_NAME:-sofi_dev}"
PUERTO="${DB_PORT:-54322}"

if ! docker ps --format '{{.Names}}' | grep -qx "$CONTENEDOR"; then
  echo "No encuentro $CONTENEDOR. Abre Docker y corre: pnpm supabase:start" >&2; exit 1
fi

docker exec "$CONTENEDOR" psql -U postgres -v ON_ERROR_STOP=1 -q \
  -c "drop database if exists $DB with (force)" -c "create database $DB"

# Migraciones con el rol postgres de Supabase (no es superusuario: así se prueba lo mismo que en producción).
MIGRATION_DATABASE_URL="postgres://postgres:postgres@127.0.0.1:$PUERTO/$DB" pnpm exec tsx scripts/migrate.mts

# Contraseñas de los roles de la app (solo local; en producción se fijan en el panel).
docker exec "$CONTENEDOR" psql -U postgres -d "$DB" -v ON_ERROR_STOP=1 -q \
  -c "alter role app_backend password 'app_backend'" -c "alter role app_admin password 'app_admin'"

echo "Listo: $DB en 127.0.0.1:$PUERTO"
