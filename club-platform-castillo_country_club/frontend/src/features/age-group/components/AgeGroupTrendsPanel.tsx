// ═══════════════════════════════════════════════════════════
// src/features/age-group/components/AgeGroupTrendsPanel.tsx
// G69·D2 — REDISEÑO TOTAL desde cero (la cuarta gorra, §1.5).
//
// HISTORIA: "The River of Generations" (1351 líneas) sobrevivió
// 10 rondas de parches y el propietario seguía sin poder leerlo:
// streams bezier + pred-streams + ribbon + ebb + ripples, 7 capas
// compitiendo por el ojo. LECCIÓN (GUIA §1.5.9): diez parches a
// un gráfico ilegible = el gráfico está mal elegido; el rediseño
// de raíz cuesta menos que el parche n.º 11.
//
// EL NUEVO ESTÁNDAR (el patrón de la casa que SÍ funcionó —
// TopActivities del dashboard, verificado por el propietario):
//   · Barras apiladas por mes — una columna = un mes, cada
//     segmento = una cohorte con SU cifra visible (§1.5.7: se lee
//     sin hover; el hover es detalle, no requisito).
//   · Leyenda-filtro clicable con tendencia por cohorte (icono +
//     delta %) — la tipografía MÁS GRANDE del panel (§1.5.8).
//   · Predicción: columna rayada + etiqueta — se distingue a
//     primera vista, sin líneas fantasma.
//   · Animación de entrada: los segmentos CRECEN desde la base
//     (stagger 60ms); prefers-reduced-motion la apaga (§1.5.2).
//   · Drill-down: click en un mes → tarjeta con el detalle (retención,
//     participación familiar, nuevos, actividades).
//   · Todo en la paleta Silver Tide (chartTheme), 44px de blanco de
//     toque en cada control, focus-visible, aria completo.
// ═══════════════════════════════════════════════════════════

import { useState, useMemo } from "react";
import type { CSSProperties } from "react";
import { TrendingUp, TrendingDown, Minus, Sparkles, X } from "lucide-react";

import type { AgeGroupTemporalTrend } from "@/shared/mocks/contracts";
import { CHART_PALETTE } from "@/shared/lib/chartTheme";
import { useReducedMotion } from "@/shared/hooks/useReducedMotion";
import { Button } from "@/shared/components/ui/Button";
import type { AgeBracketId } from "../types";

import "./AgeGroupTrendsPanel.css";

/* ── §0  Tipos ─────────────────────────────────────────────── */

interface AgeGroupTrendsPanelProps {
  /** Serie mensual del agente age_group (analytics.monthly_trends). */
  readonly trends: AgeGroupTemporalTrend[];
}

interface CohortDef {
  readonly id: AgeBracketId;
  readonly label: string;
  readonly color: string;
  readonly field: "kids_enrolled" | "teens_enrolled" | "seniors_enrolled";
}

interface MonthColumn {
  readonly key: string;
  readonly label: string;
  readonly isPrediction: boolean;
  readonly segments: ReadonlyArray<{ cohort: CohortDef; value: number }>;
  readonly total: number;
  readonly detail: {
    readonly retention: number;
    readonly family: number;
    readonly news: number;
    readonly activities: number;
  } | null;
}

/* ── §1  Config — 3 cohortes, paleta de la casa ────────────── */

const COHORTS: ReadonlyArray<CohortDef> = [
  { id: "child", label: "Niños", color: CHART_PALETTE.gold, field: "kids_enrolled" },
  { id: "youth", label: "Adolescentes", color: CHART_PALETTE.teal, field: "teens_enrolled" },
  { id: "senior", label: "Senior", color: CHART_PALETTE.emerald, field: "seniors_enrolled" },
];

const PREDICTION_MONTHS = 3;

const MONTH_ABBR = [
  "Ene", "Feb", "Mar", "Abr", "May", "Jun",
  "Jul", "Ago", "Sep", "Oct", "Nov", "Dic",
];

/* ── §2  Helpers puros ─────────────────────────────────────── */

function monthLabel(iso: string): string {
  const [y, m] = iso.split("-").map(Number);
  if (!y || !m) return iso;
  return `${MONTH_ABBR[m - 1]} ${String(y).slice(2)}`;
}

function nextMonthIso(iso: string): string {
  const [y, m] = iso.split("-").map(Number);
  const nm = m + 1;
  const ny = y + Math.floor((nm - 1) / 12);
  return `${ny}-${String(((nm - 1) % 12) + 1).padStart(2, "0")}`;
}

/** Tendencia de una cohorte: comparativa primer tercio vs último tercio. */
function cohortTrend(
  trends: readonly AgeGroupTemporalTrend[],
  field: CohortDef["field"],
): { dir: "up" | "down" | "stable"; deltaPct: number } {
  if (trends.length < 2) return { dir: "stable", deltaPct: 0 };
  const third = Math.max(1, Math.floor(trends.length / 3));
  const first = trends.slice(0, third);
  const last = trends.slice(-third);
  const avg = (rows: readonly AgeGroupTemporalTrend[]): number =>
    rows.reduce((s, r) => s + (r[field] ?? 0), 0) / rows.length;
  const a = avg(first);
  const b = avg(last);
  if (a === 0) return { dir: b > 0 ? "up" : "stable", deltaPct: 0 };
  const deltaPct = Math.round(((b - a) / a) * 100);
  if (Math.abs(deltaPct) < 5) return { dir: "stable", deltaPct };
  return { dir: deltaPct > 0 ? "up" : "down", deltaPct };
}

/** Columnas reales + proyección (regresión lineal, últimos ≤6 meses). */
function buildColumns(
  trends: readonly AgeGroupTemporalTrend[],
  predictMonths: number,
): MonthColumn[] {
  const real: MonthColumn[] = trends.map((t) => {
    const segments = COHORTS.map((c) => ({
      cohort: c,
      value: t[c.field] ?? 0,
    }));
    return {
      key: t.month,
      label: monthLabel(t.month),
      isPrediction: false,
      segments,
      total: segments.reduce((s, seg) => s + seg.value, 0),
      detail: {
        retention: t.retention_rate,
        family: t.family_participation,
        news: t.new_enrollments,
        activities: t.activities_held,
      },
    };
  });

  if (real.length < 3 || predictMonths <= 0) return real;

  // Proyección por regresión lineal (mismos inputs del panel viejo,
  // ahora expresados como columna rayada — no como línea fantasma).
  const window = real.slice(-Math.min(6, real.length));
  let cursor = real[real.length - 1].key;
  const preds: MonthColumn[] = [];

  for (let p = 1; p <= predictMonths; p++) {
    cursor = nextMonthIso(cursor);
    const segments = COHORTS.map((c) => {
      const vals = window.map(
        (m) => m.segments.find((s) => s.cohort.id === c.id)?.value ?? 0,
      );
      const n = vals.length;
      let sx = 0, sy = 0, sxy = 0, sx2 = 0;
      for (let i = 0; i < n; i++) {
        sx += i; sy += vals[i]; sxy += i * vals[i]; sx2 += i * i;
      }
      const slope = (n * sxy - sx * sy) / (n * sx2 - sx * sx || 1);
      const intercept = (sy - slope * sx) / n;
      const value = Math.max(0, Math.round(intercept + slope * (n + p - 1)));
      return { cohort: c, value };
    });
    preds.push({
      key: `pred-${cursor}`,
      label: monthLabel(cursor),
      isPrediction: true,
      segments,
      total: segments.reduce((s, seg) => s + seg.value, 0),
      detail: null,
    });
  }
  return [...real, ...preds];
}

/* ── §3  Componente ────────────────────────────────────────── */

export function AgeGroupTrendsPanel({ trends }: AgeGroupTrendsPanelProps) {
  const prefersReduced = useReducedMotion();
  const [hidden, setHidden] = useState<ReadonlySet<AgeBracketId>>(new Set());
  const [drillKey, setDrillKey] = useState<string | null>(null);

  const columns = useMemo(() => buildColumns(trends, PREDICTION_MONTHS), [trends]);
  const maxTotal = useMemo(
    () =>
      Math.max(
        1,
        ...columns.map((c) =>
          c.segments
            .filter((s) => !hidden.has(s.cohort.id))
            .reduce((acc, s) => acc + s.value, 0),
        ),
      ),
    [columns, hidden],
  );

  const drill = columns.find((c) => c.key === drillKey) ?? null;

  const toggleCohort = (id: AgeBracketId): void => {
    setHidden((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  if (columns.length === 0) {
    return (
      <section
        className="ag-trends ag-trends--empty"
        aria-label="Tendencias mensuales generacionales"
      >
        <h3 className="ag-trends__title">Tendencias Mensuales</h3>
        <p className="ag-trends__empty-note">
          Sin datos de tendencia todavía — el panel cobra vida en cuanto
          el agente reporte el primer mes de inscripciones.
        </p>
      </section>
    );
  }

  return (
    <section className="ag-trends" aria-label="Tendencias mensuales generacionales">
      {/* ── Header: título + leyenda-filtro (la tipografía mayor) ── */}
      <header className="ag-trends__header">
        <h3 className="ag-trends__title">
          Tendencias Mensuales
          <span className="ag-trends__subtitle">
            {" "}· socios inscritos por cohorte
          </span>
        </h3>
        <div
          className="ag-trends__legend"
          role="toolbar"
          aria-label="Filtrar por cohorte"
        >
          {COHORTS.map((c) => {
            const { dir, deltaPct } = cohortTrend(trends, c.field);
            const off = hidden.has(c.id);
            const TrendIcon =
              dir === "up" ? TrendingUp : dir === "down" ? TrendingDown : Minus;
            return (
              <Button
                key={c.id}
                variant="unstyled"
                type="button"
                className="ag-trends__legend-item"
                aria-pressed={!off}
                aria-label={`${c.label}: tendencia ${dir}${
                  deltaPct !== 0 ? ` ${deltaPct > 0 ? "+" : ""}${deltaPct}%` : ""
                }`}
                data-off={off ? "true" : undefined}
                onClick={() => toggleCohort(c.id)}
                style={{ "--dot-color": c.color } as CSSProperties}
              >
                <span className="ag-trends__legend-dot" aria-hidden="true" />
                <span className="ag-trends__legend-label">{c.label}</span>
                <span className="ag-trends__legend-trend" data-direction={dir}>
                  <TrendIcon size={13} strokeWidth={2.2} aria-hidden="true" />
                  {deltaPct !== 0 && (
                    <span className="ag-trends__legend-delta">
                      {deltaPct > 0 ? "+" : ""}
                      {deltaPct}%
                    </span>
                  )}
                </span>
              </Button>
            );
          })}
        </div>
      </header>

      {/* ── Gráfico: barras apiladas con cifras ── */}
      <div
        className="ag-trends__chart"
        role="img"
        aria-label={`Gráfico de barras apiladas: socios inscritos por cohorte y mes. ${columns
          .map((c) => `${c.label}: ${c.total}`)
          .join(", ")}.`}
        data-prefers-reduced={prefersReduced ? "true" : undefined}
      >
        {columns.map((col, ci) => {
          const visible = col.segments.filter((s) => !hidden.has(s.cohort.id));
          const total = visible.reduce((s, seg) => s + seg.value, 0);
          return (
            <Button
              key={col.key}
              variant="unstyled"
              type="button"
              className="ag-trends__col"
              data-prediction={col.isPrediction ? "true" : undefined}
              data-selected={drillKey === col.key ? "true" : undefined}
              aria-label={`${col.label}${col.isPrediction ? " (proyección)" : ""}: ${total} socios — ver detalle`}
              onClick={() => setDrillKey(drillKey === col.key ? null : col.key)}
              style={
                {
                  "--grow-delay": `${ci * 60}ms`,
                  "--col-h": `${(total / maxTotal) * 100}%`,
                } as CSSProperties
              }
            >
              <span className="ag-trends__col-total" aria-hidden="true">
                {total > 0 ? total : ""}
              </span>
              <span className="ag-trends__col-stack" aria-hidden="true">
                {visible.map((seg, si) => (
                  <span
                    key={seg.cohort.id}
                    className="ag-trends__seg"
                    data-cohort={seg.cohort.id}
                    style={
                      {
                        "--seg-color": seg.cohort.color,
                        "--seg-h": `${total > 0 ? (seg.value / total) * 100 : 0}%`,
                        "--seg-delay": `${ci * 60 + si * 40}ms`,
                      } as CSSProperties
                    }
                  />
                ))}
              </span>
              <span className="ag-trends__col-label" aria-hidden="true">
                {col.label}
              </span>
            </Button>
          );
        })}
      </div>

      {/* ── Nota de proyección ── */}
      <p className="ag-trends__pred-note">
        <Sparkles size={12} aria-hidden="true" />
        Las columnas rayadas son proyección ({PREDICTION_MONTHS} meses,
        regresión sobre los últimos {Math.min(6, trends.length)}).
      </p>

      {/* ── Drill-down: detalle del mes ── */}
      {drill && (
        <div
          className="ag-trends__drill"
          role="region"
          aria-label={`Detalle de ${drill.label}`}
        >
          <div className="ag-trends__drill-head">
            <h4 className="ag-trends__drill-title">
              {drill.label}
              {drill.isPrediction && (
                <span className="ag-trends__drill-badge">proyección</span>
              )}
            </h4>
            <Button
              variant="unstyled"
              type="button"
              className="ag-trends__drill-close"
              aria-label="Cerrar detalle"
              onClick={() => setDrillKey(null)}
            >
              <X size={14} aria-hidden="true" />
            </Button>
          </div>
          <ul className="ag-trends__drill-grid">
            {drill.segments.map((seg) => (
              <li key={seg.cohort.id} className="ag-trends__drill-item">
                <span
                  className="ag-trends__drill-dot"
                  style={{ "--dot-color": seg.cohort.color } as CSSProperties}
                  aria-hidden="true"
                />
                <span className="ag-trends__drill-name">{seg.cohort.label}</span>
                <span className="ag-trends__drill-value">{seg.value}</span>
              </li>
            ))}
            {drill.detail && (
              <>
                <li className="ag-trends__drill-item ag-trends__drill-item--meta">
                  <span className="ag-trends__drill-name">Retención</span>
                  <span className="ag-trends__drill-value">
                    {drill.detail.retention}%
                  </span>
                </li>
                <li className="ag-trends__drill-item ag-trends__drill-item--meta">
                  <span className="ag-trends__drill-name">Part. familiar</span>
                  <span className="ag-trends__drill-value">
                    {drill.detail.family}%
                  </span>
                </li>
                <li className="ag-trends__drill-item ag-trends__drill-item--meta">
                  <span className="ag-trends__drill-name">Nuevos</span>
                  <span className="ag-trends__drill-value">{drill.detail.news}</span>
                </li>
                <li className="ag-trends__drill-item ag-trends__drill-item--meta">
                  <span className="ag-trends__drill-name">Actividades</span>
                  <span className="ag-trends__drill-value">
                    {drill.detail.activities}
                  </span>
                </li>
              </>
            )}
          </ul>
        </div>
      )}
    </section>
  );
}
