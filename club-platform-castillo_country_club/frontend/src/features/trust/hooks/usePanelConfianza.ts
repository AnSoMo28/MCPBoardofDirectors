// ═══════════════════════════════════════════════════════════════
// src/features/trust/hooks/usePanelConfianza.ts
// Fase 2.1 — Q-FE-01 · El feed del panel (ADR-0024)
//
// Consume /api/gobierno/confianza con los estados diseñados (loading
// · error · data) — el patrón de api.ts del corpus (fetch + estados
// explícitos, cero spinners decorativos: agentic waiting es estado,
// no animación).
// ═══════════════════════════════════════════════════════════════

import { useCallback, useEffect, useState } from "react";

import type { PanelConfianza } from "../types";

const API_BASE = "/api" as const;
const ENDPOINT = `${API_BASE}/gobierno/confianza`;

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
    fetch(ENDPOINT)
      .then(async (r) => {
        if (!r.ok) throw new Error(`HTTP ${r.status}`);
        return (await r.json()) as PanelConfianza;
      })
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
