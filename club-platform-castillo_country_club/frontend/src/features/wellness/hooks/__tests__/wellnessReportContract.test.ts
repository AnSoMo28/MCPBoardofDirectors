// src/features/wellness/hooks/__tests__/wellnessReportContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL WIRE — wellness_report (G71 · F5)
//
// Reproducido del F12 del propietario: "Sin datos de bienestar"
// al elegir cualquier familia en dev. El hook lee
// report.data?.data pero el MOCK devolvía el payload PLANO
// (sin sobre) → undefined eterno → EmptyState. La 4ª capa del
// seam (G55 listas, G56 objetos, G57 mocks — esta: el SOBRE).
//
// Este contrato congela:
//   1. el wire del BACKEND (agents/wellness.py:467 — data:{...},
//      breakdown con activity_type/total_minutes/total_calories)
//   2. el wire del MOCK (factories.ts createWellnessReport —
//      G71·F5 alineado al MISMO sobre y dialecto)
//   3. la aserción de lectura del hook: data.data existe en ambos
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { createWellnessReport } from "@/shared/mocks/factories";
import type { wellness_report_Contract } from "@/shared/mocks/contracts";

/* ── Fixture: el wire del BACKEND, verbatim del agente ──
 * agents/wellness.py wellness_report → {
 *   status, message, data: report.model_dump(), period } */
const BACKEND_WIRE = {
  status: "success",
  message: "🏃 8 actividades, 570 minutos, 3675 calorías quemadas. Actividad favorita: gym.",
  data: {
    period_start: "2026-11-15",
    period_end: "2026-12-15",
    total_activities: 8,
    total_minutes: 570,
    total_calories: 3675,
    most_frequent_activity: "gym",
    activity_breakdown: [
      {
        activity_type: "gym",
        count: 4,
        total_minutes: 260,
        total_calories: 1900,
      },
      {
        activity_type: "swimming",
        count: 4,
        total_minutes: 310,
        total_calories: 1775,
      },
    ],
    goals_summary: { active: 2, completed: 1 },
    streak_days: 6,
    summary: "🏃 8 actividades…",
  },
  period: "2026-11-15 a 2026-12-15",
} as const;

describe("contrato wellness_report — el sobre (G71·F5)", () => {
  it("el BACKEND envuelve el reporte bajo data (agents/wellness.py)", () => {
    const wire = BACKEND_WIRE as unknown as wellness_report_Contract;
    // la lectura del hook: report.data?.data — si el sobre
    // desaparece, el dashboard cae a "Sin datos" de nuevo.
    expect(wire.data).toBeDefined();
    expect(wire.data.total_activities).toBe(8);
    expect(wire.data.activity_breakdown[0].activity_type).toBe("gym");
  });

  it("el MOCK habla el MISMO sobre (factories.ts createWellnessReport)", () => {
    const mockWire = createWellnessReport();
    expect(mockWire.status).toBe("success");
    expect(mockWire.data).toBeDefined();
    expect(typeof mockWire.data.total_activities).toBe("number");
    expect(mockWire.data.total_activities).toBeGreaterThan(0);
  });

  it("el MOCK breakdown habla el dialecto del backend (activity_type)", () => {
    const mockWire = createWellnessReport();
    for (const item of mockWire.data.activity_breakdown) {
      expect(item.activity_type).toBeTruthy();
      expect(item.count).toBeGreaterThan(0);
      // FamilyMap dibuja "{count}x · {total_minutes}min" — sin
      // total_minutes la fila queda "NaNmin".
      expect(item.total_minutes).toBeGreaterThan(0);
      expect(item.percentage).toBeGreaterThan(0);
    }
  });

  it("el reporte sobrevive el unwrap del hook en ambos wires", () => {
    // exactamente lo que hace useWellnessQueries:
    // const reportData = report.data?.data
    const fromBackend = (BACKEND_WIRE as { data?: { data?: unknown } }).data;
    const fromMock = createWellnessReport().data;
    expect(fromBackend).toBeDefined();
    expect(fromMock).toBeDefined();
    expect(fromMock.total_minutes).toBeGreaterThan(0);
  });
});
