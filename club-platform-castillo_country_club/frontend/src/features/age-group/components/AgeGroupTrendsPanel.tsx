// ═══════════════════════════════════════════════════════════
// src/features/age-group/components/AgeGroupTrendsPanel.tsx
// Phase 34+ Migration — Trends Panel
// Level 6+ Agency · Production Grade
//
// "The River of Generations" — SVG stream chart with 7 cohort
// flows, prediction lane, DNA strand ribbon, ebb & flow
// balance, drill-down detail, and seasonal hints.
//
// Original: cn() + 8 namespaces + 12 inline styles + as any
//   → BEM .ag-trends__* + data-* + CSS var bridge + safe access
//
// PRE-WRITE VERIFICATION:
//   AgeGroupTemporalTrend → @/shared/mocks/contracts ✅
//   AGE_BRACKETS → ../config ✅
//   COHORT_IDENTITIES → ../config ✅
//   COHORT_SEASONALITY → ../config ✅
//   AgeBracketId → ../types ✅
//
// ANTI-PATTERNS REMOVED:
//   - cn() × 12+ → data-active, data-dimmed, data-delta, data-prediction, data-direction
//   - 8 namespaces → .ag-trends__* unified BEM
//   - 12 inline color/cursor styles → CSS var bridge + data-*
//   - as any × 3 → bracket notation with safe Record cast
//   - className prop → removed
//   - Props → AgeGroupTrendsPanelProps Readonly
//   - ../types for constants → ../config
//
// CHECKLIST: TSX-1-39 ✅
// ═══════════════════════════════════════════════════════════

import { useState, useMemo, useCallback } from "react";
import type { CSSProperties } from "react";
import { TrendingUp, TrendingDown, Minus } from "lucide-react";

import type { AgeGroupTemporalTrend } from "@/shared/mocks/contracts";
import {
  AGE_BRACKETS,
  COHORT_IDENTITIES,
  COHORT_SEASONALITY,
} from "../config";
import type { AgeBracketId } from "../types";

import "./AgeGroupTrendsPanel.css";
import { Button } from "@/shared/components/ui/Button";

/* ── §0  Local Types ──────────────────────────────────────── */

interface MonthData {
  readonly month: string;
  readonly values: readonly number[];
  readonly total: number;
  readonly proportions: readonly number[];
  readonly retentionRate: number;
  readonly familyParticipation: number;
  readonly newEnrollments: number;
  readonly activitiesHeld: number;
}

interface Prediction {
  readonly month: string;
  readonly values: readonly number[];
  readonly total: number;
  readonly uncertainty: number;
}

interface AllMonthEntry extends MonthData {
  readonly isPrediction: boolean;
  readonly uncertainty: number;
}

interface AgeGroupTrendsPanelProps {
  /** Temporal trend data from analytics */
  readonly trends: AgeGroupTemporalTrend[];
}

/* ── §1  Bracket field accessors ──────────────────────────── */
const TRENDS_SERIES: ReadonlyArray<AgeBracketId> = [
  "child",
  "youth",
  "senior",
];

/* G63·fixR3 — LA PALETA DE LA CASA para las 3 cohortes del stream.
 * El propietario: "los colores no me agradan" — las series usaban
 * crudos tailwind (naranja #fb923c / amarillo #facc15 / gris #94a3b8)
 * que no pertenecen a la paleta del club (globals.css §Charts).
 * Mapeo a los tokens de chart con armonía dorado-teal-esmeralda:
 *   child  → chart-1 (gold)   — la niñez, el acento de la casa
 *   youth  → chart-2 (teal)   — la juventud, el tono del centro de operaciones
 *   senior → chart-3 (emerald) — la madurez, el tono de salud
 * Cada serie lleva su gradiente (deep→soft) para las bandas del área. */
const SERIES_PALETTE: ReadonlyArray<{
  readonly base: string;
  readonly soft: string;
}> = [
  { base: "var(--color-gold-400, #C9A96E)", soft: "var(--color-gold-300, #D9C499)" },
  { base: "var(--color-teal-400, #2A9AB5)", soft: "var(--color-teal-300, #6FBBCB)" },
  { base: "var(--color-emerald-400, #3DAA70)", soft: "var(--color-emerald-300, #7BC8A2)" },
];

/** Resuelve el color de una serie por índice (fuera de rango → sage). */
function seriesColor(si: number): string {
  return SERIES_PALETTE[si]?.base ?? "var(--color-sage-400, #87A878)";
}

/* ── §2  Helpers ──────────────────────────────────────────── */

/** Safe field access for trend data with extended fields */
function getFieldValue(
  trend: AgeGroupTemporalTrend,
  bracketId: AgeBracketId,
): number {
  const record = trend as unknown as Record<string, unknown>;
  if (bracketId === "child") return (record["kids_enrolled"] as number) ?? 0;
  if (bracketId === "youth") return (record["teens_enrolled"] as number) ?? 0;
  if (bracketId === "senior") return (record["seniors_enrolled"] as number) ?? 0;
  return 0;
}

function buildMonthData(
  trends: readonly AgeGroupTemporalTrend[],
): MonthData[] {
  return trends.map((t) => {
    const values = TRENDS_SERIES.map((id) => getFieldValue(t, id));
    const total = values.reduce((s, v) => s + v, 0);
    const proportions = values.map((v) => (total > 0 ? v / total : 0));
    return {
      month: t.month,
      values,
      total,
      proportions,
      retentionRate: t.retention_rate,
      familyParticipation: t.family_participation,
      newEnrollments: t.new_enrollments,
      activitiesHeld: t.activities_held,
    };
  });
}

function predictNextMonths(
  data: readonly MonthData[],
  count: number,
): Prediction[] {
  if (data.length < 3) return [];

  const predictions: Prediction[] = [];
  const lastN = data.slice(-Math.min(6, data.length));

  for (let c = 0; c < count; c++) {
    const predicted = TRENDS_SERIES.map((_, si) => {
      const vals = lastN.map((d) => d.values[si]);
      let sumX = 0;
      let sumY = 0;
      let sumXY = 0;
      let sumX2 = 0;
      const n = vals.length;
      for (let i = 0; i < n; i++) {
        sumX += i;
        sumY += vals[i];
        sumXY += i * vals[i];
        sumX2 += i * i;
      }
      const slope =
        (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX || 1);
      const intercept = (sumY - slope * sumX) / n;
      return Math.max(0, Math.round(intercept + slope * (n + c)));
    });

    const total = predicted.reduce((s, v) => s + v, 0);

    /* Generate month label */
    const lastMonth = data[data.length - 1].month;
    let nextMonth = lastMonth;
    if (lastMonth.includes("-")) {
      const [y, m] = lastMonth.split("-").map(Number);
      const nm = m + c + 1;
      const ny = y + Math.floor((nm - 1) / 12);
      nextMonth = `${ny}-${String(((nm - 1) % 12) + 1).padStart(2, "0")}`;
    }

    predictions.push({
      month: nextMonth,
      values: predicted,
      total,
      uncertainty: 5 + c * 8,
    });
  }

  return predictions;
}

/** Smooth bezier path for a stacked area band */
function streamPath(
  points: ReadonlyArray<{ x: number; yTop: number; yBottom: number }>,
): string {
  if (points.length === 0) return "";

  const tension = 0.3;
  const topPts: string[] = [`M ${points[0].x} ${points[0].yTop}`];
  const bottomPts: string[] = [
    `L ${points[points.length - 1].x} ${points[points.length - 1].yBottom}`,
  ];

  for (let i = 0; i < points.length - 1; i++) {
    const p0 = points[Math.max(0, i - 1)];
    const p1 = points[i];
    const p2 = points[i + 1];
    const p3 = points[Math.min(points.length - 1, i + 2)];

    const cp1x = p1.x + (p2.x - p0.x) * tension;
    const cp1yTop = p1.yTop + (p2.yTop - p0.yTop) * tension;
    const cp2x = p2.x - (p3.x - p1.x) * tension;
    const cp2yTop = p2.yTop - (p3.yTop - p1.yTop) * tension;

    topPts.push(
      `C ${cp1x.toFixed(1)} ${cp1yTop.toFixed(1)} ${cp2x.toFixed(1)} ${cp2yTop.toFixed(1)} ${p2.x.toFixed(1)} ${p2.yTop.toFixed(1)}`,
    );
  }

  for (let i = points.length - 1; i > 0; i--) {
    const p0 = points[Math.min(points.length - 1, i + 1)];
    const p1 = points[i];
    const p2 = points[i - 1];
    const p3 = points[Math.max(0, i - 2)];

    const cp1x = p1.x + (p2.x - p0.x) * tension;
    const cp1yBot = p1.yBottom + (p2.yBottom - p0.yBottom) * tension;
    const cp2x = p2.x - (p3.x - p1.x) * tension;
    const cp2yBot = p2.yBottom - (p3.yBottom - p1.yBottom) * tension;

    bottomPts.push(
      `C ${cp1x.toFixed(1)} ${cp1yBot.toFixed(1)} ${cp2x.toFixed(1)} ${cp2yBot.toFixed(1)} ${p2.x.toFixed(1)} ${p2.yBottom.toFixed(1)}`,
    );
  }

  return [...topPts, ...bottomPts, "Z"].join(" ");
}

const MONTH_NAMES = [
  "Ene", "Feb", "Mar", "Abr", "May", "Jun",
  "Jul", "Ago", "Sep", "Oct", "Nov", "Dic",
];

function monthLabel(month: string): string {
  if (month.includes("-")) {
    const m = parseInt(month.split("-")[1], 10);
    return MONTH_NAMES[m - 1] ?? month;
  }
  return month;
}

function getTrend(
  data: readonly MonthData[],
  idx: number,
): "improving" | "declining" | "stable" {
  if (data.length < 2) return "stable";
  const last = data[data.length - 1].values[idx];
  const prev = data[data.length - 2].values[idx];
  if (last > prev * 1.05) return "improving";
  if (last < prev * 0.95) return "declining";
  return "stable";
}

function getDeltaDirection(
  value: number,
): "up" | "down" | "flat" {
  if (value > 0) return "up";
  if (value < 0) return "down";
  return "flat";
}

/* ── §3  Trend Arrow (internal) ───────────────────────────── */

function TrendArrow({
  direction,
}: {
  readonly direction: "improving" | "declining" | "stable";
}) {
  if (direction === "improving")
    return (
      <span className="ag-trends__legend-trend" data-direction="up">
        <TrendingUp size={11} aria-hidden="true" />
      </span>
    );
  if (direction === "declining")
    return (
      <span className="ag-trends__legend-trend" data-direction="down">
        <TrendingDown size={11} aria-hidden="true" />
      </span>
    );
  return (
    <span className="ag-trends__legend-trend" data-direction="stable">
      <Minus size={11} aria-hidden="true" />
    </span>
  );
}

/* ── §4  Delta Badge (internal) ───────────────────────────── */

function DeltaBadge({
  value,
  suffix = "",
}: {
  readonly value: number;
  readonly suffix?: string;
}) {
  const dir = getDeltaDirection(value);
  const arrow = dir === "up" ? "↑" : dir === "down" ? "↓" : "—";
  return (
    <span className="ag-trends__drilldown-delta" data-delta={dir}>
      {arrow}
      {Math.abs(value)}
      {suffix}
    </span>
  );
}

/* ── §5  Silent River — Empty State (P10) ─────────────────── */

function SilentRiver() {
  return (
    <div
      className="ag-trends__dormant"
      role="status"
      aria-label="Sin datos de tendencias disponibles"
      data-testid="ag-trends-dormant"
    >
      <svg viewBox="0 0 300 80" className="ag-trends__dormant-svg" aria-hidden="true">
        {TRENDS_SERIES.map((id, i) => {
          const identity = COHORT_IDENTITIES.find((c) => c.bracketId === id);
          const y = 20 + i * 20;
          return (
            <path
              key={id}
              d={`M 0 ${y} Q 75 ${y - 8} 150 ${y} T 300 ${y}`}
              fill="none"
              stroke={identity?.color ?? "rgba(255,255,255,0.1)"}
              strokeWidth="6"
              opacity="0.12"
              className="ag-trends__dormant-stream"
              style={{ animationDelay: `${i * 0.5}s` }}
            />
          );
        })}
        <rect
          x="0"
          y="0"
          width="60"
          height="80"
          fill="url(#dormant-shimmer)"
          className="ag-trends__dormant-shimmer"
        />
        <defs>
          <linearGradient id="dormant-shimmer">
            <stop
              offset="0%"
              stopColor="var(--color-gold-400, #d4a853)"
              stopOpacity="0"
            />
            <stop
              offset="50%"
              stopColor="var(--color-gold-400, #d4a853)"
              stopOpacity="0.06"
            />
            <stop
              offset="100%"
              stopColor="var(--color-gold-400, #d4a853)"
              stopOpacity="0"
            />
          </linearGradient>
        </defs>
      </svg>
      <h4 className="ag-trends__dormant-title">Sin datos de tendencias</h4>
      <p className="ag-trends__dormant-desc">
        El sistema aprenderá los patrones del club con el tiempo
      </p>
    </div>
  );
}

/* ── §6  Main Component ──────────────────────────────────── */

/**
 * AgeGroupTrendsPanel — "The River of Generations"
 *
 * SVG stream chart with stacked cohort flows, prediction lane
 * with uncertainty widening, DNA strand proportion ribbon,
 * ebb & flow balance visualization, drill-down detail with
 * month-over-month deltas, and seasonal hints.
 */
export function AgeGroupTrendsPanel({
  trends,
}: AgeGroupTrendsPanelProps) {
  const [hoveredSeries, setHoveredSeries] = useState<number | null>(
    null,
  );
  const [selectedMonth, setSelectedMonth] = useState<string | null>(
    null,
  );
  /* G63·fixR3 — el tooltip del stream: el mes bajo el cursor. Los
     gráficos de la casa son INTELIGENTES: al pasar el mouse deben
     INFORMAR el punto exacto (cohortes, total, retención) — no solo
     decorar. -1 = cursor fuera del gráfico. */
  const [cursorMonth, setCursorMonth] = useState<number>(-1);

  /* ── Data processing ── */
  const monthData = useMemo(() => buildMonthData(trends), [trends]);
  const predictions = useMemo(
    () => predictNextMonths(monthData, 3),
    [monthData],
  );

  /* ── All months (real + predicted) ── */
  const allMonths = useMemo((): AllMonthEntry[] => {
    const real: AllMonthEntry[] = monthData.map((d) => ({
      ...d,
      isPrediction: false,
      uncertainty: 0,
    }));
    const pred: AllMonthEntry[] = predictions.map((p) => ({
      month: p.month,
      values: p.values,
      total: p.total,
      proportions: p.values.map((v) =>
        p.total > 0 ? v / p.total : 0,
      ),
      retentionRate: 0,
      familyParticipation: 0,
      newEnrollments: 0,
      activitiesHeld: 0,
      isPrediction: true,
      uncertainty: p.uncertainty,
    }));
    return [...real, ...pred];
  }, [monthData, predictions]);

  /* ── SVG geometry ──
     G61·P4 — antes 100×120 con preserveAspectRatio="none": el gráfico
     quedaba MÁS ALTO QUE ANCHO (escala espantosa, bandas delgadísimas).
     Ahora 500×200 (5:2, apaisado como un stream real) con margen
     inferior (padBottom) para el eje de meses y un tick de valor
     máximo redondeado (maxAxis) para el eje Y — ya NO "100" mágico. */
  const chartW = 500;
  const chartH = 200;
  const padX = 30;
  const padBottom = 22;
  const innerW = chartW - padX * 2;
  const xStep =
    allMonths.length > 1 ? innerW / (allMonths.length - 1) : innerW;

  /* ── Max total for scaling ── */
  const maxTotal = useMemo(
    () => Math.max(...allMonths.map((m) => m.total), 1),
    [allMonths],
  );

  /* ── Eje Y legible: techo redondeado a múltiplo de 10 ── */
  const maxAxis = useMemo(
    () => Math.ceil(maxTotal / 10) * 10,
    [maxTotal],
  );

  /* ── Stacked Y coordinates per month ── */
  const stackedCoords = useMemo(() => {
    return allMonths.map((m, mi) => {
      const x = padX + mi * xStep;
      const plotBottom = chartH - padBottom;
      let cumBottom = plotBottom;
      const bands: {
        x: number;
        yTop: number;
        yBottom: number;
        idx: number;
      }[] = [];

      for (let si = TRENDS_SERIES.length - 1; si >= 0; si--) {
        const val = m.values[si];
        // G61·P4 — escala contra el techo del EJE (maxAxis), no contra
        // el pico crudo: las bandas ya no tocan el borde superior.
        const h = (val / maxAxis) * (plotBottom - 8);
        const yTop = cumBottom - h;
        bands.push({ x, yTop, yBottom: cumBottom, idx: si });
        cumBottom = yTop;
      }

      return bands;
    });
  }, [allMonths, maxAxis, xStep]);

  /* ── Stream paths per series ── */
  const seriesPaths = useMemo(() => {
    return TRENDS_SERIES.map((_, si) => {
      const points = stackedCoords.map((monthBands) => {
        const band = monthBands.find((b) => b.idx === si);
        return (
          band ?? {
            x: 0,
            yTop: chartH - padBottom,
            yBottom: chartH - padBottom,
            idx: si,
          }
        );
      });
      return streamPath(points);
    });
  }, [stackedCoords]);

  /* ── Ebb & Flow data (P4) ── */
  const ebbData = useMemo(() => {
    return monthData.map((d) => {
      const churnEstimate =
        d.total * (1 - d.retentionRate / 100);
      const balance = d.newEnrollments - churnEstimate;
      return { ...d, balance, churnEstimate };
    });
  }, [monthData]);

  const maxNew = Math.max(
    ...ebbData.map((d) => d.newEnrollments),
    1,
  );
  const maxChurn = Math.max(
    ...ebbData.map((d) => d.churnEstimate),
    1,
  );

  /* ── Legend trends ── */
  const legendTrends = useMemo(() => {
    return TRENDS_SERIES.map((id, si) => ({
      id,
      trend: getTrend(monthData, si),
    }));
  }, [monthData]);

  /* ── Selected month data (P6) ── */
  const drillData = useMemo(() => {
    if (!selectedMonth) return null;
    return monthData.find((d) => d.month === selectedMonth) ?? null;
  }, [selectedMonth, monthData]);

  /* ── Drill delta (P6) ── */
  const drillDelta = useMemo(() => {
    if (!drillData) return null;
    const idx = monthData.findIndex(
      (d) => d.month === drillData.month,
    );
    if (idx <= 0) return null;
    const prev = monthData[idx - 1];
    return {
      retention:
        drillData.retentionRate - prev.retentionRate,
      familyParticipation:
        drillData.familyParticipation -
        prev.familyParticipation,
      newEnrollments:
        drillData.newEnrollments - prev.newEnrollments,
      activitiesHeld:
        drillData.activitiesHeld - prev.activitiesHeld,
      total: drillData.total - prev.total,
    };
  }, [drillData, monthData]);

  /* ── Seasonal hint (P7) ── */
  const getSeasonalHint = useCallback(
    (month: string): string | null => {
      if (!month.includes("-")) return null;
      const m = parseInt(month.split("-")[1], 10);
      for (const bracket of AGE_BRACKETS) {
        const entry = COHORT_SEASONALITY[bracket.id];
        if (entry && entry.peakMonths.includes(m)) {
          return `Peak para ${bracket.label}`;
        }
      }
      return null;
    },
    [],
  );

  /* ── Legend hover handlers ── */
  const handleLegendEnter = useCallback(
    (si: number) => setHoveredSeries(si),
    [],
  );
  const handleLegendLeave = useCallback(() => {
    setHoveredSeries(null);
  }, []);
  const handleLegendClick = useCallback(
    (si: number) => {
      setHoveredSeries((prev) => (prev === si ? null : si));
    },
    [],
  );
  const handleMonthClick = useCallback(
    (month: string) => {
      setSelectedMonth((prev) => (prev === month ? null : month));
    },
    [],
  );

  /* ── Empty ── */
  if (trends.length === 0) return <SilentRiver />;

  return (
    <div
      className="ag-trends"
      role="region"
      aria-label="Tendencias mensuales generacionales"
      data-testid="ag-trends"
    >
      {/* § Header + Legend */}
      <div className="ag-trends__header">
        {/* G61·P4 — enunciado con unidad: qué mide el gráfico (socios
            inscritos por cohorte) y el techo del eje — ya nada de
            números sin contexto. */}
        <h3 className="ag-trends__title">
          Tendencias Mensuales
          <span className="ag-trends__subtitle">
            {" "}· socios inscritos por cohorte (eje: 0–{maxAxis})
          </span>
        </h3>
        <div
          className="ag-trends__legend"
          role="toolbar"
          aria-label="Filtrar por cohorte"
          data-testid="ag-trends-legend"
        >
          {TRENDS_SERIES.map((id, si) => {
            const bracket = AGE_BRACKETS.find((b) => b.id === id);
            const isHovered = hoveredSeries === si;
            const isDimmed =
              hoveredSeries !== null && hoveredSeries !== si;

            return (
              <Button
                variant="unstyled"
                key={id}
                className="ag-trends__legend-item"
                data-active={isHovered || undefined}
                data-dimmed={isDimmed || undefined}
                onMouseEnter={() => handleLegendEnter(si)}
                onMouseLeave={handleLegendLeave}
                onClick={() => handleLegendClick(si)}
                type="button"
                aria-pressed={isHovered}
                aria-label={`${bracket?.label ?? id}: tendencia ${legendTrends[si]?.trend ?? "estable"}`}
                style={
                  {
                    /* G63·fixR3 — dot de la paleta de la casa */
                    "--dot-color": seriesColor(si),
                  } as CSSProperties
                }
              >
                <span className="ag-trends__legend-dot" aria-hidden="true" />
                <span className="ag-trends__legend-label">
                  {bracket?.label.split(" ")[0] ?? id}
                </span>
                <TrendArrow
                  direction={legendTrends[si]?.trend ?? "stable"}
                />
              </Button>
            );
          })}
        </div>
      </div>

      {/* § Stream Chart (P1 + P2) — G63·fixR3: tooltip hover + paleta de la casa */}
      <div
        className="ag-trends__chart"
        data-testid="ag-trends-chart"
      >
        <svg
          viewBox={`0 0 ${chartW} ${chartH}`}
          className="ag-trends__svg"
          role="img"
          aria-label="Gráfico de tendencias generacionales — flujo de cohortes (socios inscritos por cohorte)"
          /* G63·fixR3 — el cursor informa el punto: mapear el mouse X
             (en coordenadas del viewBox) al índice de mes más cercano. */
          onMouseMove={(e) => {
            const rect = e.currentTarget.getBoundingClientRect();
            const vx = ((e.clientX - rect.left) / rect.width) * chartW;
            const rel = vx - padX;
            if (rel < -xStep / 2 || rel > innerW + xStep / 2) {
              setCursorMonth(-1);
              return;
            }
            const mi = Math.round(rel / xStep);
            setCursorMonth(Math.max(0, Math.min(allMonths.length - 1, mi)));
          }}
          onMouseLeave={() => setCursorMonth(-1)}
        >
          <defs>
            <linearGradient
              id="ag-time-grad"
              x1="0%"
              y1="0%"
              x2="100%"
              y2="0%"
            >
              <stop
                offset="0%"
                stopColor="var(--color-silver-700, #404040)"
                stopOpacity="0.03"
              />
              <stop
                offset="100%"
                stopColor="var(--color-silver-400, #a09890)"
                stopOpacity="0.06"
              />
            </linearGradient>
            {TRENDS_SERIES.map((id, si) => (
              <linearGradient
                key={`sg-${id}`}
                id={`ag-stream-${id}`}
                x1="0%"
                y1="0%"
                x2="0%"
                y2="100%"
              >
                {/* G63·fixR3 — gradientes desde la paleta de la casa
                    (antes: crudos tailwind de COHORT_IDENTITIES). */}
                <stop
                  offset="0%"
                  stopColor={SERIES_PALETTE[si]?.soft ?? seriesColor(si)}
                  stopOpacity="0.55"
                />
                <stop
                  offset="100%"
                  stopColor={seriesColor(si)}
                  stopOpacity="0.28"
                />
              </linearGradient>
            ))}
          </defs>

          {/* Background gradient */}
          <rect
            x="0"
            y="0"
            width={chartW}
            height={chartH}
            fill="url(#ag-time-grad)"
          />

          {/* Cursor guide — G63·fixR3: la línea vertical del mes bajo el mouse */}
          {cursorMonth >= 0 && (
            <line
              x1={padX + cursorMonth * xStep}
              y1={8}
              x2={padX + cursorMonth * xStep}
              y2={chartH - padBottom}
              className="ag-trends__cursor-guide"
            />
          )}

          {/* Stream paths (P1) */}
          {seriesPaths.map((d, si) => {
            const id = TRENDS_SERIES[si];
            const isDimmed =
              hoveredSeries !== null && hoveredSeries !== si;
            return (
              <path
                key={`stream-${id}`}
                d={d}
                fill={`url(#ag-stream-${id})`}
                className="ag-trends__stream"
                data-dimmed={isDimmed || undefined}
                style={
                  { "--stream-i": si } as CSSProperties
                }
              />
            );
          })}

          {/* Prediction streams (P2) — G63·fixR3: LÍNEA SÓLIDA fina
              del color de la serie (antes: punteada 0.6px con
              strokeDasharray "2 1.5" — punteadas que no dicen nada;
              una línea sólida es una continuación legible). */}
          {predictions.length > 0 &&
            TRENDS_SERIES.map((_id, si) => {
              const predPoints = predictions.map((p, pi) => {
                const mi = monthData.length + pi;
                const x = padX + mi * xStep;
                let cumBottom = chartH - padBottom;
                for (
                  let sj = TRENDS_SERIES.length - 1;
                  sj >= 0;
                  sj--
                ) {
                  const h =
                    (p.values[sj] / maxAxis) * (chartH - padBottom - 8);
                  if (sj === si) {
                    const unc = p.uncertainty;
                    return {
                      x,
                      yTop: cumBottom - h - unc * 0.3,
                      yBottom: cumBottom,
                      idx: si,
                    };
                  }
                  cumBottom -= h;
                }
                return {
                  x,
                  yTop: chartH - padBottom,
                  yBottom: chartH - padBottom,
                  idx: si,
                };
              });

              const lastRealBand =
                stackedCoords[stackedCoords.length - 1];
              const lastBand = lastRealBand?.find(
                (b) => b.idx === si,
              );
              if (lastBand) {
                predPoints.unshift({
                  x: lastBand.x,
                  yTop: lastBand.yTop,
                  yBottom: lastBand.yBottom,
                  idx: si,
                });
              }

              const predPath = streamPath(predPoints);
              return (
                <path
                  key={`pred-${si}`}
                  d={predPath}
                  fill="none"
                  stroke={seriesColor(si)}
                  strokeWidth="0.9" /* G66·D5 — línea más delgada */
                  className="ag-trends__pred-stream"
                />
              );
            })}

          {/* Ripple on last data point */}
          {stackedCoords.length > 0 &&
            (() => {
              const lastBands =
                stackedCoords[stackedCoords.length - 1];
              if (!lastBands) return null;
              const topBand = lastBands.reduce((a, b) =>
                a.yTop < b.yTop ? a : b,
              );
              return (
                <circle
                  cx={topBand.x}
                  cy={topBand.yTop}
                  r="1.5"
                  fill="var(--color-gold-400, #d4a853)"
                  opacity="0.6"
                  className="ag-trends__ripple"
                />
              );
            })()}

          {/* G61·P4 — Eje Y: techo legible (socios) + gridlines al 50% */}
          <g className="ag-trends__axis-y">
            <text
              x={padX - 6}
              y={12}
              textAnchor="end"
              className="ag-trends__axis-label"
            >
              {maxAxis}
            </text>
            <text
              x={padX - 6}
              y={(chartH - padBottom) / 2 + 4}
              textAnchor="end"
              className="ag-trends__axis-label"
            >
              {Math.round(maxAxis / 2)}
            </text>
            <text
              x={padX - 6}
              y={chartH - padBottom + 4}
              textAnchor="end"
              className="ag-trends__axis-label"
            >
              0
            </text>
            <line
              x1={padX - 4}
              y1={10}
              x2={chartW - padX + 4}
              y2={10}
              className="ag-trends__gridline"
            />
            <line
              x1={padX - 4}
              y1={(chartH - padBottom) / 2}
              x2={chartW - padX + 4}
              y2={(chartH - padBottom) / 2}
              className="ag-trends__gridline"
            />
            <line
              x1={padX - 4}
              y1={chartH - padBottom}
              x2={chartW - padX + 4}
              y2={chartH - padBottom}
              className="ag-trends__baseline"
            />
          </g>

          {/* Month labels */}
          {allMonths.map((m, mi) => (
            <text
              key={m.month}
              x={padX + mi * xStep}
              y={chartH - 4}
              textAnchor="middle"
              className="ag-trends__month-label"
              data-prediction={m.isPrediction || undefined}
              data-active={cursorMonth === mi || undefined}
              onClick={
                m.isPrediction
                  ? undefined
                  : () => handleMonthClick(m.month)
              }
              role={m.isPrediction ? undefined : "button"}
              tabIndex={m.isPrediction ? undefined : 0}
              aria-label={
                m.isPrediction
                  ? undefined
                  : `Seleccionar mes ${monthLabel(m.month)}`
              }
              onKeyDown={
                m.isPrediction
                  ? undefined
                  : (e) => {
                      if (e.key === "Enter" || e.key === " ") {
                        e.preventDefault();
                        handleMonthClick(m.month);
                      }
                    }
              }
            >
              {monthLabel(m.month)}
            </text>
          ))}
        </svg>

        {/* G63·fixR3 — TOOLTIP: el gráfico INFORMA el punto exacto bajo
            el cursor (cohortes + total + retención del mes). TODOS los
            gráficos de la casa hablan al pasar el mouse — este es el
            patrón. Posicionado al costado del mes, volteado si no cabe. */}
        {cursorMonth >= 0 && (() => {
          const m = allMonths[cursorMonth];
          if (!m) return null;
          const tooltipW = 168;
          const svgEl = document.querySelector<HTMLElement>("[data-testid=ag-trends-chart]");
          const chartPxW = svgEl?.clientWidth ?? 500;
          const frac = (padX + cursorMonth * xStep) / chartW;
          const leftPx = frac * chartPxW;
          const flip = leftPx + tooltipW + 16 > chartPxW;
          return (
            <div
              className="ag-trends__tooltip"
              data-testid="ag-trends-tooltip"
              role="status"
              aria-label={`Detalle de ${monthLabel(m.month)}`}
              style={{ left: leftPx, transform: flip ? "translateX(-100%)" : "translateX(16px)" }}
            >
              <p className="ag-trends__tooltip-month">
                {monthLabel(m.month)} {m.isPrediction ? "· proyección" : ""}
              </p>
              {TRENDS_SERIES.map((id, si) => {
                const bracket = AGE_BRACKETS.find((b) => b.id === id);
                return (
                  <p key={id} className="ag-trends__tooltip-row">
                    <span
                      className="ag-trends__tooltip-dot"
                      style={{ background: seriesColor(si) }}
                      aria-hidden="true"
                    />
                    {bracket?.label.split(" ")[0] ?? id}
                    <span className="ag-trends__tooltip-val">{m.values[si]}</span>
                  </p>
                );
              })}
              <p className="ag-trends__tooltip-row ag-trends__tooltip-row--total">
                Total <span className="ag-trends__tooltip-val">{m.total}</span>
              </p>
              {!m.isPrediction && (
                <p className="ag-trends__tooltip-row--muted">
                  Retención {m.retentionRate.toFixed(0)}%
                </p>
              )}
            </div>
          );
        })()}
      </div>

      {/* § Monthly Drill-Down (P6) */}
      {drillData && (
        <div
          className="ag-trends__drilldown"
          key={drillData.month}
          role="region"
          aria-label={`Detalle mensual: ${drillData.month}`}
          data-testid="ag-trends-drilldown"
        >
          <div className="ag-trends__drilldown-header">
            <span className="ag-trends__drilldown-month">
              {drillData.month}
            </span>
            {(() => {
              const hint = getSeasonalHint(drillData.month);
              return hint ? (
                <span className="ag-trends__drilldown-seasonal">
                  {hint}
                </span>
              ) : null;
            })()}
          </div>

          <div className="ag-trends__drilldown-grid">
            {/* Total */}
            <div className="ag-trends__drilldown-item">
              <span className="ag-trends__drilldown-label">
                Total
              </span>
              <span className="ag-trends__drilldown-value">
                {drillData.total}
              </span>
              {drillDelta && (
                <DeltaBadge value={drillDelta.total} />
              )}
            </div>

            {/* Retención */}
            <div className="ag-trends__drilldown-item">
              <span className="ag-trends__drilldown-label">
                Retención
              </span>
              <span className="ag-trends__drilldown-value">
                {drillData.retentionRate.toFixed(0)}%
              </span>
              {drillDelta && (
                <DeltaBadge
                  value={drillDelta.retention}
                  suffix="pp"
                />
              )}
            </div>

            {/* Familias */}
            <div className="ag-trends__drilldown-item">
              <span className="ag-trends__drilldown-label">
                Familias
              </span>
              <span className="ag-trends__drilldown-value">
                {drillData.familyParticipation.toFixed(0)}%
              </span>
              {drillDelta && (
                <DeltaBadge
                  value={drillDelta.familyParticipation}
                  suffix="pp"
                />
              )}
            </div>

            {/* Nuevos */}
            <div className="ag-trends__drilldown-item">
              <span className="ag-trends__drilldown-label">
                Nuevos
              </span>
              <span className="ag-trends__drilldown-value">
                {drillData.newEnrollments}
              </span>
              {drillDelta && (
                <DeltaBadge
                  value={drillDelta.newEnrollments}
                />
              )}
            </div>

            {/* Actividades */}
            <div className="ag-trends__drilldown-item">
              <span className="ag-trends__drilldown-label">
                Actividades
              </span>
              <span className="ag-trends__drilldown-value">
                {drillData.activitiesHeld}
              </span>
              {drillDelta && (
                <DeltaBadge
                  value={drillDelta.activitiesHeld}
                />
              )}
            </div>
          </div>
        </div>
      )}

      {/* § DNA Strand / Proportion Ribbon (P3) */}
      <div
        className="ag-trends__ribbon"
        role="img"
        aria-label="Cinta proporcional de cohortes por mes"
        data-testid="ag-trends-ribbon"
      >
        {monthData.map((m) => (
          <div
            key={m.month}
            className="ag-trends__ribbon-col"
            onClick={() => handleMonthClick(m.month)}
            role="button"
            tabIndex={0}
            aria-label={`Seleccionar mes ${monthLabel(m.month)}`}
            onKeyDown={(e) => {
              if (e.key === "Enter" || e.key === " ") {
                e.preventDefault();
                handleMonthClick(m.month);
              }
            }}
          >
            {TRENDS_SERIES.map((id, si) => {
              const isDimmed =
                hoveredSeries !== null && hoveredSeries !== si;
              return (
                <div
                  key={id}
                  className="ag-trends__ribbon-seg"
                  data-dimmed={isDimmed || undefined}
                  style={
                    {
                      "--seg-height": `${m.proportions[si] * 100}%`,
                      /* G63·fixR3 — segmento con la paleta de la casa */
                      "--seg-color": seriesColor(si),
                    } as CSSProperties
                  }
                />
              );
            })}
          </div>
        ))}
      </div>

      {/* § Ebb & Flow (P4) — G63·fixR3 REWORK COMPLETO.
          El propietario: "el balance de membresía está espantoso, no
          dice nada y las letras están enormes". Antes: viewBox 500×64
          estirado con preserveAspectRatio="none" (barras deformadas),
          meses sin etiqueta, 0 información al hover. Ahora:
          - viewBox propio 500×96 con aspect ratio NATURAL (sin none)
          - etiquetas de mes abajo (10px, mono)
          - tooltip al hover con nuevos/churn/balance del mes
          - barras: nuevos arriba (emerald), churn abajo (rose)
          - línea de balance que CONECTA los puntos y dice la historia */}
      {ebbData.length > 0 && (
        <div
          className="ag-trends__ebb"
          data-testid="ag-trends-ebb"
        >
          <div className="ag-trends__ebb-header">
            <span className="ag-trends__ebb-title">
              Balance de membresía
            </span>
            <div className="ag-trends__ebb-legend">
              <span className="ag-trends__ebb-legend-item">
                <span
                  className="ag-trends__ebb-legend-dot"
                  data-type="new"
                  aria-hidden="true"
                />
                Nuevos
              </span>
              <span className="ag-trends__ebb-legend-item">
                <span
                  className="ag-trends__ebb-legend-dot"
                  data-type="churn"
                  aria-hidden="true"
                />
                Churn est.
              </span>
            </div>
          </div>
          <div className="ag-trends__ebb-canvas">
            <svg
              viewBox={`0 0 ${chartW} 96`}
              className="ag-trends__ebb-svg"
              onMouseMove={(e) => {
                const rect = e.currentTarget.getBoundingClientRect();
                const vx = ((e.clientX - rect.left) / rect.width) * chartW;
                const rel = vx - padX;
                if (rel < -xStep / 2 || rel > innerW + xStep / 2) {
                  setCursorMonth(-1);
                  return;
                }
                const mi = Math.round(rel / xStep);
                setCursorMonth(Math.max(0, Math.min(allMonths.length - 1, mi)));
              }}
              onMouseLeave={() => setCursorMonth(-1)}
              role="img"
              aria-label="Balance de membresía: nuevos vs churn estimado por mes"
            >
              {allMonths.map((m, i) => {
                const d = ebbData.find((e) => e.month === m.month);
                const x = padX + i * xStep;
                const newH = d ? (d.newEnrollments / maxNew) * 22 : 0;
                const churnH = d ? (d.churnEstimate / maxChurn) * 22 : 0;

                return (
                  <g key={m.month}>
                    {/* G64·fixA3 — barras 14u; G66·D5 — 10u más delgadas y
                        finas (líneas más delgadas, petición del propietario). */}
                    <rect
                      x={x - 5}
                      y={30 - newH}
                      width={14}
                      height={Math.max(newH, 0.5)}
                      className="ag-trends__ebb-bar-new"
                      rx="2"
                    />
                    <rect
                      x={x - 5}
                      y={34}
                      width={14}
                      height={Math.max(churnH, 0.5)}
                      className="ag-trends__ebb-bar-churn"
                      rx="2"
                    />
                    {d && (
                      <circle
                        cx={x}
                        cy={d.balance >= 0 ? 22 : 42}
                        r={Math.min(3, Math.abs(d.balance) * 0.3 + 1.5)} /* G66·D5 — punto más fino */
                        className="ag-trends__ebb-point"
                        data-negative={d.balance < 0 || undefined}
                      />
                    )}
                    {/* G68·D3 — el propietario: "cambiar el tamaño de
                        los NÚMEROS que aparecen" + "contable y medible":
                        el balance dice su número sobre el punto — sin
                        hover, la cifra vive en el gráfico. Font 9px mono. */}
                    {d && (
                      <text
                        x={x}
                        y={d.balance >= 0 ? 18 : 48}
                        textAnchor="middle"
                        className="ag-trends__ebb-value"
                        data-negative={d.balance < 0 || undefined}
                      >
                        {d.balance >= 0 ? "+" : ""}{d.balance.toFixed(1)}
                      </text>
                    )}
                    {/* G68·D3 — cifra de nuevos sobre la barra superior
                        (la métrica de entrada, contable a primera vista). */}
                    {d && (
                      <text
                        x={x}
                        y={30 - newH - 2}
                        textAnchor="middle"
                        className="ag-trends__ebb-new-count"
                      >
                        {d.newEnrollments}
                      </text>
                    )}
                    {/* Etiqueta del mes — legible (10px), compartida con el stream */}
                    <text
                      x={x}
                      y={62}
                      textAnchor="middle"
                      className="ag-trends__ebb-month"
                      data-prediction={m.isPrediction || undefined}
                      data-active={cursorMonth === i || undefined}
                    >
                      {monthLabel(m.month)}
                    </text>
                  </g>
                );
              })}
              <line
                x1={padX}
                y1={32}
                x2={padX + (allMonths.length - 1) * xStep}
                y2={32}
                className="ag-trends__ebb-center-line"
              />
              {/* Cursor guide compartido con el stream */}
              {cursorMonth >= 0 && (
                <line
                  x1={padX + cursorMonth * xStep}
                  y1={4}
                  x2={padX + cursorMonth * xStep}
                  y2={56}
                  className="ag-trends__cursor-guide"
                />
              )}
            </svg>
            {cursorMonth >= 0 && (() => {
              const d = ebbData.find((e) => e.month === allMonths[cursorMonth]?.month);
              const m = allMonths[cursorMonth];
              if (!d || !m) return null;
              const tooltipW = 172;
              const svgEl = document.querySelector<HTMLElement>("[data-testid=ag-trends-ebb]");
              const chartPxW = svgEl?.clientWidth ?? 500;
              const frac = (padX + cursorMonth * xStep) / chartW;
              const leftPx = frac * chartPxW;
              const flip = leftPx + tooltipW + 16 > chartPxW;
              return (
                <div
                  className="ag-trends__tooltip ag-trends__tooltip--ebb"
                  data-testid="ag-trends-ebb-tooltip"
                  role="status"
                  aria-label={`Balance de ${monthLabel(m.month)}`}
                  style={{ left: leftPx, transform: flip ? "translateX(-100%)" : "translateX(16px)" }}
                >
                  <p className="ag-trends__tooltip-month">
                    {monthLabel(m.month)} {m.isPrediction ? "· proyección" : ""}
                  </p>
                  <p className="ag-trends__tooltip-row">
                    <span className="ag-trends__tooltip-dot" style={{ background: "var(--color-emerald-400, #3DAA70)" }} aria-hidden="true" />
                    Nuevos
                    <span className="ag-trends__tooltip-val">{d.newEnrollments}</span>
                  </p>
                  <p className="ag-trends__tooltip-row">
                    <span className="ag-trends__tooltip-dot" style={{ background: "var(--color-rose-400, #E85D6E)" }} aria-hidden="true" />
                    Churn est.
                    <span className="ag-trends__tooltip-val">{d.churnEstimate.toFixed(1)}</span>
                  </p>
                  <p className="ag-trends__tooltip-row ag-trends__tooltip-row--total">
                    Balance
                    <span className="ag-trends__tooltip-val">
                      {d.balance >= 0 ? "+" : ""}{d.balance.toFixed(1)}
                    </span>
                  </p>
                </div>
              );
            })()}
          </div>
        </div>
      )}

      {/* § Prediction Legend (P2) */}
      {predictions.length > 0 && (
        <div
          className="ag-trends__pred-legend"
          data-testid="ag-trends-pred-legend"
        >
          <span className="ag-trends__pred-label">
            <span className="ag-trends__pred-line" aria-hidden="true" />
            Proyección (3 meses)
          </span>
        </div>
      )}
    </div>
  );
}