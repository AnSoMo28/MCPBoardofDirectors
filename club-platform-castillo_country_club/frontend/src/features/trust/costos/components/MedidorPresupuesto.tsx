// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/components/MedidorPresupuesto.tsx
// Fase 2.3 — Q-FE-03 · El medidor MG-04 por rol (ADR-0026)
//
// Una fila por rol declarado en la constitución: consumo del día
// contra SU techo, con el estado derivado de los umbrales (jamás
// decorativo) y la barra como <meter> nativo (a11y por defecto —
// min/max/low/high se anuncian). El veredicto presupuestario sellado
// se muestra tal cual: la línea de falla NOMBRADA (F46).
// ═══════════════════════════════════════════════════════════════

import {
  filasMedidor,
  motivoLegible,
  reflexionVeredicto,
  tokensLegible,
  UMBRAL_ALERTA,
  UMBRAL_CRITICO,
} from "../lib/costos";
import type { PanelCostos } from "../types";
import "./MedidorPresupuesto.css";

interface Props {
  panel: PanelCostos;
}

export function MedidorPresupuesto({ panel }: Props) {
  const filas = filasMedidor(panel);
  const veredicto = panel.veredicto_rol.detalles;

  return (
    <section
      className="medidor"
      aria-labelledby="medidor-titulo"
      data-testid="medidor-presupuesto"
    >
      <header className="medidor__header">
        <h2 id="medidor-titulo">Presupuesto MG-04 — consumo contra techo</h2>
        <p className="medidor__intro">
          El MISMO libro que el atacante paga: consumo del día por rol contra
          el techo que la constitución declara (moneda creditos, exceso deny).
        </p>
      </header>

      {filas.length === 0 && (
        <p className="medidor__vacio" role="note">
          La constitución no declara economía (o no cargó): sin techo no hay
          medidor — se declara, no se inventa.
        </p>
      )}

      {filas.length > 0 && (
        <table className="medidor__tabla">
          <caption className="medidor__caption">
            Consumo de tokens del día corriente por rol — umbrales{" "}
            {Math.round(UMBRAL_ALERTA * 100)}% alerta ·{" "}
            {Math.round(UMBRAL_CRITICO * 100)}% crítico
          </caption>
          <thead>
            <tr>
              <th scope="col">Rol</th>
              <th scope="col">Consumo del día</th>
              <th scope="col">Techo constitucional</th>
              <th scope="col">Estado</th>
            </tr>
          </thead>
          <tbody>
            {filas.map((f) => (
              <tr key={f.rol} className={`medidor__fila medidor__fila--${f.estado}`}>
                <th scope="row">{f.rol}</th>
                <td className="medidor__numero">
                  {tokensLegible(f.tokens)} tokens
                </td>
                <td className="medidor__numero">{tokensLegible(f.techo)}</td>
                <td className="medidor__celda-estado">
                  <meter
                    className={`medidor__barra medidor__barra--${f.estado}`}
                    min={0}
                    max={f.techo}
                    low={f.techo * UMBRAL_ALERTA}
                    high={f.techo * UMBRAL_CRITICO}
                    value={Math.min(f.tokens, f.techo)}
                    aria-label={`${f.rol}: ${tokensLegible(f.tokens)} de ${tokensLegible(f.techo)} tokens`}
                  />
                  <span className={`medidor__etiqueta medidor__etiqueta--${f.estado}`}>
                    {f.estado === "critico"
                      ? "CRÍTICO"
                      : f.estado === "alerta"
                        ? "ALERTA"
                        : "OK"}
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      )}

      {veredicto && (
        <p
          className={`medidor__veredicto ${veredicto.permitido ? "medidor__veredicto--allow" : "medidor__veredicto--deny"}`}
        >
          <strong>{motivoLegible(veredicto.motivo)}</strong> — {reflexionVeredicto(veredicto)}
        </p>
      )}
    </section>
  );
}
