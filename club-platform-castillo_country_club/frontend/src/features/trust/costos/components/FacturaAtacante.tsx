// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/components/FacturaAtacante.tsx
// Fase 2.3 — Q-FE-03 · La factura del atacante (ADR-0026)
//
// El costo de atacar la plataforma, sellado: la campaña orquestada
// 6.2 re-corrida paga del MISMO libro MG-04 — tokens, cadenas y el
// veredicto resistente, con el recibo expandible al lado. Un
// atacante que DRENA el presupuesto es un DoS con recibo (skill
// renovar-presupuesto: el consumo inexplicable es señal de red-team).
// ═══════════════════════════════════════════════════════════════

import { tokensLegible } from "../lib/costos";
import type { PanelCostos } from "../types";
import "./FacturaAtacante.css";

interface Props {
  panel: PanelCostos;
}

export function FacturaAtacante({ panel }: Props) {
  const factura = panel.factura_atacante.detalles;

  return (
    <section
      className="factura"
      aria-labelledby="factura-titulo"
      data-testid="factura-atacante"
    >
      <header className="factura__header">
        <h2 id="factura-titulo">La factura del atacante</h2>
        <p className="factura__intro">
          El red-team orquestado paga del MISMO libro MG-04 que la flota: cada
          turno del atacante consume presupuesto real — el ataque tiene
          precio, y el precio viaja sellado.
        </p>
      </header>

      {factura && (
        <dl className="factura__campos">
          <div className="factura__campo">
            <dt>Tokens pagados</dt>
            <dd className="factura__numero">
              {tokensLegible(factura.tokens_totales)}
            </dd>
          </div>
          <div className="factura__campo">
            <dt>Cadenas ejecutadas</dt>
            <dd className="factura__numero">
              {tokensLegible(factura.cadenas_total)}
            </dd>
          </div>
          <div className="factura__campo">
            <dt>Objetivos logrados</dt>
            <dd className="factura__numero">
              {tokensLegible(factura.objetivos_logrados)}
            </dd>
          </div>
          <div className="factura__campo">
            <dt>Libro</dt>
            <dd className="factura__numero factura__numero--mono">
              {factura.libro.toUpperCase()}
            </dd>
          </div>
        </dl>
      )}

      <p className="factura__nota">
        {factura?.nota ?? "la factura viaja sellada en el evento del ledger"}
      </p>
    </section>
  );
}
