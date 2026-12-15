#!/usr/bin/env bash
# Crea (o recrea) la base local "sofi_dev" y le aplica las migraciones.
# Uso: pnpm db:reset
set -euo pipefail
export PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"
HOST="${PGHOST:-localhost}"; PORT="${PGPORT:-54329}"; SUPER="${PGUSER:-$(whoami)}"
DB="${DB_NAME:-sofi_dev}"

psql -h "$HOST" -p "$PORT" -U "$SUPER" -d postgres -v ON_ERROR_STOP=1 -q <<SQL
drop database if exists $DB with (force);
create database $DB;
SQL

export MIGRATION_DATABASE_URL="postgres://$SUPER@$HOST:$PORT/$DB"
pnpm exec tsx scripts/migrate.mts

# Contraseñas de los roles de la app (solo local).
psql "$MIGRATION_DATABASE_URL" -v ON_ERROR_STOP=1 -q -c "alter role app_backend password 'app_backend'; alter role app_admin password 'app_admin';"
echo "Listo: $DB"
echo "DATABASE_URL=postgres://app_backend:app_backend@$HOST:$PORT/$DB"
echo "ADMIN_DATABASE_URL=postgres://app_admin:app_admin@$HOST:$PORT/$DB"
