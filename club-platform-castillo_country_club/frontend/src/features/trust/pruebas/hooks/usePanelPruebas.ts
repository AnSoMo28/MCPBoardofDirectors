// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/hooks/usePanelPruebas.ts
// Fase 2.2 — Q-FE-02 · El feed de la pantalla de pruebas (ADR-0025)
//
// Consume la familia de veredictos vía fetchPruebas (api.ts, la capa
// MCP/REST sancionada — X-03) con los estados diseñados (loading ·
// error · data). Las campañas del backend son deterministas (~4s de
// suite completa), así que cada corrida del panel re-deriva y sella
// la familia COMPLETA: la pantalla muestra la corrida, no un cache
// que puede mentir (misma doctrina que el acta de confianza).
// ═══════════════════════════════════════════════════════════════

import { useCallback, useEffect, useState } from "react";

import { fetchPruebas } from "@/shared/lib/api";

import type { PanelPruebas } from "../types";

interface EstadoPanel {
  data: PanelPruebas | null;
  error: string | null;
  cargando: boolean;
}

export function usePanelPruebas(): EstadoPanel & { recargar: () => void } {
  const [data, setData] = useState<PanelPruebas | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [cargando, setCargando] = useState(true);
  const [tick, setTick] = useState(0);

  const recargar = useCallback(() => setTick((t) => t + 1), []);

  useEffect(() => {
    let vivo = true;
    setCargando(true);
    fetchPruebas<PanelPruebas>()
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
