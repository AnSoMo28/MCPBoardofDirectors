// src/features/cultural/hooks/__tests__/culturalPydanticContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL WIRE — cultural summary/analytics (G56 · fix 11)
//
// Congela los DOS shapes que cultural_social_agent.py envía de
// verdad para los tools de objeto:
//   - ÉXITO: model_dump() del Pydantic — objeto PLANO con
//     status:"success" como campo propio + TODOS los arrays
//     (category_performance, venue_utilization, …).
//   - ERROR (except): sobre mínimo {"status":"error","message"}
//     SIN ningún array — el objeto truthy que reventaba
//     rule1_diversity con "Cannot read properties of undefined
//     (reading 'length')".
//
// El crash: el hook hacía cast ciego
// `analyticsQuery.data as CulturalAnalytics` — el sobre de error
// pasaba el guard `!analytics` y cats.length explotaba.
// El adaptador unwrapPydantic cierra la puerta.
//
// Fuente: club_mcp/agents/cultural_social_agent.py líneas
// 1429-1467 (analytics) y 1598-1625 (summary) @ 709af85.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { unwrapPydantic } from "../adaptCulturalWire";
import type { CulturalAnalytics, CulturalSummary } from "../../types";

/* ── Fixture: analytics de ÉXITO — model_dump serializado real ── */

const WIRE_ANALYTICS_SUCCESS: CulturalAnalytics = {
  status: "success",
  message: "📊 Análisis cultural: 3 categorías, 2 venues, 2 tipos de entretenimiento",
  category_performance: [
    {
      category: "gastronomy",
      event_count: 2,
      total_attendance: 130,
      total_budget: 800_000,
      avg_attendance: 65,
      avg_budget_per_event: 400_000,
      engagement_score: 100,
    },
  ],
  venue_utilization: [
    {
      venue: "Terraza Principal",
      venue_type: "outdoor",
      total_bookings: 4,
      total_guests: 180,
      avg_guests: 45,
      total_budget: 1_500_000,
      utilization_rate: 66.7,
    },
  ],
  entertainment_roi: [
    {
      entertainment_type: "live_music",
      total_acts: 3,
      contracted: 1,
      contracted_rate: 33.3,
      total_cost: 900_000,
      avg_cost: 300_000,
      total_duration: 240,
      cost_per_minute: 3_750,
    },
  ],
  attendance_trend: "stable",
  attendance_trend_pct: 0,
  avg_attendance_30d: 42.5,
  total_events_30d: 6,
  total_budget_planned: 3_200_000,
  total_budget_spent: 2_100_000,
  budget_utilization_pct: 65.6,
  budget_variance_pct: -34.4,
  seasonal_patterns: [],
  current_season: "",
  total_programs: 2,
  active_programs: 1,
  avg_enrollment_pct: 55,
  programs_below_threshold: 0,
  total_exhibitions: 1,
  active_exhibitions: 1,
  avg_exhibition_duration_days: 21,
  exhibitions_with_reception_pct: 100,
  cross_domain_signals: ["Sin programas gastronómicos"],
};

/* ── Fixture: el sobre de ERROR del except — SIN arrays ── */

const WIRE_ANALYTICS_ERROR = {
  status: "error",
  message: "Error en análisis cultural: boom",
} as const;

const WIRE_SUMMARY_ERROR = {
  status: "error",
  message: "Error en resumen cultural: boom",
} as const;

/* ── Fixture: summary de ÉXITO (campos clave) ── */

const WIRE_SUMMARY_SUCCESS = {
  status: "success",
  message: "🎭 Resumen cultural: 4 eventos próximos, 1 exposiciones activas",
  upcoming_events_30d: 4,
  active_exhibitions: 1,
  active_programs: 1,
  total_entertainment_acts: 3,
  total_budget: 3_200_000,
  budget_utilized_pct: 0,
  cultural_health_score: 62,
  health_level: "fair",
  events_this_week: 0,
  events_next_week: 0,
} as const;

describe("contrato del wire — cultural summary/analytics (fix 11)", () => {
  it("el sobre de ERROR del except NO lleva los arrays (la trampa original)", () => {
    expect(WIRE_ANALYTICS_ERROR).not.toHaveProperty("category_performance");
    expect(WIRE_ANALYTICS_ERROR).not.toHaveProperty("venue_utilization");
    expect(WIRE_ANALYTICS_ERROR).not.toHaveProperty("entertainment_roi");
    expect(WIRE_SUMMARY_ERROR).not.toHaveProperty("upcoming_events_30d");
  });

  it("el sobre de error ES truthy — por eso el cast ciego pasaba el guard", () => {
    expect(Boolean(WIRE_ANALYTICS_ERROR)).toBe(true);
  });

  it("unwrapPydantic: éxito → el objeto completo (status success dentro)", () => {
    const analytics = unwrapPydantic<CulturalAnalytics>(WIRE_ANALYTICS_SUCCESS);
    expect(analytics).toBeDefined();
    expect(analytics?.status).toBe("success");
    expect(analytics?.category_performance).toHaveLength(1);
    expect(analytics?.venue_utilization).toHaveLength(1);
  });

  it("unwrapPydantic: sobre de error → undefined (jamás un objeto sin arrays)", () => {
    const analytics = unwrapPydantic<CulturalAnalytics>(WIRE_ANALYTICS_ERROR);
    expect(analytics).toBeUndefined();
  });

  it("unwrapPydantic: summary de error → undefined", () => {
    const summary = unwrapPydantic<CulturalSummary>(WIRE_SUMMARY_ERROR);
    expect(summary).toBeUndefined();
  });

  it("unwrapPydantic: summary de éxito → el objeto", () => {
    const summary = unwrapPydantic<CulturalSummary>(WIRE_SUMMARY_SUCCESS);
    expect(summary?.upcoming_events_30d).toBe(4);
  });

  it("unwrapPydantic: undefined (cargando) → undefined", () => {
    expect(unwrapPydantic<CulturalAnalytics>(undefined)).toBeUndefined();
  });

  it("unwrapPydantic: null → undefined (defensa extra del seam)", () => {
    expect(unwrapPydantic<CulturalAnalytics>(null)).toBeUndefined();
  });

  it("REGRESIÓN: rule1_diversity ya no puede recibir el sobre de error", () => {
    // Simula el fluze exacto del hook post-fix: el sobre de error
    // se vuelve undefined ANTES de llegar a los guards del advisor.
    const analytics = unwrapPydantic<CulturalAnalytics>(WIRE_ANALYTICS_ERROR);
    const guard = !analytics ? [] : [analytics];
    // El advisor solo corre con objetos completos — con el sobre
    // de error produce lista vacía, la página muestra "cargando".
    expect(guard).toHaveLength(0);
  });
});
