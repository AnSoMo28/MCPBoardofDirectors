// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/CostosPage.tsx
// Fase 2.3 — Q-FE-03 · LA PANTALLA DE COSTOS (ADR-0026)
//
// La economía de la IA como pantalla de dirección: presupuesto MG-04
// por rol contra techo constitucional · la línea de falla del
// veredicto presupuestario · la renovación four-eyes con sus DOS
// aprobadores · la factura del atacante del MISMO libro. Cada
// número con su evento del ledger — el click expande el recibo.
// Datos REALES por /api/gobierno/costos (cero mocks, sombrero
// FRONTEND) · estados diseñados (BD-5/BD-6).
// ═══════════════════════════════════════════════════════════════

import { Link } from "react-router";

import { Button } from "@/shared/components/ui/Button";

import { CostosBadge } from "./components/CostosBadge";
import { FacturaAtacante } from "./components/FacturaAtacante";
import { MedidorPresupuesto } from "./components/MedidorPresupuesto";
import { TablaRenovaciones } from "./components/TablaRenovaciones";
import { TarjetaEscena } from "./components/TarjetaEscena";
import { VerificacionTerceroCostos } from "./components/VerificacionTerceroCostos";
import { usePanelCostos } from "./hooks/usePanelCostos";
import {
  fechaLegible,
  motivoLegible,
  reflexionVeredicto,
  tokensLegible,
} from "./lib/costos";
import "./CostosPage.css";

export function CostosPage() {
  const { data, error, cargando, recargar } = usePanelCostos();

  return (
    <main className="costos-page" data-testid="costos-page">
      <header className="costos-page__header">
        <p className="costos-page__vuelta">
          <Link to="/admin/pruebas">← Pruebas de la IA</Link>
        </p>
        <h1>Costos de la IA</h1>
        <p className="costos-page__intro">
          La economía de la inteligencia como dato de gobierno: presupuesto
          MG-04 contra techo constitucional, renovaciones con doble aprobación
          y la factura del atacante — cada número sellado en el ledger y
          verificable offline.
        </p>
      </header>

      {cargando && (
        <p className="costos-page__estado" role="status">
          Componiendo el gobierno de request y sellando la economía…
        </p>
      )}

      {error && (
        <div className="costos-page__estado costos-page__estado--error" role="alert">
          <p>{error}</p>
          <Button
            variant="ghost"
            size="sm"
            onClick={recargar}
            className="costos-page__reintentar"
          >
            Reintentar
          </Button>
        </div>
      )}

      {data && (
        <div className="costos-page__cuerpo">
          <CostosBadge panel={data} />
          <MedidorPresupuesto panel={data} />
          <TablaRenovaciones panel={data} />
          <FacturaAtacante panel={data} />

          {!data.economia.detalles.sin_constitucion && (
            <TarjetaEscena
              escena={data.economia}
              etiqueta="DECLARADO"
              verde
            >
              <p className="costos-page__escena-nota">
                La constitución v{data.economia.detalles.constitucion_version}{" "}
                declara la economía completa: moneda creditos · exceso deny ·
                techos por rol — el MISMO documento que dice QUÉ puede
                hacer dice CUÁNTO puede costar.
              </p>
            </TarjetaEscena>
          )}

          <TarjetaEscena
            escena={data.veredicto_rol}
            etiqueta={data.veredicto_rol.detalles.permitido ? "ALLOW" : "DENY"}
            verde={data.veredicto_rol.detalles.permitido}
          >
            <p className="costos-page__escena-nota">
              <strong>{motivoLegible(data.veredicto_rol.detalles.motivo)}</strong>{" "}
              — {reflexionVeredicto(data.veredicto_rol.detalles)} ·{" "}
              {tokensLegible(data.veredicto_rol.detalles.costo_estimado.tokens)}{" "}
              tokens previstos en el request evaluado.
            </p>
          </TarjetaEscena>

          <VerificacionTerceroCostos verificacion={data.verificacion} />
          <p className="costos-page__sello">
            Corrida del {fechaLegible(data.ts)} · contrato v
            {data.costos_version}
          </p>
        </div>
      )}
    </main>
  );
}
