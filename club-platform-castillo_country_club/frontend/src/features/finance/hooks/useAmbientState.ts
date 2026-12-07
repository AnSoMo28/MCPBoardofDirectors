// ═══════════════════════════════════════════════════════════
// Ambient State — Financial Dashboard Atmosphere Engine
// Derives mode/colores/intensity from health score.
// Syncs CSS custom properties for WebGL + vignette.
// ═══════════════════════════════════════════════════════════

import { useMemo, useEffect } from "react";
import type { AiFinancialReport } from "../types";
import { HEALTH_GRADE_CONFIG } from "../types";

export type AmbientMode = "serene" | "alert" | "critical";

export interface AmbientState {
  mode: AmbientMode;
  healthScore: number;
  healthGrade: string;
  primaryColor: string;
  pulseSpeed: string;
  vignetteOpacity: number;
  fluidIntensity: number;
  criticalCount: number;
  highCount: number;
  hasUrgentInsights: boolean;
  /** Trend direction: positive = improving, negative = declining */
  trend: number;
}

const MODE_DEFAULTS: Record<
  AmbientMode,
  { pulseSpeed: string; vignetteOpacity: number; fluidIntensity: number }
> = {
  serene: { pulseSpeed: "4s", vignetteOpacity: 0.02, fluidIntensity: 0.3 },
  alert: { pulseSpeed: "2.5s", vignetteOpacity: 0.05, fluidIntensity: 0.6 },
  critical: { pulseSpeed: "1.5s", vignetteOpacity: 0.09, fluidIntensity: 1.0 },
};

/** G57·fix15b — el semáforo del MODO (lo que el propietario pidió):
 * serene → verde (todo bien) · alert → ámbar (transición) ·
 * critical → rojo (malo). El tono de la página entera. */
const MODE_SEMAPHORE: Record<AmbientMode, string> = {
  serene: "var(--color-emerald-400)",
  // G57·fix15c — amber-400 (#D4A840) se lee AMARILLO (el mismo
  // reclamo del propietario en guests); el tono transición de
  // la casa es terracotta-400 (#C17F59): cálido, ámbar de
  // semáforo, jamás amarillo.
  alert: "var(--color-terracotta-400)",
  critical: "var(--color-rose-400)",
};

const EMPTY_STATE: AmbientState = {
  mode: "serene",
  healthScore: 0,
  healthGrade: "—",
  primaryColor: "var(--color-emerald-400)",
  pulseSpeed: "4s",
  vignetteOpacity: 0.02,
  fluidIntensity: 0.3,
  criticalCount: 0,
  highCount: 0,
  hasUrgentInsights: false,
  trend: 0,
};

export function useAmbientState(
  report: AiFinancialReport | null,
): AmbientState {
  const state = useMemo<AmbientState>(() => {
    if (!report) return EMPTY_STATE;

    const { health_score, financial_anomalies } = report;
    const score = health_score.total;
    const grade = health_score.grade;
    const trend = health_score.trend_vs_previous;

    const criticalCount = financial_anomalies.filter(
      (a) => a.severity === "critical",
    ).length;
    const highCount = financial_anomalies.filter(
      (a) => a.severity === "high",
    ).length;

    let mode: AmbientMode = "serene";
    if (criticalCount > 0 || score < 50) mode = "critical";
    else if (highCount > 0 || score < 70) mode = "alert";

    const defaults = MODE_DEFAULTS[mode];
    // G57·fix15b — el ambient habla el MODO (el semáforo), no el
    // grade: antes un B+ dorado teñía la página entera de golden
    // aunque los datos estuvieran mayormente sanos (medido en
    // vivo: vignette, command center y narrative thread todos
    // #C9A96E). Verde=todo bien · ámbar=transición · rojo=malo.
    void HEALTH_GRADE_CONFIG; // el color del grade vive en su badge
    const primaryColor = MODE_SEMAPHORE[mode];

    return {
      mode,
      healthScore: score,
      healthGrade: grade,
      primaryColor,
      pulseSpeed: defaults.pulseSpeed,
      vignetteOpacity: defaults.vignetteOpacity,
      fluidIntensity: defaults.fluidIntensity,
      criticalCount,
      highCount,
      hasUrgentInsights: criticalCount > 0 || highCount > 0,
      trend,
    };
  }, [report]);

  // Sync CSS custom properties to :root
  // WebGLBackground and vignette read these
  useEffect(() => {
    const root = document.documentElement;
    const props: Array<[string, string]> = [
      ["--ambient-mode", state.mode],
      ["--ambient-intensity", String(state.fluidIntensity)],
      ["--ambient-pulse-speed", state.pulseSpeed],
      ["--ambient-primary", state.primaryColor],
      ["--ambient-vignette", String(state.vignetteOpacity)],
    ];

    props.forEach(([k, v]) => root.style.setProperty(k, v));

    return () => {
      props.forEach(([k]) => root.style.removeProperty(k));
    };
  }, [state]);

  return state;
}