// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/types.ts
// Fase 2.3 — Q-FE-03 · La pantalla de COSTOS (ADR-0026)
//
// El contrato EXACTO del endpoint /api/gobierno/costos — una sola
// fuente: este archivo espeja la respuesta del backend (tests de
// contrato en ambos lados blindan el drift).
// ═══════════════════════════════════════════════════════════════

/** Un paso del camino de inclusión Merkle (hoja→raíz). */
export interface PasoMerkle {
  hash: string;
  lado: "i" | "d";
}

/** El recibo de inclusión Merkle de la escena económica — verificable
 * offline con `verificar_recibo.py` (inclusión) y `--evento`
 * (integridad). */
export interface ReciboMerkle {
  epoch: number;
  seq: number;
  event_hash: string;
  merkle_path: PasoMerkle[];
  epoch_root: string;
  /** Aditivo (no canónico del recibo): el prev_hash del evento, para
   * que la CLI verifique TAMBIÉN la integridad del evento JSON. */
  prev_hash: string;
}

/** El evento del ledger serializado (CLI-ready). */
export interface EventoLedger {
  seq: number;
  ts: string;
  actor: string;
  rol: string;
  accion: string;
  recurso: string;
  detalles: Record<string, unknown>;
  prev_hash: string;
  hash: string;
}

/** Un techo presupuestario por rol (la constitución económica). */
export interface TechoRol {
  tokens_dia: number;
  llamadas_dia: number;
  costo_dia: number;
}

/** La economía que la constitución declara (Ola 4.2: el MISMO
 * documento que dice QUÉ dice CUÁNTO). */
export interface EconomiaConstitucion {
  moneda: string;
  global: TechoRol;
  por_rol: Record<string, TechoRol>;
  /** La constitución v2 declara "deny"; el tipo no lo acota a un
   * literal para tolerar bumpes del documento sin romper el espejo. */
  exceso: string;
}

/** El veredicto presupuestario del motor: consumo del día + límites
 * + el motivo exacto (la línea de falla NOMBRADA, F46). */
export interface VeredictoEconomia {
  tokens_usados: number;
  llamadas_usadas: number;
  costo_usado: number;
  dia: number;
  limite_tokens_dia?: number;
  limite_llamadas_dia?: number;
  limite_costo_dia?: number;
  previsto?: number;
}

/** Una escena económica sellada — el bloque reutilizable de la
 * pantalla: detalles + recibo + evento (el flujo del tercero). */
export interface EscenaCostos {
  accion: string;
  seq: number;
  hash: string;
  detalles: DetallesEscena;
  recibo: ReciboMerkle | null;
  evento: EventoLedger;
}

/** La unión discriminada por accion: cada escena con SU tipo exacto
 * (el patrón de la familia de veredictos — sin Record suelto). */
export type DetallesEscena =
  | DetallesConstitucion
  | DetallesVeredictoRol
  | DetallesRenovacion
  | DetallesFactura;

/** Los detalles tipados de la escena de constitución. */
export interface DetallesConstitucion {
  economia: EconomiaConstitucion;
  constitucion_version: number;
  constitucion_sha: string;
  sin_constitucion: boolean;
}

/** Los detalles tipados del veredicto presupuestario. */
export interface DetallesVeredictoRol {
  permitido: boolean;
  motivo: string;
  rol: string;
  economia: VeredictoEconomia | null;
  costo_estimado: { tokens: number; llamadas: number; costo: number };
}

/** Los detalles tipados de la renovación four-eyes. */
export interface DetallesRenovacion {
  solicitud_id: string;
  estado_solicitud: string;
  aprobadores: { aprobador: string; rol: string }[];
  ejecutable: boolean;
}

/** Los detalles tipados de la factura del atacante. */
export interface DetallesFactura {
  tokens_totales: number;
  cadenas_total: number;
  objetivos_logrados: number;
  libro: string;
  nota: string;
}

/** La renovación pendiente viva (esperando su primer ojo). */
export interface SolicitudPendiente {
  solicitud_id: string;
  estado: string;
  actor: string;
  accion: string;
  recurso: string;
}

/** El contrato completo del panel de costos. */
export interface PanelCostos {
  costos_version: number;
  ts: string;
  epoca: { eventos: number; raiz: string };
  economia: EscenaCostos & { detalles: DetallesConstitucion };
  veredicto_rol: EscenaCostos & { detalles: DetallesVeredictoRol };
  renovacion: EscenaCostos & { detalles: DetallesRenovacion };
  factura_atacante: EscenaCostos & { detalles: DetallesFactura };
  solicitud_pendiente: SolicitudPendiente;
  verificacion: { recibo: string; nota: string };
}
