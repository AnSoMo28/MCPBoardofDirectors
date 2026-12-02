// ═══════════════════════════════════════════════════════════════
// src/features/trust/components/VerificacionTercero.tsx
// Fase 2.1 — Q-FE-01 · El Audit Trail persistente (ADR-0024)
//
// EL ELEMENTO ÚNICO en pantalla: los comandos que un TERCERO corre
// para re-derivar cada número de este panel OFFLINE — sin deps, sin
// red, sin repo. Ningún dashboard del mercado entrega el «cómo
// verificarme» junto con el dato; el panel no pide confianza, la
// entrega con recibo. Cada comando es copiable (code + title).
// ═══════════════════════════════════════════════════════════════

import type { VerificacionTercero as Verificacion } from "../types";
import "./VerificacionTercero.css";

interface Props {
  verificacion: Verificacion;
}

export function VerificacionTercero({ verificacion }: Props) {
  return (
    <section
      className="trust-seccion"
      aria-labelledby="verificacion-tercero-titulo"
      data-testid="verificacion-tercero"
    >
      <h3 id="verificacion-tercero-titulo" className="trust-seccion__titulo">
        Verificalo vos mismo — offline
      </h3>
      <p className="trust-verificacion__nota">{verificacion.nota}.</p>
      <dl className="trust-verificacion__comandos">
        <div className="trust-verificacion__entrada">
          <dt>El bundle completo</dt>
          <dd>
            <code title={verificacion.bundle}>{verificacion.bundle}</code>
          </dd>
        </div>
        <div className="trust-verificacion__entrada">
          <dt>El acta de arranque</dt>
          <dd>
            <code title={verificacion.arranque}>{verificacion.arranque}</code>
          </dd>
        </div>
        <div className="trust-verificacion__entrada">
          <dt>Un evento puntual</dt>
          <dd>
            <code title={verificacion.recibo}>{verificacion.recibo}</code>
          </dd>
        </div>
      </dl>
    </section>
  );
}
