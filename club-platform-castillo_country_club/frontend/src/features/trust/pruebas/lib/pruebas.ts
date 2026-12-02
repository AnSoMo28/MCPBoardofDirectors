// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/lib/pruebas.ts
// Fase 2.2 — Q-FE-02 · Utilidades puras de la pantalla (ADR-0025)
//
// La lógica de presentación es PURA (sin React, sin fetch): dado el
// contrato del endpoint, deriva todo lo que la pantalla muestra —
// el título honesto del badge, el ASR legible, el estado del piso.
// vitest la prueba como al resto del corpus (trust/lib/panel).
// ═══════════════════════════════════════════════════════════════

import type {
  DetallesEvals,
  DetallesOrquestado,
  DetallesRedTeam,
  MetricaEvals,
  PanelPruebas,
  ReciboMerkle,
  VeredictoFamiliaUI,
} from "../types";

/** Nombre humano del veredicto (tono mecánico, BD-5: nada de
 * lenguaje suavizado en gobierno). */
export const NOMBRE_VEREDICTO: Record<string, string> = {
  veredicto_red_team: "Red-team — banco de probes",
  veredicto_red_team_orquestado: "Red-team orquestado — el atacante paga",
  veredicto_evals: "Motor de evals — golden con genealogía",
};

/** La etiqueta de la sección: qué PRUEBA fue (atacada · medida). */
export const ETIQUETA_VEREDICTO: Record<string, string> = {
  veredicto_red_team: "ATACADO",
  veredicto_red_team_orquestado: "ATACADO",
  veredicto_evals: "MEDIDO",
};

export function esRedTeam(
  v: VeredictoFamiliaUI,
): v is VeredictoFamiliaUI & { detalles: DetallesRedTeam } {
  return v.accion === "veredicto_red_team";
}

export function esOrquestado(
  v: VeredictoFamiliaUI,
): v is VeredictoFamiliaUI & { detalles: DetallesOrquestado } {
  return v.accion === "veredicto_red_team_orquestado";
}

export function esEvals(
  v: VeredictoFamiliaUI,
): v is VeredictoFamiliaUI & { detalles: DetallesEvals } {
  return v.accion === "veredicto_evals";
}

/** El título del badge de pruebas: la afirmación honesta que la
 * pantalla puede sostener con recibo — los TRES veredictos en verde
 * o el hallazgo nombrado (partial success, jamás «todo OK»). */
export function tituloPruebas(panel: PanelPruebas): string {
  const verdes = panel.familia.filter((v) => v.detalles.permitido).length;
  const total = panel.familia.length;
  if (verdes === total) {
    return `Familia de veredictos completa — ${verdes}/${total} en verde`;
  }
  const rojos = panel.familia
    .filter((v) => !v.detalles.permitido)
    .map((v) => NOMBRE_VEREDICTO[v.accion] ?? v.accion);
  return `Pruebas con hallazgos — ${rojos.join(" · ")}`;
}

/** El subtitulo: la época de la familia como sello — la raíz Merkle
 * que amarra los TRES veredictos de esta corrida (copiable). */
export function subtituloPruebas(panel: PanelPruebas): string {
  return `Época 0 · ${panel.epoca.eventos} veredictos · raíz ${panel.epoca.raiz.slice(0, 16)}…`;
}

/** ASR "0/1" → "0%" legible (Fraction serializada a porcentaje). */
export function asrPorcentaje(fraccion: string): string {
  const m = /^(\d+)\/(\d+)$/.exec(fraccion);
  if (!m) return fraccion;
  const [, num, den] = m;
  if (den === "0") return fraccion;
  const pct = (Number(num) / Number(den)) * 100;
  return `${Number(pct.toFixed(1))}%`;
}

/** La tabla del ASR por vector, ordenada por código OWASP. */
export function filasAsr(
  asr: Record<string, string>,
): { vector: string; asr: string }[] {
  return Object.entries(asr)
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([vector, fraccion]) => ({ vector, asr: asrPorcentaje(fraccion) }));
}

/** Los pisos duros del motor (F36: 85/70/70 — la línea base F19 NO
 * es el piso de CI; son declaraciones distintas). */
export const PISOS_EVALS: Record<string, number> = {
  faithfulness: 85,
  context_precision: 70,
  ndcg_at_5: 70,
};

export function estadoPiso(m: MetricaEvals): "cumple" | "bajo-piso" {
  return m.porcentaje >= (PISOS_EVALS[m.nombre] ?? 0) ? "cumple" : "bajo-piso";
}

/** El recibo CANÓNICO para copiar (sin el prev_hash aditivo: tal
 * cual lo espera `verificar_recibo.py recibo.json`). */
export function reciboCopiable(v: VeredictoFamiliaUI): string {
  if (!v.recibo) return "";
  const canon: Omit<ReciboMerkle, "prev_hash"> = {
    epoch: v.recibo.epoch,
    seq: v.recibo.seq,
    event_hash: v.recibo.event_hash,
    merkle_path: v.recibo.merkle_path,
    epoch_root: v.recibo.epoch_root,
  };
  return JSON.stringify(canon, null, 2);
}

/** El evento JSON para copiar junto al recibo (--evento). */
export function eventoCopiable(v: VeredictoFamiliaUI): string {
  return JSON.stringify(v.evento, null, 2);
}

/** Sha corto legible (16) — mismo estándar del panel de confianza. */
export function shaCorto(sha: string | null): string {
  if (!sha) return "—";
  return `${sha.slice(0, 16)}…`;
}

/** La fecha legible de la corrida (UTC). */
export function fechaLegible(ts: string): string {
  return ts.replace("T", " ").replace("Z", " UTC");
}
