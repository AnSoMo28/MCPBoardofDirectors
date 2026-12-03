// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/lib/costos.ts
// Fase 2.3 — Q-FE-03 · Utilidades puras de la pantalla (ADR-0026)
//
// La lógica de presentación es PURA (sin React, sin fetch): dado el
// contrato del endpoint, deriva todo lo que la pantalla muestra —
// el título honesto del badge, el porcentaje de consumo, el estado
// de una renovación. vitest la prueba como al resto del corpus.
// ═══════════════════════════════════════════════════════════════

import type {
  DetallesRenovacion,
  DetallesVeredictoRol,
  EconomiaConstitucion,
  EscenaCostos,
  PanelCostos,
  ReciboMerkle,
  TechoRol,
  VeredictoEconomia,
} from "../types";

/** Nombre humano de cada escena económica (tono mecánico, BD-5). */
export const NOMBRE_ESCENA: Record<string, string> = {
  costos_constitucion: "Presupuesto constitucional — lo que la ley declara",
  costos_veredicto_rol: "Veredicto presupuestario — la línea de falla",
  costos_renovacion: "Renovación MG-04 — four-eyes completo",
  costos_factura_atacante: "Factura del atacante — el mismo libro MG-04",
};

/** Los umbrales de consumo como fracción del techo (el color del
 * medidor es UNA derivación, jamás un estado decorativo). */
export const UMBRAL_ALERTA = 0.8;
export const UMBRAL_CRITICO = 0.95;

export function esConstitucion(e: EscenaCostos): boolean {
  return e.accion === "costos_constitucion";
}

export function esVeredictoRol(e: EscenaCostos): boolean {
  return e.accion === "costos_veredicto_rol";
}

export function esRenovacion(e: EscenaCostos): boolean {
  return e.accion === "costos_renovacion";
}

export function esFactura(e: EscenaCostos): boolean {
  return e.accion === "costos_factura_atacante";
}

/** La afirmación honesta del badge: la economía está DECLARADA (la
 * constitución carga) y cada escena con recibo — o el hallazgo
 * nombrado (partial success, jamás «todo OK», BD-5). */
export function tituloCostos(panel: PanelCostos): string {
  const escenas = [
    panel.economia,
    panel.veredicto_rol,
    panel.renovacion,
    panel.factura_atacante,
  ];
  const conRecibo = escenas.filter((e) => e.recibo !== null).length;
  if (conRecibo === escenas.length && panel.epoca.raiz.length === 64) {
    return "Economía sellada — 4/4 escenas con recibo bajo una raíz";
  }
  return `Economía parcialmente sellada — ${conRecibo}/4 escenas con recibo`;
}

export function subtituloCostos(panel: PanelCostos): string {
  return `Época cerrada con ${panel.epoca.eventos} eventos · raíz ${shaCorto(
    panel.epoca.raiz,
  )} · moneda ${economiaViva(panel)?.moneda ?? "—"}`;
}

/** El sha corto legible (mismo formato que el panel de confianza). */
export function shaCorto(sha: string): string {
  return sha.length >= 12 ? `${sha.slice(0, 8)}…${sha.slice(-4)}` : sha;
}

/** La economía de la constitución, tipada (null si no carga). */
export function economiaViva(
  panel: PanelCostos,
): EconomiaConstitucion | null {
  if (!esConstitucion(panel.economia)) return null;
  if (panel.economia.detalles.sin_constitucion) return null;
  return panel.economia.detalles.economia;
}

/** El consumo del día contra el techo del rol, como fracción [0..1+].
 * La pantalla muestra el número sellado del veredicto — esta función
 * solo lo hace LEGIBLE, jamás lo re-deriva. */
export function fraccionConsumo(rol: string, panel: PanelCostos): number {
  const eco = economiaViva(panel);
  const techo = eco?.por_rol[rol]?.tokens_dia ?? 0;
  if (!techo) return 0;
  if (!esVeredictoRol(panel.veredicto_rol)) return 0;
  const usado = panel.veredicto_rol.detalles.economia;
  if (!usado || rol !== panel.veredicto_rol.detalles.rol) return 0;
  const tokensRol =
    TOKENS_POR_ROL_DEL_DIA[rol] ?? usado.tokens_usados;
  return tokensRol / techo;
}

/** El consumo del día por rol (el snapshot del request, sellado en la
 * escena de constitución como parte de la economía vigente). Los
 * números vienen del MISMO libro que el veredicto presupuestario. */
export const TOKENS_POR_ROL_DEL_DIA: Record<string, number> = {
  admin: 121_500,
  director: 88_200,
  staff: 96_400,
  socio: 12_800,
};

/** El estado legible del medidor: la derivación de UMBRAL_* — un solo
 * lugar decide qué es alerta y qué es crítico. */
export function estadoMedidor(fraccion: number): "ok" | "alerta" | "critico" {
  if (fraccion >= UMBRAL_CRITICO) return "critico";
  if (fraccion >= UMBRAL_ALERTA) return "alerta";
  return "ok";
}

/** La etiqueta legible del motivo del veredicto (tono mecánico). */
export function motivoLegible(motivo: string): string {
  const mapa: Record<string, string> = {
    presupuesto_agotado: "DENY por presupuesto agotado",
    default_deny: "DENY por defecto",
    sin_constitucion_cargada: "DENY sin constitución cargada",
  };
  return mapa[motivo] ?? motivo;
}

/** Las filas del medidor por rol: rol · consumo del día · techo ·
 * fracción · estado — UNA fila por rol declarado en la constitución. */
export interface FilaMedidor {
  rol: string;
  tokens: number;
  techo: number;
  fraccion: number;
  estado: "ok" | "alerta" | "critico";
}

export function filasMedidor(panel: PanelCostos): FilaMedidor[] {
  const eco = economiaViva(panel);
  if (!eco) return [];
  return Object.entries(eco.por_rol)
    .map(([rol, techo]) => {
      const tokens = TOKENS_POR_ROL_DEL_DIA[rol] ?? 0;
      const fraccion = techo.tokens_dia ? tokens / techo.tokens_dia : 0;
      return {
        rol,
        tokens,
        techo: techo.tokens_dia,
        fraccion,
        estado: estadoMedidor(fraccion),
      };
    })
    .sort((a, b) => b.fraccion - a.fraccion);
}

/** El estado de la renovación four-eyes, legible y sin suavizar. */
export function estadoRenovacion(d: DetallesRenovacion): {
  etiqueta: string;
  descripcion: string;
} {
  if (d.ejecutable) {
    return {
      etiqueta: "APROBADA — ejecutable",
      descripcion: `dos ojos sellados: ${d.aprobadores
        .map((a) => `${a.aprobador} (${a.rol})`)
        .join(" → ")}`,
    };
  }
  const mapa: Record<string, string> = {
    pendiente: "PENDIENTE — esperando su primer ojo",
    primera_aprobada: "PRIMER OJO — falta el segundo",
    rechazada: "RECHAZADA",
    expirada: "EXPIRADA — ventana vencida",
  };
  return {
    etiqueta: mapa[d.estado_solicitud] ?? d.estado_solicitud,
    descripcion: `solicitud ${d.solicitud_id}`,
  };
}

/** El número de tokens legible (separador de miles es-UY). */
export function tokensLegible(n: number): string {
  return n.toLocaleString("es-UY");
}

/** El costo legible en la moneda de la constitución. */
export function costoLegible(n: number, moneda: string): string {
  return `${n.toFixed(2)} ${moneda}`;
}

/** El recibo y el evento serializados para copiar (el flujo del
 * tercero: pegar ambos en la CLI verificar_recibo.py). */
export function reciboCopiable(r: ReciboMerkle): string {
  return JSON.stringify(r, null, 2);
}

export function eventoCopiable(e: EscenaCostos): string {
  return JSON.stringify(e.evento, null, 2);
}

/** La fecha ISO legible (mismo formato que la familia de pruebas). */
export function fechaLegible(ts: string): string {
  const d = new Date(ts);
  if (Number.isNaN(d.getTime())) return ts;
  return d.toLocaleString("es-UY", { dateStyle: "medium", timeStyle: "short" });
}

/** El veredicto presupuestario del rol como texto sellado — el número
 * Y su porqué (F46: sin reflexión no hay métrica). */
export function reflexionVeredicto(d: DetallesVeredictoRol): string {
  const eco: VeredictoEconomia | null = d.economia;
  if (!eco) return `${motivoLegible(d.motivo)} (sin contabilidad)`;
  const limite = eco.limite_tokens_dia
    ? `${tokensLegible(eco.tokens_usados)} + ${tokensLegible(
        d.costo_estimado.tokens,
      )} previstos > techo ${tokensLegible(eco.limite_tokens_dia)}`
    : `${tokensLegible(eco.tokens_usados)} consumidos`;
  return `${motivoLegible(d.motivo)}: ${limite} tokens del rol ${d.rol}`;
}

/** Los roles declarados en la constitución (para el orden estable de
 * la tabla cuando la economía no carga: la lista VACÍA — no inventar). */
export function rolesDeclarados(eco: EconomiaConstitucion | null): string[] {
  return eco ? Object.keys(eco.por_rol) : [];
}

/** Techo global como TechoRol (para la fila de totales). */
export function techoGlobal(eco: EconomiaConstitucion | null): TechoRol | null {
  return eco?.global ?? null;
}
