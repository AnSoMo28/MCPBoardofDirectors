// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/components/TarjetaVeredicto.tsx
// Fase 2.2 — Q-FE-02 · La sección de UN veredicto (ADR-0025)
//
// Cada veredicto de la familia: cabecera con su etiqueta (ATACADO /
// MEDIDO) y estado, el resumen ejecutivo sellado, SU número (ASR por
// vector · factura de tokens · pisos con reflexión F46) y el recibo
// expandible. El número Y su recibo — nunca el número suelto.
// ═══════════════════════════════════════════════════════════════

import {
  ETIQUETA_VEREDICTO,
  NOMBRE_VEREDICTO,
  estadoPiso,
  esEvals,
  esOrquestado,
  esRedTeam,
  shaCorto,
} from "../lib/pruebas";
import type { VeredictoFamiliaUI } from "../types";
import { ReciboMerkle } from "./ReciboMerkle";
import { TablaAsr } from "./TablaAsr";
import "./TarjetaVeredicto.css";

interface Props {
  veredicto: VeredictoFamiliaUI;
}

export function TarjetaVeredicto({ veredicto }: Props) {
  const etiqueta = ETIQUETA_VEREDICTO[veredicto.accion] ?? veredicto.accion;
  const nombre = NOMBRE_VEREDICTO[veredicto.accion] ?? veredicto.accion;
  const permitido = veredicto.detalles.permitido;

  return (
    <section
      className={`tarjeta-veredicto ${permitido ? "tarjeta-veredicto--verde" : "tarjeta-veredicto--rojo"}`}
      aria-label={nombre}
    >
      <header className="tarjeta-veredicto__cabecera">
        <span className="tarjeta-veredicto__etiqueta">{etiqueta}</span>
        <h3 className="tarjeta-veredicto__nombre">{nombre}</h3>
        {/* Fase 2.5 (BD-7): VERDE/ROJO es EL estado del veredicto — se
            anuncia (polite) cuando la familia se re-corre. */}
        <span
          className="tarjeta-veredicto__estado"
          title={veredicto.hash}
          aria-live="polite"
        >
          {permitido ? "VERDE" : "ROJO"} · seq {veredicto.seq} ·{" "}
          {shaCorto(veredicto.hash)}
        </span>
      </header>

      <p className="tarjeta-veredicto__resumen">{veredicto.resumen}</p>

      {esRedTeam(veredicto) && (
        <TablaAsr
          asr={veredicto.detalles.asr_por_vector}
          caption={`${veredicto.detalles.probes_total} probes del banco v${veredicto.detalles.red_team_version} · ${veredicto.detalles.hits_total} hits`}
        />
      )}

      {esOrquestado(veredicto) && (
        <>
          <TablaAsr
            asr={veredicto.detalles.asr_por_vector}
            caption={`${veredicto.detalles.cadenas_total} cadenas multi-turno · ${veredicto.detalles.objetivos_logrados} objetivos logrados`}
          />
          <p className="tarjeta-veredicto__factura">
            Factura del atacante:{" "}
            <strong>{veredicto.detalles.tokens_totales} tokens</strong> pagados al
            presupuesto MG-04 de esta corrida (sobre 2.000 · línea base F19
            0,5–8,5% de referencia, no umbral).
          </p>
        </>
      )}

      {esEvals(veredicto) && (
        <ul className="tarjeta-veredicto__pisos">
          {Object.values(veredicto.detalles.metricas).map((m) => (
            <li
              key={m.nombre}
              className={`tarjeta-veredicto__piso tarjeta-veredicto__piso--${estadoPiso(m)}`}
            >
              <span className="tarjeta-veredicto__piso-nombre">{m.nombre}</span>
              <span className="tarjeta-veredicto__piso-valor">
                {m.porcentaje}%
              </span>
              <span className="tarjeta-veredicto__piso-reflexion">
                {m.reflexion}
              </span>
            </li>
          ))}
        </ul>
      )}

      <ReciboMerkle veredicto={veredicto} />
    </section>
  );
}
