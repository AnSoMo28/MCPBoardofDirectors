// ═══════════════════════════════════════════════════════════════
// src/features/trust/hooks/usePanelConfianza.ts
// Fase 2.1 — Q-FE-01 · El feed del panel (ADR-0024)
//
// Consume el panel vía fetchPanelConfianza (api.ts, la capa MCP/REST
// sancionada — X-03) con los estados diseñados (loading · error ·
// data): fetch + estados explícitos, cero spinners decorativos —
// agentic waiting es estado, no animación (BD-5).
// ═══════════════════════════════════════════════════════════════

import { useCallback, useEffect, useState } from "react";

import { fetchPanelConfianza } from "@/shared/lib/api";

import type { PanelConfianza } from "../types";

interface EstadoPanel {
  data: PanelConfianza | null;
  error: string | null;
  cargando: boolean;
}

export function usePanelConfianza(): EstadoPanel & { recargar: () => void } {
  const [data, setData] = useState<PanelConfianza | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [cargando, setCargando] = useState(true);
  const [tick, setTick] = useState(0);

  const recargar = useCallback(() => setTick((t) => t + 1), []);

  useEffect(() => {
    let vivo = true;
    setCargando(true);
    fetchPanelConfianza<PanelConfianza>()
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
