// Falla si alguna variable NEXT_PUBLIC parece una clave de servicio o una URL de base de datos.
import { readFileSync, readdirSync } from "node:fs";

const archivos = readdirSync(".").filter((f) => f.startsWith(".env"));
const peligro = /(SERVICE_ROLE|DATABASE|SECRET|TOKEN|PRIVATE|PASSWORD)/i;
let mal = 0;
for (const f of archivos) {
  for (const linea of readFileSync(f, "utf8").split("\n")) {
    const nombre = linea.split("=")[0].trim();
    if (nombre.startsWith("NEXT_PUBLIC_") && peligro.test(nombre)) {
      console.error(`${f}: ${nombre} no puede ser pública`);
      mal++;
    }
  }
}
process.exit(mal ? 1 : 0);
