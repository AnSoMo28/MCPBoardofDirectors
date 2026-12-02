// ═══════════════════════════════════════════════════════════════
// src/features/trust/components/TrustBadge.tsx
// Fase 2.1 — Q-FE-01 · El badge insignia (ADR-0024)
//
// LA AFIRMACIÓN de la pantalla: «sistema verificado al arranque» con
// el sello del acta debajo (ts + acción del ledger). El título lo
// deriva tituloBadge() — jamás «todo OK» si no está todo OK (partial
// success, BD-5). El badge es <output> con aria-live: el estado del
// gobierno se anuncia, no se adivina.
// ═══════════════════════════════════════════════════════════════

import { subtituloBadge, tituloBadge } from "../lib/panel";
import type { PanelConfianza } from "../types";
import "./TrustBadge.css";

interface Props {
  panel: PanelConfianza;
}

export function TrustBadge({ panel }: Props) {
  const verde = panel.permitido;
  return (
    <output
      className={`trust-badge ${verde ? "trust-badge--verde" : "trust-badge--hallazgos"}`}
      aria-live="polite"
      data-testid="trust-badge"
    >
      <span className="trust-badge__sello" aria-hidden="true">
        {verde ? "✓" : "!"}
      </span>
      <span className="trust-badge__cuerpo">
        <strong className="trust-badge__titulo">{tituloBadge(panel)}</strong>
        <span className="trust-badge__sello-ledger">
          {subtituloBadge(panel)}
        </span>
      </span>
    </output>
  );
}
