// src/features/cultural/hooks/__tests__/culturalMockWireContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DE LA TERCERA CAPA — el wire del MOCK dev (G57 · fix 11b)
//
// La G56 congeló el wire del BACKEND (Pydantic plano). Pero en
// dev-mock el registry sirve OTRO shape: get_cultural_analytics
// envuelve TODO bajo `data` ({status, message, data:{…}}) — y el
// unwrapPydantic de la G56 devolvía el sobre exterior tal cual
// (tiene status:"success"), así que analytics.category_performance
// seguía undefined y rule1_diversity REVENTABA (reproducido en
// vivo: TypeError reading 'length' @ CulturalDashboard).
//
// Este contrato congela los DOS shapes y exige que el unwrap
// deglute ambos + el probe de contrato mínimo.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { unwrapPydantic } from "../adaptCulturalWire";
import type { CulturalAnalytics } from "../../types";

/* ── Fixture: el wire del MOCK dev (factories.ts:12637) ── */

const MOCK_WIRE = {
  status: "success",
  message: "📊 Análisis cultural: 6 categorías, 6 venues, 5 tipos de entretenimiento.",
  data: {
    category_performance: [
      { category: "music", event_count: 3, total_attendance: 120, avg_attendance: 40,
        total_budget: 3_100_000, avg_budget_per_event: 1_033_333, engagement_score: 82 },
    ],
    venue_utilization: [],
    entertainment_roi: [],
    attendance_trend: "up",
    attendance_trend_pct: 12.5,
    avg_attendance_30d: 75,
    total_events_30d: 3,
    total_budget_planned: 35_000_000,
    total_budget_spent: 22_500_000,
    budget_utilization_pct: 64.3,
    budget_variance_pct: -15.2,
    seasonal_patterns: [],
    current_season: "Invierno 2026",
    total_programs: 4,
    active_programs: 2,
    avg_enrollment_pct: 72.8,
    programs_below_threshold: 0,
    total_exhibitions: 3,
    active_exhibitions: 1,
    avg_exhibition_duration_days: 30.3,
    exhibitions_with_reception_pct: 66.7,
    cross_domain_signals: ["Alta demanda en gastronomía"],
  },
} as const;

/* ── Fixture: el wire del BACKEND (G56 congelado) ── */

const BACKEND_WIRE = {
  status: "success",
  message: "📊 Análisis cultural: 3 categorías, 2 venues, 2 tipos",
  category_performance: [
    { category: "gastronomy", event_count: 2, total_attendance: 130, total_budget: 800_000,
      avg_attendance: 65, avg_budget_per_event: 400_000, engagement_score: 100 },
  ],
  venue_utilization: [],
  entertainment_roi: [],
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
  cross_domain_signals: [],
} as const;

const ERROR_ENVELOPE = {
  status: "error",
  message: "Error en análisis cultural: boom",
} as const;

describe("contrato tercera capa — mock dev vs backend (fix 11b)", () => {
  it("el MOCK envuelve bajo 'data' — el shape que la G56 no desenvolvía", () => {
    const wire = MOCK_WIRE as unknown as Record<string, unknown>;
    expect(wire.data).toBeDefined();
    expect((wire.data as Record<string, unknown>).category_performance).toBeDefined();
    expect(wire.category_performance).toBeUndefined();
  });

  it("REGRESIÓN: unwrapPydantic desenvuelve el sobre del MOCK", () => {
    const analytics = unwrapPydantic<CulturalAnalytics>(
      MOCK_WIRE,
      "category_performance",
    );
    expect(analytics).toBeDefined();
    expect(analytics?.category_performance).toHaveLength(1);
    expect(analytics?.category_performance[0]?.category).toBe("music");
  });

  it("REGRESIÓN: el wire del BACKEND plano sigue desenvolviendo", () => {
    const analytics = unwrapPydantic<CulturalAnalytics>(
      BACKEND_WIRE,
      "category_performance",
    );
    expect(analytics?.category_performance).toHaveLength(1);
    expect(analytics?.venue_utilization).toEqual([]);
  });

  it("el sobre de error → undefined (la cura G56 conservada)", () => {
    expect(
      unwrapPydantic<CulturalAnalytics>(ERROR_ENVELOPE, "category_performance"),
    ).toBeUndefined();
  });

  it("el probe: un objeto success SIN la clave sonda → undefined (contrato roto audible)", () => {
    const wireRoto = { status: "success", message: "shape inesperado" };
    expect(
      unwrapPydantic<CulturalAnalytics>(wireRoto, "category_performance"),
    ).toBeUndefined();
  });

  it("mock con data.status error → undefined también", () => {
    const mockError = { status: "success", data: { status: "error", message: "boom" } };
    expect(
      unwrapPydantic<CulturalAnalytics>(mockError, "category_performance"),
    ).toBeUndefined();
  });
});
