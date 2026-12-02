// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/components/PruebasBadge.tsx
// Fase 2.2 — Q-FE-02 · El badge de la familia (ADR-0025)
//
// LA AFIRMACIÓN de la pantalla: «familia completa en verde» con la
// época sellada debajo (raíz Merkle + conteo). El título lo deriva
// tituloPruebas() — jamás «todo OK» si un veredicto está en rojo
// (partial success, BD-5). <output> aria-live: el estado se anuncia.
// ═══════════════════════════════════════════════════════════════

import { subtituloPruebas, tituloPruebas } from "../lib/pruebas";
import type { PanelPruebas } from "../types";
import "./PruebasBadge.css";

interface Props {
  panel: PanelPruebas;
}

export function PruebasBadge({ panel }: Props) {
  const verde = panel.familia.every((v) => v.detalles.permitido);
  return (
    <output
      className={`pruebas-badge ${verde ? "pruebas-badge--verde" : "pruebas-badge--hallazgos"}`}
      aria-live="polite"
      data-testid="pruebas-badge"
    >
      <span className="pruebas-badge__sello" aria-hidden="true">
        {verde ? "✓" : "!"}
      </span>
      <span className="pruebas-badge__cuerpo">
        <strong className="pruebas-badge__titulo">{tituloPruebas(panel)}</strong>
        <span className="pruebas-badge__epoca" title={panel.epoca.raiz}>
          {subtituloPruebas(panel)}
        </span>
      </span>
    </output>
  );
}
