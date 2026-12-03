// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/components/TablaRenovaciones.tsx
// Fase 2.3 — Q-FE-03 · El four-eyes de renovaciones (ADR-0026)
//
// La renovación MG-04 como acto de gobierno: propone uno, aprueban
// OTROS dos — la máquina de estados completa con sus DOS aprobadores
// sellados, y la renovación PENDIENTE viva al lado (el estado que la
// junta ve). Cada transición viajó al ledger; acá se muestra tal
// cual (tono mecánico, BD-5).
// ═══════════════════════════════════════════════════════════════

import { estadoRenovacion } from "../lib/costos";
import type { PanelCostos } from "../types";
import "./TablaRenovaciones.css";

interface Props {
  panel: PanelCostos;
}

export function TablaRenovaciones({ panel }: Props) {
  const renovacion = panel.renovacion.detalles;
  const estado = renovacion ? estadoRenovacion(renovacion) : null;
  const pend = panel.solicitud_pendiente;

  return (
    <section
      className="renovaciones"
      aria-labelledby="renovaciones-titulo"
      data-testid="tabla-renovaciones"
    >
      <header className="renovaciones__header">
        <h2 id="renovaciones-titulo">Renovaciones del presupuesto — four-eyes</h2>
        <p className="renovaciones__intro">
          La renovación sin doble aprobación no existe: el motor la deniega.
          Propone un rol, aprueban DOS personas distintas — cada transición
          sellada al ledger (skill renovar-presupuesto).
        </p>
      </header>

      {renovacion && estado && (
        <div
          className={`renovaciones__tarjeta ${renovacion.ejecutable ? "renovaciones__tarjeta--aprobada" : "renovaciones__tarjeta--viva"}`}
        >
          {/* Fase 2.5 (BD-7): el estado de la renovación cambia cuando la
              junta aprueba — se anuncia (polite). */}
          <p className="renovaciones__estado" role="status">
            <strong>{estado.etiqueta}</strong>
          </p>
          <p className="renovaciones__descripcion">{estado.descripcion}</p>
          {renovacion.aprobadores.length > 0 && (
            <ol className="renovaciones__aprobadores">
              {renovacion.aprobadores.map((a, i) => (
                <li key={a.aprobador} className="renovaciones__aprobador">
                  <span className="renovaciones__orden" aria-hidden="true">
                    {i + 1}º ojo
                  </span>
                  <span className="renovaciones__quien">{a.aprobador}</span>
                  <span className="renovaciones__rol">{a.rol}</span>
                </li>
              ))}
            </ol>
          )}
        </div>
      )}

      {pend && pend.estado === "pendiente" && (
        <div className="renovaciones__pendiente" role="status">
          <p>
            <strong>Renovación viva:</strong> {pend.solicitud_id} —{" "}
            {pend.actor} solicitó {pend.accion} sobre {pend.recurso}; espera su
            primer ojo (ventana 24h, reloj del ledger).
          </p>
        </div>
      )}
    </section>
  );
}
