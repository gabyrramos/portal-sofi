import { customType } from "drizzle-orm/pg-core";

/** Rango de tiempo de Postgres. Se guarda en UTC; se muestra en America/Lima. */
export const tstzrange = customType<{ data: string; driverData: string }>({
  dataType() {
    return "tstzrange";
  },
});
