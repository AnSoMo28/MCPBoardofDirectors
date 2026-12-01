// ═══════════════════════════════════════════════════════════════
// src/features/trust/types.ts
// Fase 2.1 — Q-FE-01 · El panel de confianza (ADR-0024)
//
// El contrato EXACTO del endpoint /api/gobierno/confianza — una sola
// fuente: este archivo espeja la respuesta del backend (tests de
// contrato en ambos lados blindan el drift).
// ═══════════════════════════════════════════════════════════════

export type EstadoGuardian = "verde" | "deny" | "error" | "ausente";

export interface GuardianConfianza {
  guardian: string;
  estado: EstadoGuardian;
  version: number | null;
  sha: string | null;
  resumen: string;
  detalle: string;
}

export interface SkillsConfianza {
  version: number;
  permitido: boolean;
  verificadas: number;
  indice_sha256: string;
  resumen: string;
  fallos: { skill: string; campo: string; detalle: string }[];
}

export interface VerificacionTercero {
  bundle: string;
  arranque: string;
  recibo: string;
  nota: string;
}

export interface PanelConfianza {
  panel_version: number;
  arranque_version: number;
  accion_ledger: string;
  ts: string;
  permitido: boolean;
  resumen: string;
  guardianes: GuardianConfianza[];
  skills: SkillsConfianza;
  verificacion: VerificacionTercero;
}
