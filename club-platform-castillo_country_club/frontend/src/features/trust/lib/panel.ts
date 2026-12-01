// ═══════════════════════════════════════════════════════════════
// src/features/trust/lib/panel.ts
// Fase 2.1 — Q-FE-01 · Utilidades puras del panel (testeables sin DOM)
//
// La lógica de presentación del panel es PURA: dado el contrato del
// endpoint, deriva todo lo que la pantalla muestra (etiquetas de
// estado, colores por token, resumen del badge). Sin React, sin
// fetch: vitest la prueba como al resto del corpus (guests/lib).
// ═══════════════════════════════════════════════════════════════

import type { EstadoGuardian, GuardianConfianza, PanelConfianza } from "../types";

/** Etiqueta humana del estado — tono MECÁNICO para alto riesgo
 * (trust calibration, BD-5: nada de lenguaje suavizado en gobierno). */
export const ETIQUETA_ESTADO: Record<EstadoGuardian, string> = {
  verde: "VERIFICADO",
  deny: "DENEGADO",
  error: "SIN EVALUAR",
  ausente: "NO PRESENTE",
};

/** Token de color del estado — SIEMPRE un token existente del sistema
 * (globals.css · convención ComfortDashboard; cero ad-hoc: el sombrero
 * FRONTEND veta colores crudos). */
export const TOKEN_ESTADO: Record<EstadoGuardian, string> = {
  verde: "var(--color-emerald-500)",
  deny: "var(--color-rose-400)",
  error: "var(--color-gold-500)",
  ausente: "var(--color-silver-600)",
};

/** El título del badge: la afirmación que la pantalla puede sostener
 * con recibo — jamás «todo OK» si no lo está (partial success, BD-5). */
export function tituloBadge(panel: PanelConfianza): string {
  const verdes = panel.guardianes.filter((g) => g.estado === "verde").length;
  const total = panel.guardianes.length;
  return panel.permitido
    ? `Sistema verificado al arranque — ${verdes}/${total} guardianes`
    : `Arranque con hallazgos — ${verdes}/${total} guardianes en verde`;
}

/** El subtitulo del badge: el sello copiable (la ts del acta + la
 * acción del ledger — el punto de anclaje a la cadena). */
export function subtituloBadge(panel: PanelConfianza): string {
  const fecha = panel.ts.replace("T", " ").replace("Z", " UTC");
  return `Acta ${panel.accion_ledger} sellada · ${fecha} · arranque v${panel.arranque_version}`;
}

/** Guardianes con línea de falla (deny/error) — para la sección de
 * hallazgos nombrados (design for partial success: el panel muestra
 * la verdad por guardian, no un booleano). */
export function guardianesConHallazgos(
  panel: PanelConfianza,
): GuardianConfianza[] {
  return panel.guardianes.filter(
    (g) => g.estado === "deny" || g.estado === "error",
  );
}

/** Sha corto legible (16) — el panel muestra el prefijo; el completo
 * viaja en title/aria para copiar. */
export function shaCorto(sha: string | null): string {
  if (!sha) return "—";
  return `${sha.slice(0, 16)}…`;
}
