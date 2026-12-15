import { drizzle } from "drizzle-orm/postgres-js";
import { migrate } from "drizzle-orm/postgres-js/migrator";
import postgres from "postgres";

const url = process.env.MIGRATION_DATABASE_URL;
if (!url) throw new Error("MIGRATION_DATABASE_URL no está definida");

const cliente = postgres(url, { max: 1 });
await migrate(drizzle(cliente), { migrationsFolder: "./drizzle" });
await cliente.end();
console.log("Migraciones aplicadas");
