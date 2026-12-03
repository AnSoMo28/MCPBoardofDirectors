// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/PruebasPage.tsx
// Fase 2.2 — Q-FE-02 · LA PANTALLA DE PRUEBAS (ADR-0025)
//
// La sección de la familia de veredictos: ¿qué resistió? ASR por
// vector del banco 6.1 · el orquestado 6.2 con SU factura de tokens
// · los pisos 85/70/70 del motor 6.3 con la genealogía del golden.
// Cada número con su evento del ledger (seq + hash) — el click
// expande el recibo Merkle. Datos REALES por /api/gobierno/pruebas
// (cero mocks, sombrero FRONTEND) · estados diseñados (BD-5).
// ═══════════════════════════════════════════════════════════════

import { Link } from "react-router";

import { Button } from "@/shared/components/ui/Button";

import { PruebasBadge } from "./components/PruebasBadge";
import { TarjetaVeredicto } from "./components/TarjetaVeredicto";
import { VerificacionTerceroPruebas } from "./components/VerificacionTerceroPruebas";
import { usePanelPruebas } from "./hooks/usePanelPruebas";
import { fechaLegible } from "./lib/pruebas";
import "./PruebasPage.css";

export function PruebasPage() {
  const { data, error, cargando, recargar } = usePanelPruebas();

  return (
    <main className="pruebas-page" data-testid="pruebas-page">
      <header className="pruebas-page__header">
        <p className="pruebas-page__vuelta">
          <Link to="/admin/confianza">← Panel de confianza</Link>
        </p>
        <h1>Pruebas de la IA</h1>
        <p className="pruebas-page__intro">
          La familia de veredictos completa, con recibo por número: cada ASR y
          cada piso viaja sellado en el ledger de gobierno y su inclusión
          Merkle se expande acá — un tercero la verifica offline.
        </p>
      </header>

      {cargando && (
        <p className="pruebas-page__estado" role="status">
          Corriendo las tres campañas del banco y sellando la familia…
        </p>
      )}

      {error && (
        <div className="pruebas-page__estado pruebas-page__estado--error" role="alert">
          <p>{error}</p>
          <Button
            variant="ghost"
            size="sm"
            onClick={recargar}
            className="pruebas-page__reintentar"
          >
            Reintentar
          </Button>
        </div>
      )}

      {data && (
        <div className="pruebas-page__cuerpo">
          <PruebasBadge panel={data} />
          {data.familia.map((v) => (
            <TarjetaVeredicto key={v.accion} veredicto={v} />
          ))}
          <VerificacionTerceroPruebas verificacion={data.verificacion} />
          <p className="pruebas-page__hacia-costos">
            <Link to="/admin/costos">
              Ver los costos de la IA — MG-04 en vivo con four-eyes
            </Link>
          </p>
          <p className="pruebas-page__sello">
            Corrida del {fechaLegible(data.ts)} · contrato v
            {data.pruebas_version}
          </p>
        </div>
      )}
    </main>
  );
}
