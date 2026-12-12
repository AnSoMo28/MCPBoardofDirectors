// ═══════════════════════════════════════════════════════════════
// src/features/dashboard/BitacoraEjecucionPanel.tsx
// G68·D1 — LA BITÁCORA DE EJECUCIÓN (ADR-G68-01)
//
// El propietario (retro 14): "adónde va a caer esa información…
// debe tener una línea de ejecución; todo debe ser trazable,
// contable y medible — esos números valen oro". Antes: la acción
// confirmada viajaba al dominio por MCP y el recibo moría en un
// useState al recargar. Ahora: TODO callMCPTool queda en la
// execution-ledger.store (persistida, hash-encadenada) y ESTA es
// la pantalla que la lee.
//
// Tres secciones (contable y medible):
//   1. KPIs — total, ok/error, latencia media, actividad reciente
//   2. Por servidor — tabla agregada (llamadas, errores, avg ms)
//   3. Línea de ejecución — los últimos eventos con fuente, actor,
//      approval, duración y hash encadenado
// ═══════════════════════════════════════════════════════════════

import { useMemo, useState } from "react";
import { Activity, CheckCircle2, AlertTriangle, Clock, Zap, Hash } from "lucide-react";
import { useExecutionLedger } from "@/stores/execution-ledger.store";
import { useAuthStore } from "@/stores/auth.store";
import { Button } from "@/shared/components/ui/Button";
import "./BitacoraEjecucionPanel.css";

const SOURCE_LABELS: Record<string, string> = {
  modal: "Modal (Confirmar ejecución)",
  chat: "Chat",
  panel: "Panel de decisión",
  page: "Página / query",
};

function timeAgo(ts: string): string {
  const s = Math.floor((Date.now() - new Date(ts).getTime()) / 1000);
  if (s < 60) return `hace ${s}s`;
  if (s < 3600) return `hace ${Math.floor(s / 60)}min`;
  if (s < 86400) return `hace ${Math.floor(s / 3600)}h`;
  return `hace ${Math.floor(s / 86400)}d`;
}

export function BitacoraEjecucionPanel() {
  const events = useExecutionLedger((s) => s.events);
  const statsByServer = useExecutionLedger((s) => s.statsByServer);
  const clear = useExecutionLedger((s) => s.clear);
  const user = useAuthStore((s) => s.user);
  const [expanded, setExpanded] = useState<string | null>(null);

  // Nota: statsByServer es estable (zustand action); la dependencia
  // deliberada es `events` — recalcula cuando la bitácora cambia.
  // eslint-disable-next-line react-hooks/exhaustive-deps
  const stats = useMemo(() => statsByServer(), [events]);
  const total = events.length;
  const okCount = events.filter((e) => e.outcome === "ok").length;
  const errCount = total - okCount;
  const avgMs = total > 0
    ? Math.round(events.reduce((s, e) => s + e.durationMs, 0) / total)
    : 0;
  const last24h = events.filter(
    (e) => Date.now() - new Date(e.ts).getTime() < 86_400_000,
  ).length;

  return (
    <main
      className="bitacora-panel"
      data-testid="bitacora-ejecucion"
      aria-label="Bitácora de ejecución de acciones"
    >
      <header className="bitacora-panel__header">
        <h1>Bitácora de Ejecución</h1>
        <p className="bitacora-panel__intro">
          La línea de ejecución de la plataforma: toda acción confirmada
          (modal, chat, panel) y toda query queda registrada con actor,
          aprobación, duración y recibo encadenado — trazable, contable,
          medible. La sesión actual es de{" "}
          <strong>{user?.name ?? "—"}</strong> ({user?.role ?? "—"}).
        </p>
      </header>

      {/* §1 KPIs */}
      <section className="bitacora-panel__kpis" aria-label="Indicadores de ejecución">
        <div className="bitacora-panel__kpi" data-tone="gold">
          <Zap size={16} aria-hidden="true" />
          <span className="bitacora-panel__kpi-value">{total}</span>
          <span className="bitacora-panel__kpi-label">Ejecuciones registradas</span>
        </div>
        <div className="bitacora-panel__kpi" data-tone="ok">
          <CheckCircle2 size={16} aria-hidden="true" />
          <span className="bitacora-panel__kpi-value">{okCount}</span>
          <span className="bitacora-panel__kpi-label">Exitosas</span>
        </div>
        <div className="bitacora-panel__kpi" data-tone="err">
          <AlertTriangle size={16} aria-hidden="true" />
          <span className="bitacora-panel__kpi-value">{errCount}</span>
          <span className="bitacora-panel__kpi-label">Con error</span>
        </div>
        <div className="bitacora-panel__kpi" data-tone="teal">
          <Clock size={16} aria-hidden="true" />
          <span className="bitacora-panel__kpi-value">{avgMs}ms</span>
          <span className="bitacora-panel__kpi-label">Latencia media</span>
        </div>
        <div className="bitacora-panel__kpi" data-tone="silver">
          <Activity size={16} aria-hidden="true" />
          <span className="bitacora-panel__kpi-value">{last24h}</span>
          <span className="bitacora-panel__kpi-label">Últimas 24h</span>
        </div>
      </section>

      {/* §2 Por servidor */}
      <section
        className="bitacora-panel__servers"
        aria-label="Ejecuciones por servidor"
      >
        <h2>Por servidor MCP</h2>
        {stats.length === 0 ? (
          <p className="bitacora-panel__empty">
            Sin ejecuciones todavía — confirma una acción (modal, chat o
            panel) y aparecerá aquí al instante.
          </p>
        ) : (
          <div className="bitacora-panel__table-wrap">
            <table className="bitacora-panel__table">
              <thead>
                <tr>
                  <th>Servidor</th>
                  <th>Total</th>
                  <th>OK</th>
                  <th>Error</th>
                  <th>Latencia media</th>
                  <th>Última</th>
                </tr>
              </thead>
              <tbody>
                {stats.map((s) => (
                  <tr key={s.server}>
                    <td>{s.server}</td>
                    <td>{s.total}</td>
                    <td>{s.ok}</td>
                    <td data-tone={s.error > 0 ? "err" : undefined}>{s.error}</td>
                    <td>{s.avgMs}ms</td>
                    <td>{s.lastTs ? timeAgo(s.lastTs) : "—"}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      {/* §3 Línea de ejecución */}
      <section
        className="bitacora-panel__line"
        aria-label="Línea de ejecución"
      >
        <h2>Línea de ejecución (últimos 50)</h2>
        {events.length === 0 ? (
          <p className="bitacora-panel__empty">
            La bitácora está vacía. Toda la plataforma ya está conectada:
            en cuanto confirmes una acción, el recibo cae aquí — con hash
            encadenado al evento previo.
          </p>
        ) : (
          <ol className="bitacora-panel__events">
            {events.slice(0, 50).map((e) => (
              <li
                key={e.id}
                className="bitacora-panel__event"
                data-outcome={e.outcome}
              >
                <Button
                  type="button"
                  variant="unstyled"
                  className="bitacora-panel__event-row"
                  aria-expanded={expanded === e.id}
                  onClick={() => setExpanded(expanded === e.id ? null : e.id)}
                >
                  <span
                    className="bitacora-panel__event-dot"
                    data-outcome={e.outcome}
                    aria-hidden="true"
                  />
                  <span className="bitacora-panel__event-label">{e.label}</span>
                  <span className="bitacora-panel__event-meta">
                    {SOURCE_LABELS[e.source] ?? e.source} · {e.approval}
                  </span>
                  <span className="bitacora-panel__event-time">
                    {timeAgo(e.ts)} · {e.durationMs}ms
                  </span>
                </Button>
                {expanded === e.id && (
                  <div className="bitacora-panel__event-detail">
                    <p>
                      <strong>server.tool</strong> {e.server}.{e.tool}
                    </p>
                    <p>
                      <strong>Actor</strong> {e.actor} ({e.actorRole})
                    </p>
                    <p>
                      <strong>Fecha</strong> {new Date(e.ts).toLocaleString()}
                    </p>
                    {e.errorMessage && (
                      <p data-tone="err">
                        <strong>Error</strong> {e.errorMessage}
                      </p>
                    )}
                    <p className="bitacora-panel__event-params">
                      <strong>params</strong>{" "}
                      {JSON.stringify(e.params, null, 2)}
                    </p>
                    <p>
                      <Hash size={11} aria-hidden="true" /> {e.prevHash} →{" "}
                      {e.hash}
                    </p>
                  </div>
                )}
              </li>
            ))}
          </ol>
        )}
        {events.length > 0 && (
          <div className="bitacora-panel__footer">
            <Button variant="ghost" size="sm" onClick={clear}>
              Vaciar bitácora
            </Button>
          </div>
        )}
      </section>
    </main>
  );
}
