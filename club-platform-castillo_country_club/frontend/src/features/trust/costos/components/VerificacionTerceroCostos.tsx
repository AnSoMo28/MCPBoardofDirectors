// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/components/VerificacionTerceroCostos.tsx
// Fase 2.3 — Q-FE-03 · El audit trail del tercero (ADR-0026)
//
// El comando CLI que un tercero corre para re-derivar cada número
// económico offline — stdlib pura, sin deps, sin red, sin repo. La
// pantalla no pide confianza: entrega el artefacto para verificarla.
// ═══════════════════════════════════════════════════════════════

import type { PanelCostos } from "../types";
import "./VerificacionTerceroCostos.css";

interface Props {
  verificacion: PanelCostos["verificacion"];
}

export function VerificacionTerceroCostos({ verificacion }: Props) {
  return (
    <section
      className="verificacion-costos"
      aria-labelledby="verificacion-costos-titulo"
      data-testid="verificacion-tercero-costos"
    >
      <h2 id="verificacion-costos-titulo">Verificación del tercero</h2>
      <p className="verificacion-costos__nota">{verificacion.nota}</p>
      <code className="verificacion-costos__comando" role="code">
        {verificacion.recibo}
      </code>
    </section>
  );
}
