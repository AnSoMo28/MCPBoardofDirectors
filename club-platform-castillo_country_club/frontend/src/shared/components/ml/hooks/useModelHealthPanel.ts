// src/shared/components/ml/hooks/useModelHealthPanel.ts
// Fase 23 — Model Health Panel data hook
// ═══════════════════════════════════════════════════════════════════

import { useState, useCallback, useMemo } from "react";
import { useMCPQuery } from "@/shared/hooks/useMCPQuery";
import type { ModelHealthReport } from "@/shared/mocks/contracts";

export function useModelHealthPanel() {
  const [shouldFetch, setShouldFetch] = useState(false);

  const query = useMCPQuery<ModelHealthReport>(
    "ml_intelligence",
    "get_model_health",
    {},
    { enabled: shouldFetch, staleTime: 300_000 },
  );

  const handleLoad = useCallback(() => {
    setShouldFetch(true);
  }, []);

  /* ── Wire unwrap (G56 · fix 14) ──
     get_model_health responde {status, message, models, report:{…}} —
     el ModelHealthReport REAL vive bajo `report`. El hook consumía
     query.data plano: drift_reports era undefined →
     "report.drift_reports is not iterable". Los mocks dev usan la
     clave `model_health` — se acepta como fallback. */
  const raw = query.data as
    | { report?: ModelHealthReport; model_health?: ModelHealthReport }
    | undefined;
  const report = raw?.report ?? raw?.model_health ?? null;

  /* ── Drift report lookup map ── */
  const driftMap = useMemo(() => {
    if (!report) return new Map();
    const map = new Map<string, (typeof report.drift_reports)[number]>();
    for (const d of report.drift_reports ?? []) {
      map.set(d.model_name, d);
    }
    return map;
  }, [report]);

  /* ── Fleet health: avg accuracy ── */
  const fleetHealth = useMemo(() => {
    if (!report || report.total_models === 0) return 0;
    return Math.round(report.avg_accuracy);
  }, [report]);

  /* ── Ambient hue: healthy=teal, degraded=amber, drift=rose ── */
  const ambientHue = useMemo(() => {
    if (!report) return 175;
    if (report.retrain_needed_count > 0) return 350;
    if (report.degraded_count > 0) return 42;
    return 175;
  }, [report]);

  return {
    shouldFetch,
    handleLoad,
    query,
    report,
    driftMap,
    fleetHealth,
    ambientHue,
  };
}