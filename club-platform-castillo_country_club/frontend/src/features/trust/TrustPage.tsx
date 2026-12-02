// ═══════════════════════════════════════════════════════════════
// src/features/trust/TrustPage.tsx
// Fase 2.1 — Q-FE-01 · EL PANEL DE CONFIANZA (ADR-0024)
//
// La pantalla insignia: las TRES preguntas del auditor en un scroll —
// ¿qué corría? (badge + acta) · ¿qué sabía hacer? (skills atestadas)
// · ¿cómo lo verifico? (comandos del tercero). Datos REALES del
// gobierno por /api/gobierno/confianza — cero mocks (sombrero
// FRONTEND). Estados de carga y error DISEÑADOS: el waiting agéntico
// es estado informativo, no spinner (BD-5).
// ═══════════════════════════════════════════════════════════════

import { Link } from "react-router";

import { ActaGuardianes } from "./components/ActaGuardianes";
import { SkillsAtestadas } from "./components/SkillsAtestadas";
import { TrustBadge } from "./components/TrustBadge";
import { VerificacionTercero } from "./components/VerificacionTercero";
import { usePanelConfianza } from "./hooks/usePanelConfianza";
import { Button } from "@/shared/components/ui/Button";
import "./TrustPage.css";

export function TrustPage() {
  const { data, error, cargando, recargar } = usePanelConfianza();

  return (
    <main className="trust-page" data-testid="trust-page">
      <header className="trust-page__header">
        <h1>Panel de confianza</h1>
        <p className="trust-page__intro">
          Lo que esta plataforma afirma sobre su propia IA, con recibo: cada
          número de esta pantalla viaja sellado en el ledger de gobierno y un
          tercero puede verificarlo offline.
        </p>
      </header>

      {cargando && (
        <p className="trust-page__estado" role="status">
          Midiendo el gobierno contra el árbol vivo…
        </p>
      )}

      {error && (
        <div className="trust-page__estado trust-page__estado--error" role="alert">
          <p>{error}</p>
          <Button
            variant="ghost"
            size="sm"
            onClick={recargar}
            className="trust-page__reintentar"
          >
            Reintentar
          </Button>
        </div>
      )}

      {data && (
        <div className="trust-page__cuerpo">
          <TrustBadge panel={data} />
          <ActaGuardianes guardianes={data.guardianes} />
          <SkillsAtestadas skills={data.skills} />
          <VerificacionTercero verificacion={data.verificacion} />
          <p className="trust-page__hacia-pruebas">
            <Link to="/admin/pruebas">
              Ver las pruebas de la IA — la familia de veredictos con recibo
              por número →
            </Link>
          </p>
        </div>
      )}
    </main>
  );
}
