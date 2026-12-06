// src/features/facilities/lib/advisor/facilitiesAdvisorConfig.ts
// ═══════════════════════════════════════════════════════════════
// FACILITIES ADVISOR — Engine Configuration
//
// AdvisorConfig<FacilitiesContext> that plugs into the generic
// Advisor Engine. Pattern: identical to Financial.
//
// Contains:
//   - FACILITIES_ADVISOR_CONFIG: full engine config
//   - FACILITIES_HEALTH_FACTORS: 5 health score factors
//   - Signal definitions for cross-domain communication
//
// Created: Phase 32 — Facilities Advisor Integration
// ═══════════════════════════════════════════════════════════════

import type {
  AdvisorConfig,
  HealthFactorDef,
} from "@/shared/lib/advisor-engine";

import type { FacilitiesContext } from "./facilitiesContext";
import { buildFacilitiesCtx } from "./facilitiesContext";
import { FACILITIES_RULES } from "./facilitiesRules";

// G55 · fix 8 — las definiciones de señales viven ahora en el
// módulo HOJA facilitiesSignals.ts (cero imports del feature) y
// se re-exportan desde aquí para no romper los consumers
// existentes (hooks, index.ts). Esto rompe el ciclo
// config↔reglas que mataba la página Facilities en runtime
// (TDZ sobre FAC_OCCUPANCY_CRITICAL cuando el chunk lazy de la
// ruta entraba por este archivo). Las reglas importan las
// señales DIRECTO del módulo hoja, no de aquí.
import {
  FAC_COMPONENT_FAILURE,
  FAC_COMFORT_CASCADE,
  FAC_REVENUE_DECLINE,
  FAC_OCCUPANCY_CRITICAL,
  FAC_CROSS_DOMAIN_IMPACT,
} from "./facilitiesSignals";

export {
  FAC_COMPONENT_FAILURE,
  FAC_COMFORT_CASCADE,
  FAC_REVENUE_DECLINE,
  FAC_OCCUPANCY_CRITICAL,
  FAC_CROSS_DOMAIN_IMPACT,
};

// ═══════════════════════════════════════════════════════════════
// SECTION 1 — SIGNAL DEFINITIONS
//
// (Definitions moved to facilitiesSignals.ts — leaf module.
//  Re-exported above for backwards compatibility.)
//
// Consumed by:
//   - Global Advisor: systemic risk assessment
//   - Communication Advisor: member notification drafting
//   - Engagement Advisor: health score impact
//   - Recommendation Advisor: alternative suggestions
// ═══════════════════════════════════════════════════════════════

/** All Facility signal definitions — for registration and reference. */
export const FACILITIES_SIGNALS = [
  FAC_COMPONENT_FAILURE,
  FAC_COMFORT_CASCADE,
  FAC_REVENUE_DECLINE,
  FAC_OCCUPANCY_CRITICAL,
  FAC_CROSS_DOMAIN_IMPACT,
] as const;

// ═══════════════════════════════════════════════════════════════
// SECTION 2 — HEALTH SCORE FACTORS
//
// 5 factors that compose the Facilities health score.
// Weights sum to 1.0.
//
// Pattern: identical to FINANCIAL_HEALTH_FACTORS.
// ═══════════════════════════════════════════════════════════════

export const FACILITIES_HEALTH_FACTORS: HealthFactorDef<FacilitiesContext>[] = [
  {
    id: "utilization_health",
    label: "Utilización de espacios",
    compute: (ctx) => {
      if (ctx.utilization === null) return 50;
      const pct = ctx.utilization.overall_utilization_pct;
      // Optimal range: 50-80%. Below 30% or above 90% is unhealthy.
      if (pct >= 50 && pct <= 80) return 80 + ((80 - Math.abs(pct - 65)) / 15) * 20;
      if (pct < 50) return Math.max(20, pct * 1.6);
      return Math.max(30, 100 - (pct - 80) * 2);
    },
    weight: 0.25,
  },
  {
    id: "comfort_health",
    label: "Confort general",
    compute: (ctx) => ctx.avgComfortScore,
    weight: 0.25,
  },
  {
    id: "maintenance_health",
    label: "Estado de mantenimiento",
    compute: (ctx) => {
      // Start at 100, deduct for overdue and critical components
      let score = 100;
      score -= ctx.overdueMaintenanceCount * 12;
      score -= ctx.criticalComponentCount * 15;
      if (ctx.nearestFailureDays >= 0 && ctx.nearestFailureDays <= 14) {
        score -= 20;
      }
      return Math.max(0, Math.min(100, score));
    },
    weight: 0.25,
  },
  {
    id: "revenue_health",
    label: "Salud de revenue por espacio",
    compute: (ctx) => {
      if (ctx.totalRevenuePerMonth <= 0) return 50;
      // Penalize declining revenue facilities
      const declineRatio =
        Object.keys(ctx.revenueModels).length > 0
          ? ctx.decliningRevenueCount / Object.keys(ctx.revenueModels).length
          : 0;
      return Math.max(0, Math.min(100, 100 - declineRatio * 100));
    },
    weight: 0.15,
  },
  {
    id: "inspection_health",
    label: "Cumplimiento de inspecciones",
    compute: (ctx) => {
      if (ctx.inspections.length === 0) return 60; // No data → neutral
      const recent = ctx.inspections.filter((i) => {
        const daysSince = Math.floor(
          (Date.now() - new Date(i.inspection_date).getTime()) / 86_400_000,
        );
        return daysSince <= 90;
      });
      const passRate =
        recent.length > 0
          ? recent.filter((i) => i.result === "pass").length / recent.length
          : 0;
      return Math.round(passRate * 100);
    },
    weight: 0.10,
  },
];

// ═══════════════════════════════════════════════════════════════
// SECTION 3 — ENGINE CONFIGURATION
//
// The AdvisorConfig that plugs into useAdvisorEngine().
// ═══════════════════════════════════════════════════════════════

export const FACILITIES_ADVISOR_CONFIG: AdvisorConfig<FacilitiesContext> = {
  domain: "facilities",
  buildCtx: (rawData, signals) => buildFacilitiesCtx(rawData, signals ? [...signals] : undefined),
  rules: FACILITIES_RULES,
  healthFactors: FACILITIES_HEALTH_FACTORS,
};