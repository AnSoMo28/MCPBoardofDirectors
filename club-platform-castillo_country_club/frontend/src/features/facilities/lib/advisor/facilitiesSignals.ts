// src/features/facilities/lib/advisor/facilitiesSignals.ts
// ═══════════════════════════════════════════════════════════
// FACILITIES ADVISOR — Signal Definitions (módulo HOJA)
//
// G55 · fix 8 — rompe el ciclo de importación que mataba la
// página Facilities en el navegador:
//
//   facilitiesRules.ts  ──import signals──▶  facilitiesAdvisorConfig.ts
//        ▲                                          │
//        └───────────import FACILITIES_RULES────────┘
//
// El config importa el array de reglas para registrarlas; las
// reglas importaban las señales desde el config y las usaban a
// NIVEL DE MÓDULO (emitSignals: [FAC_OCCUPANCY_CRITICAL] en el
// inicializador de FR2). Con el ciclo, si la evaluación entraba
// por el config (chunk lazy de la ruta), sus exports aún estaban
// en TDZ cuando las reglas ejecutaban su body → ReferenceError
// "Cannot access 'FAC_OCCUPANCY_CRITICAL' before initialization".
// Vitest no lo veía porque importa las reglas como entrada
// directa (otro orden de módulos — el seam descubierto).
//
// La cura: las señales viven en este módulo hoja (cero imports
// del feature) y AMBOS lados las importan de aquí. El config
// sigue siendo el único punto de registro; las reglas dejan de
// depender de él.
//
// Movidas verbatim desde facilitiesAdvisorConfig.ts §1 (Phase 32).
// ═══════════════════════════════════════════════════════════

import type { AIDomain } from "@/shared/types/ai-intelligence";
import type { SignalDefinition } from "@/shared/lib/advisor-engine";

export const FAC_COMPONENT_FAILURE: SignalDefinition = {
  id: "fac_component_failure",
  targetDomains: ["global", "engagement", "communication"] as AIDomain[],
  defaultSeverity: "critical",
  label: "Component failure predicted in facility",
  ttl: 600_000, // 10 min — failure predictions are urgent
};

export const FAC_COMFORT_CASCADE: SignalDefinition = {
  id: "fac_comfort_cascade",
  targetDomains: ["global", "engagement", "satisfaction"] as AIDomain[],
  defaultSeverity: "high",
  label: "Systemic comfort degradation across multiple facilities",
  ttl: 300_000,
};

export const FAC_REVENUE_DECLINE: SignalDefinition = {
  id: "fac_revenue_decline",
  targetDomains: ["global", "financial"] as AIDomain[],
  defaultSeverity: "high",
  label: "Facility revenue declining beyond threshold",
  ttl: 300_000,
};

export const FAC_OCCUPANCY_CRITICAL: SignalDefinition = {
  id: "fac_occupancy_critical",
  targetDomains: ["global", "engagement"] as AIDomain[],
  defaultSeverity: "high",
  label: "Facility at critical occupancy levels",
  ttl: 120_000, // 2 min — occupancy changes fast
};

export const FAC_CROSS_DOMAIN_IMPACT: SignalDefinition = {
  id: "fac_cross_domain_impact",
  targetDomains: ["global"] as AIDomain[],
  defaultSeverity: "medium",
  label: "Facility state impacting other domains",
  ttl: 300_000,
};
