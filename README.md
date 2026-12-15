# portal-sofi

SOFI by G2I: asistente de citas por WhatsApp para pymes. Monolito modular (Next.js + TypeScript) con un solo Postgres para todos los negocios, aislados por `negocio_id` con RLS.

## Estructura

```
src/
  app/                 # rutas de Next.js (controllers de portal, link de reservas, webhooks)
  modules/<modulo>/    # tenants, agenda, agente, canales, cobros, avisos, calidad, uso, catalogo, rubros
    controller/ service/ repository/ domain/ adapters/
    index.ts           # única puerta de entrada al módulo
  shared/
    ctx/               # Ctx = negocioId + quién actúa
    db/                # cliente, withTenant, locks, esquema de Drizzle
drizzle/               # migraciones (0001 es SQL propio: EXCLUDE, roles, RLS, funciones)
scripts/               # db-local.sh, migrate.mts, check-env.mjs
tests/integration/     # aislamiento entre negocios y anti doble reserva
```

Reglas de capas (se comprueban con `pnpm lint`): controller → service → repository; un service no importa el ORM; el dominio es puro; un módulo solo importa el `index.ts` de otro; prohibido `sql.raw`; `dbAdmin` solo en `src/admin` y `src/jobs`.

## Base de datos local

Necesitas Docker Desktop corriendo. Supabase local (solo Postgres, Auth, Storage y Realtime; Data API y Studio apagados) arranca con la CLI del proyecto.

```bash
cp .env.example .env.local
pnpm supabase:start   # primera vez descarga imágenes (~2 GB)
pnpm db:reset         # recrea sofi_dev, aplica migraciones y fija contraseñas de los roles (solo local)
pnpm test             # tests de integración contra esa base
```

La base queda en `127.0.0.1:54322` (usuario `postgres`). Para apagar todo: `pnpm supabase:stop`.

Tres roles, tres conexiones:

| Variable | Rol | Uso |
|---|---|---|
| `DATABASE_URL` | `app_backend` (sin BYPASSRLS, RLS forzada) | portal, webhooks, tareas |
| `ADMIN_DATABASE_URL` | `app_admin` (BYPASSRLS) | barridos entre negocios y portal G2I |
| `MIGRATION_DATABASE_URL` | dueño del esquema | solo migraciones |

Todo acceso a datos de un negocio pasa por `withTenant(ctx, tx => …)`, que fija `app.negocio_id` dentro de la transacción. Para reservar, usar además `bloquearAgendaDe(tx, personaId)` (ver `src/shared/db/locks.ts`).

## Scripts

`pnpm dev` · `pnpm supabase:start` · `pnpm supabase:stop` · `pnpm lint` · `pnpm typecheck` · `pnpm test` · `pnpm db:generate` · `pnpm db:migrate` · `pnpm db:reset`
