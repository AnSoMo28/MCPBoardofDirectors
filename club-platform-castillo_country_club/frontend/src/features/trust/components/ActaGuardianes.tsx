// ═══════════════════════════════════════════════════════════════
// src/features/trust/components/ActaGuardianes.tsx
// Fase 2.1 — Q-FE-01 · La Dynamic Checklist del acta (ADR-0024)
//
// Los SEIS guardianes como lista con estado individual — el patrón
// que la investigación BD-5 validó para alta confianza: «tengo un
// plan y estoy ejecutando el paso N» → aquí: «estos son los seis
// controles y este es el estado de CADA uno». Cada fila lleva su sha
// (title con el hash completo para copiar) y su línea de falla si la
// hay — trust calibration: tono mecánico, estados tal cual.
// ═══════════════════════════════════════════════════════════════

import { ETIQUETA_ESTADO, TOKEN_ESTADO, shaCorto } from "../lib/panel";
import type { GuardianConfianza } from "../types";
import "./ActaGuardianes.css";

interface Props {
  guardianes: GuardianConfianza[];
}

export function ActaGuardianes({ guardianes }: Props) {
  return (
    <section
      className="trust-seccion"
      aria-labelledby="acta-guardianes-titulo"
      data-testid="acta-guardianes"
    >
      <h3 id="acta-guardianes-titulo" className="trust-seccion__titulo">
        El acta de arranque — seis controles al boot
      </h3>
      {/* Fase 2.5 (BD-7: status roles): el acta es un live region — el
          estado de CADA guardián se re-mide en cada arranque y el cambio
          se anuncia una vez por acta (polite), no por fila. */}
      <ul className="trust-checklist" role="list" aria-live="polite">
        {guardianes.map((g) => (
          <li
            key={g.guardian}
            className="trust-checklist__item"
            data-estado={g.estado}
            data-testid={`guardian-${g.guardian}`}
          >
            <span
              className="trust-checklist__marca"
              style={{ color: TOKEN_ESTADO[g.estado] }}
              aria-hidden="true"
            >
              {g.estado === "verde" ? "✓" : g.estado === "deny" ? "✗" : "!"}
            </span>
            <span className="trust-checklist__cuerpo">
              <span className="trust-checklist__nombre">
                {g.guardian}
                {g.version !== null && (
                  <span className="trust-checklist__version"> v{g.version}</span>
                )}
              </span>
              <span className="trust-checklist__estado">
                {ETIQUETA_ESTADO[g.estado]}
              </span>
              <span className="trust-checklist__resumen">{g.resumen}</span>
              {g.detalle && (
                <span className="trust-checklist__detalle">{g.detalle}</span>
              )}
            </span>
            {g.sha && (
              <code
                className="trust-checklist__sha"
                title={g.sha}
                data-testid={`sha-${g.guardian}`}
              >
                {shaCorto(g.sha)}
              </code>
            )}
          </li>
        ))}
      </ul>
    </section>
  );
}
