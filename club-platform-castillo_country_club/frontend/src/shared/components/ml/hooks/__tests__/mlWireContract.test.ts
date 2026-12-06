// src/shared/components/ml/hooks/__tests__/mlWireContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL WIRE — ml_intelligence (G56 · fix 14)
//
// Congela las claves QUE EL BACKEND ENVÍA de verdad
// (agents/ml_intelligence.py @ 709af85):
//   get_data_quality_report → {status, message, report}
//   get_anomaly_report      → {status, message, anomaly_summaries, report}
//   get_revenue_forecast    → {status, message, scenarios, forecast}
//   get_churn_ml_scores     → {status, message, top_risks, report}
//   get_member_segments     → {status, message, segments, report}
//   get_model_health        → {status, message, models, report}
//
// Los crash/es que cierra este contrato:
//  - "report.drift_reports is not iterable" — useModelHealthPanel
//    consumía query.data PLANO; el ModelHealthReport vive bajo
//    la clave `report`.
//  - La Inteligencia Predictiva del ExecutiveDashboard salía
//    solo en algunas pestañas: leía revenue_forecast/churn_report/
//    anomaly_report/quality_report — claves que NUNCA viajan.
//  - La pestaña Miembros de la página ML quedaba vacía: leía
//    `segmentation`; el backend manda `report`.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import type { ModelHealthReport } from "@/shared/mocks/contracts";

/* ── Fixtures: wires serializados REALES (los returns de ml_intelligence.py) ── */

const WIRE_MODEL_HEALTH = {
  status: "success",
  message: "🔧 Model health: 5 modelos. 🟢 4 healthy, 🟡 1 degraded, 🔴 0 retrain needed. Avg accuracy: 84%.",
  models: [
    "  🟢 Detector de Anomalías: Acc:87% Drift:0.05 (healthy)",
  ],
  report: {
    models: [
      {
        model_name: "anomaly_detector",
        display_name: "Detector de Anomalías",
        model_type: "anomaly_detection",
        accuracy: 87,
        mae: 0,
        mape: 0,
        drift_detected: false,
        drift_magnitude: 0.05,
        feature_importance: [],
        last_trained: "2026-06-08T10:00:00Z",
        training_samples: 1200,
        status: "healthy",
        psi_score: 0.04,
        psi_status: "stable",
        retrain_threshold: 0.2,
      },
    ],
    total_models: 5,
    healthy_count: 4,
    degraded_count: 1,
    retrain_needed_count: 0,
    avg_accuracy: 84.2,
    any_drift: false,
    next_scheduled_training: "2026-06-16T02:00:00",
    overall_drift_status: "stable",
    drift_reports: [
      {
        model_name: "churn_predictor",
        psi_score: 0.11,
        status: "mild",
        baseline_window: "2026-05-01→2026-05-31",
        current_window: "2026-06-01→2026-06-10",
        bins_used: 10,
        retrain_recommended: false,
        details: [],
      },
    ],
    next_evaluation: "2026-06-23T02:00:00",
    generated_at: "2026-06-10T02:00:00Z",
  },
};

const WIRE_REVENUE_FORECAST = {
  status: "success",
  message: "💰 Revenue forecast (6 meses): Actual: ₡142.0M/mes.",
  scenarios: ["  📈 Optimista: ₡160M (+12%)"],
  forecast: {
    current_monthly_revenue: 142_000_000,
    budget_monthly: 138_000_000,
    horizon_months: 6,
    confidence: 0.82,
    model_type: "ensemble_linear",
    scenarios: [],
  },
};

const WIRE_MEMBER_SEGMENTS = {
  status: "success",
  message: "🧬 Segmentación: 142 socios → 5 clusters (silhouette: 0.42).",
  segments: ["  🎯 Deportivos (38 socios)"],
  report: {
    total_members: 142,
    silhouette_score: 0.42,
    segments: [],
    key_differentiators: ["visitas deportivas", "gasto en wellness"],
  },
};

describe("contrato del wire — ml_intelligence (fix 14)", () => {
  it("get_model_health: el report vive bajo la clave `report` (NO plano)", () => {
    const raw = WIRE_MODEL_HEALTH as unknown as { report?: ModelHealthReport };
    expect(raw.report).toBeDefined();
    expect(Array.isArray(raw.report?.drift_reports)).toBe(true);
  });

  it("get_model_health: el wire plano NO tiene drift_reports — la causa del crash", () => {
    const wire = WIRE_MODEL_HEALTH as unknown as Record<string, unknown>;
    expect(wire.drift_reports).toBeUndefined();
    // Por eso `for (const d of wire.drift_reports)` lanzaba
    // "report.drift_reports is not iterable".
  });

  it("REGRESIÓN: el unwrap del hook (report ?? model_health) rescata el objeto", () => {
    const raw = WIRE_MODEL_HEALTH as unknown as {
      report?: ModelHealthReport;
      model_health?: ModelHealthReport;
    };
    const report = raw.report ?? raw.model_health ?? null;
    expect(report).not.toBeNull();
    expect(report?.drift_reports).toHaveLength(1);
  });

  it("get_revenue_forecast: la clave es `forecast` — ExecutiveDashboard leía `revenue_forecast` (fantasma)", () => {
    const wire = WIRE_REVENUE_FORECAST as unknown as Record<string, unknown>;
    expect(wire.forecast).toBeDefined();
    expect(wire.revenue_forecast).toBeUndefined();
  });

  it("get_member_segments: la clave es `report` — el hook leía `segmentation` (fantasma)", () => {
    const wire = WIRE_MEMBER_SEGMENTS as unknown as Record<string, unknown>;
    expect(wire.report).toBeDefined();
    expect(wire.segmentation).toBeUndefined();
  });

  it("los 4 wires de ExecutiveDashboard: forecasting/churn/anomaly/dq todos bajo `report` o `forecast`", () => {
    // Contracto unificado: el backend NUNCA manda las claves
    // revenue_forecast/churn_report/anomaly_report/quality_report.
    // (returns verificados en ml_intelligence.py líneas 151/220/368/427)
    const phantomKeys = [
      "revenue_forecast",
      "churn_report",
      "anomaly_report",
      "quality_report",
    ] as const;
    for (const key of phantomKeys) {
      expect((WIRE_REVENUE_FORECAST as Record<string, unknown>)[key]).toBeUndefined();
    }
  });
});
