// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/components/VerificacionTerceroPruebas.tsx
// Fase 2.2 — Q-FE-02 · Los comandos del tercero (ADR-0025)
//
// Cómo se verifica CADA número de esta pantalla offline: copiar el
// recibo + evento de cualquier veredicto y correr la CLI standalone.
// El comando viaja embebido (audit trail, BD-5) — el tercero no
// adivina.
// ═══════════════════════════════════════════════════════════════

import type { PanelPruebas } from "../types";
import "./VerificacionTerceroPruebas.css";

interface Props {
  verificacion: PanelPruebas["verificacion"];
}

export function VerificacionTerceroPruebas({ verificacion }: Props) {
  return (
    <section
      className="verif-tercero-pruebas"
      aria-label="Cómo verificar estos números offline"
    >
      <h3 className="verif-tercero-pruebas__titulo">
        Cómo verificar estos números offline
      </h3>
      <ol className="verif-tercero-pruebas__pasos">
        <li>
          En cualquier veredicto, expandí el recibo y copiá{" "}
          <em>recibo</em> y <em>evento JSON</em> a archivos.
        </li>
        <li>
          Corré la CLI standalone (stdlib pura, sin el repo):
          <code className="verif-tercero-pruebas__cmd">
            {verificacion.recibo}
          </code>
        </li>
      </ol>
      <p className="verif-tercero-pruebas__nota">{verificacion.nota}</p>
    </section>
  );
}
