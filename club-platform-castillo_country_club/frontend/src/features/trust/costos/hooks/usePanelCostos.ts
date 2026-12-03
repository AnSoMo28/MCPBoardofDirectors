// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/hooks/usePanelCostos.ts
// Fase 2.3 — Q-FE-03 · El feed de la pantalla de costos (ADR-0026)
//
// Consume la economía sellada vía fetchCostos (api.ts, la capa
// sancionada — X-03) con los estados diseñados (loading · error ·
// data). Cada corrida compone el gobierno de request y sella la
// época completa: la pantalla muestra la corrida, no un cache que
// puede mentir (misma doctrina que el acta de confianza).
// ═══════════════════════════════════════════════════════════════

import { useCallback, useEffect, useState } from "react";

import { fetchCostos } from "@/shared/lib/api";

import type { PanelCostos } from "../types";

interface EstadoPanel {
  data: PanelCostos | null;
  error: string | null;
  cargando: boolean;
}

export function usePanelCostos(): EstadoPanel & { recargar: () => void } {
  const [data, setData] = useState<PanelCostos | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [cargando, setCargando] = useState(true);
  const [tick, setTick] = useState(0);

  const recargar = useCallback(() => setTick((t) => t + 1), []);

  useEffect(() => {
    let vivo = true;
    setCargando(true);
    fetchCostos<PanelCostos>()
      .then((d) => {
        if (!vivo) return;
        setData(d);
        setError(null);
      })
      .catch((e: unknown) => {
        if (!vivo) return;
        // Disentangle the tool (BD-5): nombrar al backend, no al panel
        setError(
          `El backend de gobierno no responde (${e instanceof Error ? e.message : "red"})`,
        );
      })
      .finally(() => {
        if (vivo) setCargando(false);
      });
    return () => {
      vivo = false;
    };
  }, [tick]);

  return { data, error, cargando, recargar };
}
