// src/features/wellness/hooks/__tests__/wellnessRecsContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL WIRE — wellness_recommendations (G57 · fix 16)
//
// Reproducido en vivo: "recs.filter is not a function" en
// WellnessDashboard:97. El backend manda data:[Rec[]] (con
// priority), el MOCK dev manda data:{recommendations:[…]} (sin
// priority) — dos shapes, un solo consumidor que filtra.
// Este contrato congela ambos y el normalizador del hook.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import type { WellnessRecommendation } from "../../types";

/* ── Fixture: el wire del BACKEND (agents/wellness.py:354) ── */

const BACKEND_WIRE = {
  status: "success",
  message: "💡 2 recomendaciones para ti. ⚡ 1 de alta prioridad.",
  data: [
    {
      category: "mind_body",
      title: "Meditación",
      description: "0 minutos de mindfulness",
      priority: "high",
      related_class_id: "cls-001",
    },
    {
      category: "variety",
      title: "Natación",
      description: "1x/semana insuficiente",
      priority: "low",
      related_class_id: "cls-002",
    },
  ],
  total: 2,
} as const;

/* ── Fixture: el wire del MOCK dev (factories.ts:1204) ── */

const MOCK_WIRE = {
  status: "success",
  message: "💡 4 recomendaciones para ti. ⚡ 1 de alta prioridad.",
  data: {
    recommendations: [
      {
        id: "rec-well-001",
        activity: "Meditación",
        reason: "Alta actividad física pero 0 minutos de mindfulness.",
        match_score: 92,
        priority: "high", // G57·fix16 — el mock gana el campo que el UI filtra
        schedule_suggestion: "Martes y jueves 7:00 AM",
        category: "mind_body",
      },
      {
        id: "rec-well-002",
        activity: "Natación",
        reason: "Insuficiente para beneficio cardiovascular.",
        match_score: 78,
        priority: "medium", // G57·fix16
        schedule_suggestion: "Jueves 6:00 PM",
        category: "variety",
      },
    ],
  },
  total: 2,
} as const;

/**
 * El normalizador del hook (useWellnessQueries), replicado aquí
 * como contrato testeable sin React: SIEMPRE devuelve array.
 */
function normalizeRecommendations(
  wire: typeof BACKEND_WIRE | typeof MOCK_WIRE | undefined,
): WellnessRecommendation[] {
  const raw = wire?.data;
  if (Array.isArray(raw)) return raw as WellnessRecommendation[];
  return (raw as { recommendations?: WellnessRecommendation[] })
    ?.recommendations ?? [];
}

describe("contrato del wire — wellness recommendations (fix 16)", () => {
  it("el BACKEND manda data como ARRAY con priority", () => {
    expect(Array.isArray(BACKEND_WIRE.data)).toBe(true);
    expect(BACKEND_WIRE.data[0].priority).toBe("high");
  });

  it("el MOCK manda data como OBJETO con recommendations — la trampa original", () => {
    expect(Array.isArray(MOCK_WIRE.data)).toBe(false);
    expect((MOCK_WIRE.data as { recommendations: unknown }).recommendations).toBeDefined();
  });

  it("REGRESIÓN: el normalizador deglute el wire del BACKEND → array", () => {
    const recs = normalizeRecommendations(BACKEND_WIRE);
    expect(Array.isArray(recs)).toBe(true);
    expect(recs).toHaveLength(2);
    expect(recs.filter((r) => r.priority === "high")).toHaveLength(1);
  });

  it("REGRESIÓN: el normalizador deglute el wire del MOCK → array (el crash muere)", () => {
    const recs = normalizeRecommendations(MOCK_WIRE);
    expect(Array.isArray(recs)).toBe(true);
    expect(recs.filter((r) => r.priority === "high")).toHaveLength(1);
    expect(() => recs.filter((r) => r.priority === "high")).not.toThrow();
  });

  it("wire ausente → array vacío, jamás undefined", () => {
    expect(normalizeRecommendations(undefined)).toEqual([]);
  });
});
