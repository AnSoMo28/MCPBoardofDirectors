// ═══════════════════════════════════════════════════════════
// src/features/sports/components/HeroInsight.tsx
// §B3.3 — Hero Insight
// Level 5+ Production Grade · Phase 33 "The Arena"
//
// The #1 priority insight, elevated above all other content.
// Full reasoning + metric + action button visible.
// Glow pulse responds to dashboard mode.
// Living Protocol: 7/7
//
// @version 2.0.0
// @phase   33 — "The Arena"
// @component HeroInsight
// ═══════════════════════════════════════════════════════════

import type { BaseInsight } from "@/shared/components/AdvisorBanner";
import type { SportsDashboardMode } from "../types";
import "./HeroInsight.css";
import { Button } from "@/shared/components/ui/Button";

// ═══════════════════════════════════════════════════════════
// §1 — TYPES
// ═══════════════════════════════════════════════════════════

export interface HeroInsightProps {
  insight: BaseInsight;
  ambientMode: SportsDashboardMode;
  /** G71·F1 — el click que faltaba: el hero nacía sin onClick y el
   * botón "Ver equipamiento" de la alerta crítica estaba muerto
   * (clase 3 de ghost: la UI existe, el wire no). El dashboard
   * cablea la ejecución (patrón finance G64: tool + stage). */
  onAction?: (insight: BaseInsight) => void;
  actionState?: "idle" | "loading" | "done" | "error";
}

// ═══════════════════════════════════════════════════════════
// §2 — CONSTANTS
// ═══════════════════════════════════════════════════════════

const SEVERITY_LABELS: Record<string, string> = {
  critical: "CRÍTICO",
  high: "ALERTA",
};

// ═══════════════════════════════════════════════════════════
// §3 — COMPONENT
// ═══════════════════════════════════════════════════════════

export function HeroInsight({
  insight,
  ambientMode,
  onAction,
  actionState = "idle",
}: HeroInsightProps) {
  return (
    <div
      className="spt-hero"
      data-severity={insight.severity}
      data-impact={insight.impact}
      data-mode={ambientMode}
      role="alert"
      aria-live="assertive"
      aria-label={`Insight prioritario: ${insight.title}`}
    >
      <div className="spt-hero__badge" data-severity={insight.severity}>
        {SEVERITY_LABELS[insight.severity] ?? insight.severity.toUpperCase()}
      </div>

      <h2 className="spt-hero__title">{insight.title}</h2>

      <p className="spt-hero__description">{insight.description}</p>

      {insight.metric && (
        <p className="spt-hero__metric">
          {insight.metric}: <strong>{insight.metricValue}</strong>
        </p>
      )}

      {insight.confidence != null && (
        <div className="spt-hero__confidence">
          <span className="spt-hero__confidence-label">Confianza</span>
          <div className="spt-hero__confidence-bar">
            <div
              className="spt-hero__confidence-fill"
              style={{ width: `${insight.confidence}%` }}
            />
          </div>
          <span className="spt-hero__confidence-value">{insight.confidence}%</span>
        </div>
      )}

      {insight.action && (
        <div className="spt-hero__actions">
          <Button
            variant="unstyled"
            type="button"
            className="spt-hero__action"
            data-approval={insight.action.approval}
            data-action-state={actionState}
            disabled={actionState === "loading"}
            onClick={() => onAction?.(insight)}
          >
            {actionState === "loading"
              ? "Consultando…"
              : actionState === "done"
                ? "✓ Consultado"
                : insight.action.label}
          </Button>
        </div>
      )}
    </div>
  );
}