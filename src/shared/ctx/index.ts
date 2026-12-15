/** Quién actúa en una operación y sobre qué negocio. Lo arma cada controller. */
export type Actor =
  | { tipo: "usuario"; usuarioId: string; rol: "dueno" | "encargado" | "g2i_admin" | "g2i_soporte" }
  | { tipo: "cliente"; telefono: string }
  | { tipo: "agente" }
  | { tipo: "sistema"; tarea: string };

export interface Ctx {
  negocioId: string;
  actor: Actor;
}
