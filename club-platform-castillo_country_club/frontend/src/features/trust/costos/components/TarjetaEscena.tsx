// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/components/TarjetaEscena.tsx
// Fase 2.3 — Q-FE-03 · La sección de UNA escena económica (ADR-0026)
//
// Cada escena sellada del request: cabecera con SU etiqueta y sha
// corto, el detalle provisto por el consumidor (la página compone:
// constitución → MedidorPresupuesto, veredicto → reflexión, etc.) y
// el recibo expandible. El número Y su recibo — nunca el número
// suelto (misma ley que la familia de veredictos).
// ═══════════════════════════════════════════════════════════════

import type { ReactNode } from "react";

import { NOMBRE_ESCENA, shaCorto } from "../lib/costos";
import type { EscenaCostos } from "../types";
import { ReciboMerkleCostos } from "./ReciboMerkleCostos";
import "./TarjetaEscena.css";

interface Props {
  escena: EscenaCostos;
  /** La etiqueta corta de la banda (ej. DECLARADO · DENY · 4-OJOS). */
  etiqueta: string;
  /** El estado verde/rojo del borde (la derivación, no decoración). */
  verde: boolean;
  children: ReactNode;
}

export function TarjetaEscena({ escena, etiqueta, verde, children }: Props) {
  const nombre = NOMBRE_ESCENA[escena.accion] ?? escena.accion;
  return (
    <section
      className={`tarjeta-escena ${verde ? "tarjeta-escena--verde" : "tarjeta-escena--rojo"}`}
      aria-label={nombre}
      data-testid={`tarjeta-escena-${escena.accion}`}
    >
      <header className="tarjeta-escena__cabecera">
        <span className="tarjeta-escena__etiqueta">{etiqueta}</span>
        <h3 className="tarjeta-escena__nombre">{nombre}</h3>
        <span className="tarjeta-escena__sha" title={escena.hash}>
          {shaCorto(escena.hash)}
        </span>
      </header>
      <div className="tarjeta-escena__cuerpo">{children}</div>
      <ReciboMerkleCostos escena={escena} />
    </section>
  );
}
