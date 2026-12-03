// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/components/CostosBadge.tsx
// Fase 2.3 — Q-FE-03 · El badge de la economía (ADR-0026)
//
// LA AFIRMACIÓN de la pantalla: «economía sellada — 4/4 escenas con
// recibo bajo una raíz». El título lo deriva tituloCostos() — jamás
// «todo OK» si una escena viaja sin recibo (partial success, BD-5).
// <output> aria-live: el estado se anuncia.
// ═══════════════════════════════════════════════════════════════

import { subtituloCostos, tituloCostos } from "../lib/costos";
import type { PanelCostos } from "../types";
import "./CostosBadge.css";

interface Props {
  panel: PanelCostos;
}

export function CostosBadge({ panel }: Props) {
  const sellada =
    [panel.economia, panel.veredicto_rol, panel.renovacion, panel.factura_atacante]
      .every((e) => e.recibo !== null) && panel.epoca.raiz.length === 64;
  return (
    <output
      className={`costos-badge ${sellada ? "costos-badge--verde" : "costos-badge--hallazgos"}`}
      aria-live="polite"
      data-testid="costos-badge"
    >
      <span className="costos-badge__sello" aria-hidden="true">
        {sellada ? "✓" : "!"}
      </span>
      <span className="costos-badge__cuerpo">
        <strong className="costos-badge__titulo">{tituloCostos(panel)}</strong>
        <span className="costos-badge__epoca" title={panel.epoca.raiz}>
          {subtituloCostos(panel)}
        </span>
      </span>
    </output>
  );
}
