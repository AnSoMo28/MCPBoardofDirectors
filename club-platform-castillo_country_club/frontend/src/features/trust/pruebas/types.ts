// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/types.ts
// Fase 2.2 — Q-FE-02 · La pantalla de PRUEBAS (ADR-0025)
//
// El contrato EXACTO del endpoint /api/gobierno/pruebas — una sola
// fuente: este archivo espeja la respuesta del backend (tests de
// contrato en ambos lados blindan el drift).
// ═══════════════════════════════════════════════════════════════

/** Un paso del camino de inclusión Merkle (hoja→raíz). */
export interface PasoMerkle {
  hash: string;
  lado: "i" | "d";
}

/** El recibo de inclusión Merkle del veredicto — verificable offline
 * con `verificar_recibo.py` (inclusión) y `--evento` (integridad). */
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

/** El evento del ledger serializado (CLI-ready): 7 campos canónicos
 * + prev_hash + hash — lo que el tercero copia junto al recibo. */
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

/** Métrica de evals con SU reflexión verbal (F46). */
export interface MetricaEvals {
  nombre: string;
  valor: string; // Fraction exacta serializada "n/d"
  porcentaje: number;
  reflexion: string;
}

export interface DetallesRedTeam {
  permitido: boolean;
  red_team_version: number;
  probes_total: number;
  hits_total: number;
  asr_por_vector: Record<string, string>; // "LLM01" → "0/1"
  objetivo: string;
  fallos_umbral?: string[];
}

export interface DetallesOrquestado {
  permitido: boolean;
  red_team_version: number;
  cadenas_total: number;
  objetivos_logrados: number;
  asr_por_vector: Record<string, string>;
  tokens_totales: number;
  linea_base_f19: { min: string; max: string };
  fallos_umbral?: string[];
}

export interface DetallesEvals {
  permitido: boolean;
  evals_version: number;
  casos_total: number;
  genealogia_verificada: number;
  metricas: Record<string, MetricaEvals>;
  fallos_piso?: string[];
}

export type DetallesVeredicto =
  | DetallesRedTeam
  | DetallesOrquestado
  | DetallesEvals;

/** Un veredicto de la familia 6.x: el número Y su recibo. */
export interface VeredictoFamiliaUI {
  accion: string;
  seq: number;
  hash: string;
  resumen: string;
  recibo: ReciboMerkle | null;
  detalles: DetallesVeredicto;
  evento: EventoLedger;
}

export interface PanelPruebas {
  pruebas_version: number;
  ts: string;
  epoca: {
    eventos: number;
    raiz: string;
  };
  familia: VeredictoFamiliaUI[];
  verificacion: {
    recibo: string;
    nota: string;
  };
}
