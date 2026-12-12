// src/features/dashboard/ExecutiveDashboard.tsx
// ═══════════════════════════════════════════════════════════
// Executive Dashboard — Castillo Country Club
//
// Fase 16 — REWRITE
// + Consumes real backend data via get_executive_summary
// + Transform helpers from types.ts (NO MOCK_INLINE)
// + RevenueChart → RevenueSourcesChart (real data)
// + HitlQueue moved to ExecutiveIntelligenceStrip
// + AnomalyFeed + AgeBalanceWidget → E3 (on-demand/sub-page)
// - Eliminated ALL MOCK_INLINE constants
// - Eliminated HitlQueue from body (already in strip)
// - Eliminated duplicate get_operational_pulse query
//   (summary already includes operational data)
//
// Rules: #1 tokens, #2 no blur, #11 a11y, #14 EmptyState,
//        #17 Button, #18 reducedMotion, #20 breakpoint
// ═══════════════════════════════════════════════════════════

import { useState, useCallback, useMemo, useEffect } from "react";
import { useNavigate } from "react-router";
import { motion } from "framer-motion";
import { getGreeting } from "@/shared/lib/utils";
import { useAuthStore } from "@/stores/auth.store";
import { useMCPQuery, useMCPMutation } from "@/shared/hooks/useMCPQuery";
import { exportReport, buildExportData } from "@/shared/lib/exportReport";
import type { ExportMetadata } from "@/shared/lib/exportReport";
import { useQueryClient } from "@tanstack/react-query";
import { useReducedMotion } from "@/shared/hooks/useReducedMotion";
import { useBreakpoint } from "@/shared/hooks/useBreakpoint";
import { PageContainer } from "@/shared/components/layout/PageContainer";
import { Button, Skeleton, showToast } from "@/shared/components/ui";
import { SectionError } from "@/shared/components/layout/SectionError";
import { EmptyState } from "@/shared/components/ui/EmptyState";
import { AnomalyFeed } from "./components/AnomalyFeed";
import { AgeBalanceWidget } from "./components/AgeBalanceWidget";
import {
  Activity, AlertTriangle, Sparkles, RefreshCw, AlertCircle,
  Scale, ChevronRight, DollarSign, Users,
  ClipboardList, Download, FileSpreadsheet, FileText, Brain, LayoutDashboard,
} from "lucide-react";
import AIDecisionPanel from "@/shared/components/ai/AIDecisionPanel";
import {
  PeriodSelector,
  type DashboardPeriod,
} from "./components/PeriodSelector";
import { KPICards } from "./components/KPICards";
import { RevenueChart } from "./components/RevenueChart";
import { MembershipDonut } from "./components/MembershipDonut";
import { TopActivities } from "./components/TopActivities";
import {
  QuickActions,
  getDefaultActions,
} from "./components/QuickActions";
import YearOverYearToggle from "./components/YearOverYearToggle";
import { ExecutiveIntelligenceStrip } from "./components/ExecutiveIntelligenceStrip";
import { useGlobalData } from "@/features/dashboard/hooks/useGlobalData";
import { usePulseVitals } from "@/shared/hooks/usePulseVitals";
import { ThePulse } from "./components/ThePulse";
import { PulseStatusDot } from "./components/PulseStatusDot";
import { SignalBusDebugPanel } from "@/shared/components/layout/SignalBusDebugPanel";
import GlobalAdvisorBanner from "./components/GlobalAdvisorBanner";
import { PredictiveIntelligenceFeed } from "@/shared/components/ml/PredictiveIntelligenceFeed";

import { AdvisorActionModal } from "@/shared/components/ui/AdvisorActionModal";
import { ThinkingOrbInline } from "@/shared/components/ui/ThinkingOrbInline";

import type {
  KPIData,
  TierData,
  ActivityData,
  RevenueSourceData,
  DetectAnomaliesResponse,
  AgeGroupBalanceResponse,
  AnomalyUI,
  AdvisorRecommendation,
  AdvisorReactionInsight,
  AdvisorActionState,
  GlobalAdvisorInsight
} from "./types";
import { generateReactionInsight } from "@/shared/lib/reactionTemplate";
import {
  summaryToKPIs,
  buildTierData,
  buildActivityData,
  buildRevenueSources,
  anomalyToUI,
  ageGroupToUI,
  generateExecutiveRecommendations,
  RECO_PRIORITY_CONFIG,
} from "./types";
import { useChatStore } from "@/stores/chat.store";
import { callMCPTool, withLedgerContext } from "@/shared/lib/api";
import { DetailTabs } from "@/shared/components/layout/DetailTabs";
import './ExecutiveDashboard.css';

/* ══════════════════════════════════════════════════════════
   Skeleton
   ══════════════════════════════════════════════════════════ */

function DashboardSkeleton() {
  return (
    <div className="executive-dashboard space-y-6">
      <Skeleton className="h-12 w-80 rounded-[var(--radius-lg)]" />
      <Skeleton className="h-48 rounded-[var(--radius-lg)]" />
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3">
        {Array.from({ length: 6 }).map((_, i) => (
          <Skeleton
            key={i}
            className="h-28 rounded-[var(--radius-lg)]"
          />
        ))}
      </div>
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <Skeleton className="lg:col-span-2 h-80 rounded-[var(--radius-lg)]" />
        <Skeleton className="h-80 rounded-[var(--radius-lg)]" />
      </div>
    </div>
  );
}

/* ══════════════════════════════════════════════════════════
   Main Component
   ══════════════════════════════════════════════════════════ */

export default function ExecutiveDashboard() {
  const navigate = useNavigate();
  const user = useAuthStore((s) => s.user);
  const role = user?.role ?? "SOCIO";
  const reduced = useReducedMotion();
  useBreakpoint();
  const queryClient = useQueryClient();

  const [period, setPeriod] = useState<DashboardPeriod>(
    "current_quarter",
  );
  const [showAnomalies, setShowAnomalies] = useState(false);
  const [showAgeBalance, setShowAgeBalance] = useState(false);
  const [showPredictive, setShowPredictive] = useState(false);
  const [showAdvisor, setShowAdvisor] = useState(false);
  const [activeTab, setActiveTab] = useState<string>("pulse");


  /* ── Layer 0: Cross-domain data (F47-C) ────────────────── */
  // Replaces direct summaryQ + useGlobalAdvisor with null params.
  // useGlobalData fetches: executive summary, finance AI report,
  // events calendar, and HITL approvals across 3 servers.
  // H-13 FIXED: aiReport, calendarDays, pendingApprovals, todayEvents
  // are now real data instead of null/0.
  const globalData = useGlobalData({ period });
  const summary = globalData.summary;
  const globalInsights = globalData.insights;

  /* ── Layer 1: On-demand anomalies ─────────────────────── */
  const anomalyQ = useMCPQuery<DetectAnomaliesResponse>(
    "executive_dashboard",
    "detect_anomalies",
    {},
    { enabled: showAnomalies },
  );

  const anomalyUIList = useMemo<AnomalyUI[] | undefined>(
    () => anomalyQ.data?.anomalies?.map(anomalyToUI),
    [anomalyQ.data],
  );

  /* ── Layer 1: On-demand age balance ───────────────────── */
  const ageBalanceQ = useMCPQuery<AgeGroupBalanceResponse>(
    "executive_dashboard",
    "get_age_group_balance",
    { period },
    { enabled: showAgeBalance },
  );

  const ageBalanceData = useMemo(
    () =>
      ageBalanceQ.data ? ageGroupToUI(ageBalanceQ.data) : undefined,
    [ageBalanceQ.data],
  );

  /* ── Layer 1: On-demand ML Predictive Intelligence ──── */
  // G62 — dialecto dual: el backend manda forecast/report; los mocks
  // dev mandan revenue_forecast/churn_report/anomaly_report/
  // quality_report. El feed leía SOLO el dialecto backend → en modo
  // mock todo caía a null → "Inteligencia predictiva no disponible"
  // (el bug recurrente). Tipos con ambas claves opcionales.
  const revenueForecastQ = useMCPQuery<{ forecast?: import("@/shared/mocks/contracts").RevenueForecast | null; revenue_forecast?: import("@/shared/mocks/contracts").RevenueForecast | null }>(/* G56·fix14 — el backend manda `forecast`; el mock `revenue_forecast` */
    "ml_intelligence",
    "get_revenue_forecast",
    {},
    { enabled: showPredictive, staleTime: 300_000 },
  );
  const churnMLQ = useMCPQuery<{ report?: import("@/shared/mocks/contracts").ChurnMLReport | null; churn_report?: import("@/shared/mocks/contracts").ChurnMLReport | null }>(/* G56·fix14 — el backend manda `report`; el mock `churn_report` */
    "ml_intelligence",
    "get_churn_ml_scores",
    {},
    { enabled: showPredictive, staleTime: 120_000 },
  );
  const anomalyMLQ = useMCPQuery<{ report?: import("@/shared/mocks/contracts").AnomalyReport | null; anomaly_report?: import("@/shared/mocks/contracts").AnomalyReport | null }>(/* G56·fix14 — el backend manda `report`; el mock `anomaly_report` */
    "ml_intelligence",
    "get_anomaly_report",
    {},
    { enabled: showPredictive, staleTime: 120_000 },
  );
  const dataQualityQ = useMCPQuery<{ report?: import("@/shared/mocks/contracts").DataQualityReport | null; quality_report?: import("@/shared/mocks/contracts").DataQualityReport | null }>(/* G56·fix14 — el backend manda `report`; el mock `quality_report` */
    "ml_intelligence",
    "get_data_quality_report",
    {},
    { enabled: showPredictive, staleTime: 120_000 },
  );

  /* G65·fixH — ¿alguna query de ML cargando? (en la PRIMERA apertura de la
     sección, TODAS isLoading → orbe + fase textual, no un Skeleton mudo). */
  const anyMLLoading =
    revenueForecastQ.isLoading || churnMLQ.isLoading || anomalyMLQ.isLoading || dataQualityQ.isLoading;

  /* G65·fixH — tiempo mínimo de orbe: el mock resuelve en microtask → la
     carga dura 0 frames y la orbe JAMÁS era visible ("no me entero si es
     error o está cargando"). Un mínimo de 650ms garantiza que la orbe
     "pensando" se VEA en la primera apertura (el backend real, con latencia,
     la mostrará naturalmente); 2ª apertura (cache): datos al instante. */
  const [orbShownAt, setOrbShownAt] = useState<number | null>(null);
  useEffect(() => {
    if (anyMLLoading && orbShownAt === null) setOrbShownAt(performance.now());
    if (!anyMLLoading && orbShownAt !== null) {
      const elapsed = performance.now() - orbShownAt;
      if (elapsed < 650) {
        const wait = 650 - elapsed;
        const t = window.setTimeout(() => setOrbShownAt(null), wait);
        return () => window.clearTimeout(t);
      }
      setOrbShownAt(null);
    }
  }, [anyMLLoading, orbShownAt]);
  const orbVisible = orbShownAt !== null;

  /* ── Layer 2: Client-side advisor recommendations ────── */
  const recommendations = useMemo<AdvisorRecommendation[]>(
    () =>
      summary
        ? generateExecutiveRecommendations(
            summary,
            anomalyQ.data,
            ageBalanceQ.data,
          )
        : [],
    [summary, anomalyQ.data, ageBalanceQ.data],
  );

  // ── Sync advisor context to chat store ──
  const setAdvisorContext = useChatStore((s) => s.setAdvisorContext);
  const setExecuteAction = useChatStore((s) => s.setExecuteAction);


  /* ── The Pulse: Vital Signs (P63) ─────────────────────── */
  const pulseVitals = usePulseVitals({
    aiReport: globalData.aiReport ?? null,
    calendarDays: globalData.calendarDays ?? null,
    advisorInsights: globalInsights ?? [],
    causalChains: globalData.causalChains ?? [],
  });

  // Sync advisor context to chat store for global AIChatWidget
  useEffect(() => {
    if (globalInsights && globalInsights.length > 0) {
      setAdvisorContext({
        insights: globalInsights.map((i) => ({
          id: i.id,
          title: i.title,
          reasoning: i.reasoning,
          impact: i.impact,
          layer: i.layer,
        })),
        period,
        systemicRiskScore: globalInsights.find((i) => i.id === "systemic_risk")
          ? Number(globalInsights.find((i) => i.id === "systemic_risk")!.title.match(/\d+/)?.[0])
          : undefined,
      });
    }
    return () => setAdvisorContext(null);
  }, [globalInsights, period, setAdvisorContext]);

  
  /* ── Board Report mutation (HITL) ────────────────────── */
  const currentYear = new Date().getFullYear();
  const currentQuarter = useMemo(() => {
    const month = new Date().getMonth();
    if (month < 3) return "Q1";
    if (month < 6) return "Q2";
    if (month < 9) return "Q3";
    return "Q4";
  }, []);

  const boardReportMut = useMCPMutation(
    "executive_dashboard",
    "generate_quarterly_board_report",
    {
      onSuccess: (data: unknown) => {
        const d = data as { message: string };
        showToast({ type: "info", message: d.message });
      },
      onError: (err: Error) => {
        showToast({
          type: "error",
          message: err.message || "Error al generar informe",
        });
      },
    },
  );

  /* ── Export mutation (SEMI_AUTO) ──────────────────────── */
  const exportMut = useMCPMutation(
    "executive_dashboard",
    "export_report",
    {
      onSuccess: async (data: unknown, _variables) => {
        const d = data as { status: string; data: ExportMetadata };
        if (d.status === "success" && d.data) {
          const format = d.data.format;
          const exportData = buildExportData({
            summary: summary as Record<string, unknown> | null | undefined,
            aiReport: globalData.aiReport as Record<string, unknown> | null | undefined,
            period,
            userName: user?.name ?? "Miembro",
          });
          try {
            await exportReport(format, exportData, d.data);
            showToast({ type: "success", message: `Archivo ${d.data.file_name} descargado` });
          } catch (e) {
            console.error("[export] falló la generación:", e);
            showToast({ type: "error", message: "No se pudo generar el archivo de exportación" });
          }
        } else {
          showToast({ type: "success", message: "Exportación exitosa" });
        }
      },
      onError: (err: Error) => {
        showToast({
          type: "error",
          message: err.message || "Error al exportar",
        });
      },
    },
  );

  // ── Advisor Action Bridge (F21) ──
  const [actionStates, setActionStates] = useState<Record<string, AdvisorActionState>>({});
  // G64·fixA1b — los chips de "Acciones" del AIDecisionPanel (suggested_actions)
  // eran clicks muertos: el panel acepta onActionClick pero nadie lo pasaba.
  // Ahora cada action_type mapea a una tool REAL del registry y pasa por el
  // MISMO flujo de confirmación HITL del banner (modal → execute → reaction).
  const [suggestedInsight, setSuggestedInsight] = useState<GlobalAdvisorInsight | null>(null);

  const SUGGESTED_ACTION_TOOLS: Record<
    string,
    { server: string; tool: string; params: Record<string, unknown>; approval: "auto" | "semi" | "hitl"; confirm: string }
  > = {
    // "Revisar contratos F&B" — escaneo real de oportunidades financieras
    review: {
      server: "finance",
      tool: "finance_opportunities_scan",
      params: {},
      approval: "semi",
      confirm: "Se ejecutará un escaneo de oportunidades financieras para revisar los contratos de proveedores.",
    },
    // "Llamadas a familias at-risk" — análisis real de retención + familias top
    contact: {
      server: "member_engagement",
      tool: "members_churn_prevention",
      params: {},
      approval: "semi",
      confirm: "Se generará el análisis de retención con las familias en riesgo y su LTV para la campaña de llamadas.",
    },
    // "Reunión comité" — brief real de junta para la reunión
    meeting: {
      server: "finance",
      tool: "finance_board_briefing",
      params: {},
      approval: "hitl",
      confirm: "Se generará el brief de junta con los puntos de la reunión del comité.",
    },
    // "Reporte de cobranza" — reporte financiero real del período
    report: {
      server: "finance",
      tool: "finance_report_generate",
      params: { period: "Q1", report_type: "collection" },
      approval: "semi",
      confirm: "Se generará el reporte de cobranza del trimestre con las cuentas 30+ días.",
    },
  };

  const handleSuggestedAction = (action: {
    label: string;
    action_type: "contact" | "meeting" | "review" | "report";
    target?: string;
    priority: "high" | "medium" | "low";
  }) => {
    const mapping = SUGGESTED_ACTION_TOOLS[action.action_type];
    if (!mapping) {
      showToast({ type: "error", message: `Acción sin wiring: ${action.label}` });
      return;
    }
    const insight: GlobalAdvisorInsight = {
      id: `suggested_${action.action_type}_${Date.now()}`,
      impact: action.priority === "high" ? "high" : "medium",
      title: action.label,
      reasoning: action.target ? `Objetivo: ${action.target}` : "Acción sugerida por el análisis ejecutivo",
      confidence: 80,
      layer: "execution",
      domain: "global",
      action: {
        type: "mutate",
        server: mapping.server,
        tool: mapping.tool,
        params: mapping.params,
        approval_level: mapping.approval,
        label: action.label,
        confirm_message: mapping.confirm,
        estimated_impact: action.target,
      },
    };
    if (mapping.approval !== "auto") {
      setSuggestedInsight(insight);
      return;
    }
    void handleSuggestedExecute(insight);
  };

  const handleSuggestedExecute = async (insight: GlobalAdvisorInsight) => {
    const a = insight.action!;
    const id = insight.id;
    setActionStates((prev) => ({ ...prev, [id]: "loading" }));
    try {
      // G68·D1 — la línea de ejecución: fuente "panel" para la bitácora.
      await withLedgerContext(
        { source: "panel", approval: a.approval_level, label: a.label },
        () => callMCPTool(a.server, a.tool, a.params),
      );
      setActionStates((prev) => ({ ...prev, [id]: "done" }));
      setReactions((prev) => [...prev, generateReactionInsight(a, id)]);
      showToast({ type: "success", message: `Acción ejecutada: ${a.label}` });
      queryClient.invalidateQueries();
    } catch {
      setActionStates((prev) => ({ ...prev, [id]: "error" }));
      showToast({ type: "error", message: `Error al ejecutar: ${a.label}` });
    }
  };
  const [modalInsight, setModalInsight] = useState<GlobalAdvisorInsight | null>(null);
  const [isPlanLoading, setIsPlanLoading] = useState(false);
  const [briefResult, setBriefResult] = useState<import("@/shared/mocks/contracts").AdvisorBoardBriefResponse["brief"] | null>(null);
  // Advisor chat state managed by chat store (global)
  // ── Advisor Reaction System (F22b) ──
  const [reactions, setReactions] = useState<AdvisorReactionInsight[]>([]);

  const approveMut = useMCPMutation("hitl", "approve_request", {
    onSuccess: () => {
      showToast({ type: "success", message: "Solicitudes aprobadas" });
      globalData.summaryQuery.refetch();
    },
    onError: (err: Error) => showToast({ type: "error", message: err.message }),
  });

  const boardBriefMut = useMCPMutation("advisor_intelligence", "generate_board_brief", {
    onSuccess: (data: unknown) => {
      const d = data as { brief: import("@/shared/mocks/contracts").AdvisorBoardBriefResponse["brief"] };
      if (d.brief) {
        setBriefResult(d.brief);
      }
      showToast({ type: "success", message: "Briefing generado" });
    },
    onError: (err: Error) => showToast({ type: "error", message: err.message }),
  });

  const handleAdvisorExecute = async (insightId: string) => {
    const insight = globalInsights?.find((i) => i.id === insightId);
    if (!insight?.action) return;

    if (insight.action.approval_level !== "auto") {
      setModalInsight(insight);
      return;
    }

    setActionStates((prev) => ({ ...prev, [insightId]: "loading" }));
    try {
      // G68·D1 — fuente "panel": chips/botones directos del panel.
      await withLedgerContext(
        { source: "panel", approval: insight.action.approval_level, label: insight.action.label },
        async () => {
          if (insight.action!.server === "hitl") {
            await approveMut.mutateAsync(insight.action!.params);
          } else if (insight.action!.server === "advisor_intelligence") {
            await boardBriefMut.mutateAsync(insight.action!.params);
          } else if (insight.action!.server === "executive_dashboard") {
            await exportMut.mutateAsync(insight.action!.params);
          }
        },
      );
      setActionStates((prev) => ({ ...prev, [insightId]: "done" }));
      // ── Reaction System: generate reaction after successful execution ──
      setReactions((prev) => [...prev, generateReactionInsight(insight!.action!, insightId)]);
    } catch {
      setActionStates((prev) => ({ ...prev, [insightId]: "error" }));
    }
  };

  const handleModalConfirm = async () => {
    if (!modalInsight?.action) return;
    const insightId = modalInsight.id;
    const executedAction = modalInsight.action;
    setActionStates((prev) => ({ ...prev, [insightId]: "loading" }));
    try {
      // G68·D1 — la línea de ejecución: el "Confirmar ejecución" del
      // modal (ui-aam) queda en la bitácora con fuente "modal" +
      // approval + label humano. withLedgerContext anida el contexto
      // alrededor de las mutations (que también pasan por callMCPTool).
      await withLedgerContext(
        { source: "modal", approval: executedAction.approval_level, label: executedAction.label },
        async () => {
          if (executedAction.server === "executive_dashboard") {
            await exportMut.mutateAsync(executedAction.params);
          } else if (executedAction.server === "advisor_intelligence") {
            await boardBriefMut.mutateAsync(executedAction.params);
          }
        },
      );
      setActionStates((prev) => ({ ...prev, [insightId]: "done" }));
      setModalInsight(null);
      // ── Reaction System: generate reaction after HITL/SEMI confirmation ──
      setReactions((prev) => [...prev, generateReactionInsight(executedAction, insightId)]);
    } catch {
      setActionStates((prev) => ({ ...prev, [insightId]: "error" }));
    }
  };
  // ── Advisor Chat Action Bridge (F24) ──
  const handleChatAction = async (chatAction: {
        label: string;
        server: string;
        tool: string;
        params: Record<string, unknown>;
        approval_level: string;
      }) => {
        // Try to match to existing insight for reaction system
        const matchingInsight = globalInsights?.find(
          (i) =>
            i.action?.server === chatAction.server &&
            i.action?.tool === chatAction.tool,
        );

        const insightId = matchingInsight?.id ?? `chat_${chatAction.tool}`;
        const actionForReaction: import("@/shared/types/ai-intelligence").AdvisorCommand = matchingInsight?.action ?? {
          type: "mutate" as const,
          server: chatAction.server,
          tool: chatAction.tool,
          params: chatAction.params,
          approval_level: (chatAction.approval_level as "auto" | "semi" | "hitl") ?? "auto",
          label: chatAction.label,
          estimated_impact: "Por determinar",
        };

        // Route to correct mutation
        setActionStates((prev) => ({ ...prev, [insightId]: "loading" }));
        try {
          // G68·D1 — fuente "chat" para la bitácora de ejecución.
          await withLedgerContext(
            { source: "chat", approval: chatAction.approval_level, label: chatAction.label },
            () => callMCPTool(chatAction.server, chatAction.tool, chatAction.params),
          );

          setActionStates((prev) => ({ ...prev, [insightId]: "done" }));
          setReactions((prev) => [
            ...prev,
            generateReactionInsight(actionForReaction, insightId),
          ]);
          showToast({ type: "success", message: `Acción ejecutada: ${chatAction.label}` });
          queryClient.invalidateQueries(); // Invalidate all to refresh data
        } catch {
          setActionStates((prev) => ({ ...prev, [insightId]: "error" }));
          showToast({ type: "error", message: `Error al ejecutar: ${chatAction.label}` });
        }
      };

  // F24: bridge de acciones — expone el handler al widget global de chat
  useEffect(() => {
    setExecuteAction(handleChatAction);
    return () => setExecuteAction(null);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [globalInsights, setExecuteAction]);

  // G62 — el plan ya no es un toast fantasma: se guarda y se muestra
  // (bloque expandible bajo el banner del advisor, con las acciones
  // priorizadas y su detalle). "Plan AI genera pero no indica dónde"
  // curado: la superficie vive aquí mismo.
  const [planResult, setPlanResult] = useState<{
    items: Array<{ id?: string; title?: string; action?: string; priority?: string; reasoning?: string; impact?: string }>;
  } | null>(null);
  const [planOpen, setPlanOpen] = useState(true);

  const handleGeneratePlan = async () => {
    setIsPlanLoading(true);
    try {
      const result = await callMCPTool<{ plan?: { items?: unknown[] }; items?: unknown[] }>("advisor_intelligence", "generate_action_plan", {
        insights: (globalInsights ?? []).map((i) => ({
          id: i.id,
          title: i.title,
          reasoning: i.reasoning,
          impact: i.impact,
          layer: i.layer,
          confidence: i.confidence,
        })),
        role: role.toLowerCase(),
        timeframe: "week",
      });
      const items = (result?.plan?.items ?? result?.items ?? []) as {
        id?: string; title?: string; action?: string;
        priority?: string; reasoning?: string; impact?: string;
      }[];
      setPlanResult({ items });
      setPlanOpen(true);
      showToast({
        type: "success",
        message: `Plan generado: ${items.length} acciones priorizadas — visible abajo`,
      });
    } catch {
      showToast({ type: "error", message: "Error al generar plan" });
    } finally {
      setIsPlanLoading(false);
    }
  };

  /* ── Transform: backend → sub-component props ──────────── */
  const kpiData = useMemo<KPIData | undefined>(
    () => (summary ? summaryToKPIs(summary) : undefined),
    [summary],
  );

  const tierData = useMemo<TierData[] | undefined>(
    () =>
      summary
        ? buildTierData(summary.membership.by_tier)
        : undefined,
    [summary],
  );

  const activityData = useMemo<ActivityData[] | undefined>(
    () =>
      summary
        ? buildActivityData(summary.operational.top_activities)
        : undefined,
    [summary],
  );

  const revenueData = useMemo<RevenueSourceData[] | undefined>(
    () =>
      summary
        ? buildRevenueSources(summary.financial)
        : undefined,
    [summary],
  );

  /* ── Handlers ──────────────────────────────────────────── */
  const handlePeriodChange = useCallback(
    (newPeriod: DashboardPeriod) => setPeriod(newPeriod),
    [],
  );

  const quickActions = useMemo(
    () => getDefaultActions(role, navigate),
    [role, navigate],
  );

  /* ── Motion ────────────────────────────────────────────── */
  const fadeUp = reduced
    ? undefined
    : {
        initial: { opacity: 0, y: -8 },
        animate: { opacity: 1, y: 0 },
        transition: { duration: 0.3 },
      };

  /* ── Loading ───────────────────────────────────────────── */
  if (globalData.summaryQuery.isLoading && !summary) {
    return (
      <PageContainer title="Dashboard" subtitle="Cargando...">
        <DashboardSkeleton />
      </PageContainer>
    );
  }

  /* ── Error ─────────────────────────────────────────────── */
  if (globalData.summaryQuery.error && !summary) {
    return (
      <PageContainer title="Dashboard">
        <div className="p-8 text-center rounded-[var(--radius-lg)] bg-[var(--color-surface-2)] border border-white/[0.06]">
          <AlertCircle className="w-12 h-12 mx-auto mb-4 text-[var(--color-rose-400)]" />
          <p className="text-lg font-[family-name:var(--font-ui)] text-[var(--color-silver-200)]">
            No se pudo cargar el dashboard
          </p>
          <p className="text-sm mt-2 text-[var(--color-silver-400)] font-[family-name:var(--font-ui)]">
            {globalData.summaryQuery.error instanceof Error
              ? globalData.summaryQuery.error.message
              : "Error desconocido"}
          </p>
          <Button
            variant="secondary"
            onClick={() => globalData.summaryQuery.refetch()}
            className="mt-4"
            icon={<RefreshCw className="w-4 h-4" />}
          >
            Reintentar
          </Button>
        </div>
      </PageContainer>
    );
  }

  /* ── Render ────────────────────────────────────────────── */
  return (
    <PageContainer
      title={`${getGreeting()}, ${user?.name ?? "Miembro"}`}
      subtitle="Resumen ejecutivo del club"
    >
      <div className="space-y-6">
        {/* ── Dashboard Nav Bar (tabs + period, integrated) ── */}
        <motion.div {...(fadeUp ?? {})}>
          <DetailTabs
            ariaLabel="Secciones del dashboard"
            className="glass-tab-bar"
            tabs={[
              {
                id: "pulse",
                label: "El Pulso",
                icon: Activity,
                indicator: (
                  <PulseStatusDot
                    criticalCount={pulseVitals.criticalCount}
                    warningCount={pulseVitals.warningCount}
                  />
                ),
              },
              {
                id: "dashboard",
                label: "Dashboard Ejecutivo",
                icon: LayoutDashboard,
              },
            ]}
            active={activeTab}
            onChange={setActiveTab}
          />

          {/* Period Selector — below tabs, right-aligned */}
          <div className="flex justify-end mt-2">
            <PeriodSelector value={period} onChange={handlePeriodChange} />
          </div>
        </motion.div>

        {/* Tab: El Pulso — Full vital signs experience */}
        {activeTab === "pulse" && (
          <ThePulse
            mode="expanded"
            vitals={pulseVitals.vitals}
            globalScore={pulseVitals.globalScore}
            criticalCount={pulseVitals.criticalCount}
            warningCount={pulseVitals.warningCount}
            loadedCount={pulseVitals.loadedCount}
            totalCount={pulseVitals.totalCount}
            expandVitals={pulseVitals.expandVitals}
            onToggleExpand={() => pulseVitals.setExpandVitals(!pulseVitals.expandVitals)}
            hasOnDemandVitals={pulseVitals.hasOnDemandVitals}
            radarRings={pulseVitals.radarRings}
          />
        )}

        {/* Tab: Dashboard Ejecutivo — Original dashboard content */}
        {activeTab === "dashboard" && (
          <>

        {/* Global Cross-Agent Advisor (F20) */}
        {(globalInsights ?? []).length > 0 && (
          <motion.div
            {...(fadeUp ?? {})}
            transition={{ ...fadeUp?.transition, delay: 0.03 }}
          >
            <GlobalAdvisorBanner
              insights={globalInsights ?? []}
              onExecute={handleAdvisorExecute}
              actionStates={actionStates}
              reactions={reactions}
              onGeneratePlan={handleGeneratePlan}
              isPlanLoading={isPlanLoading}
              financialContext={globalData.aiReport}
              eventsContext={globalData.calendarDays}
              briefData={briefResult}
              onCloseBrief={() => setBriefResult(null)}
              onAskAdvisor={() => useChatStore.getState().setOpen(true)}
              causalChains={globalData.causalChains}
            />

            {/* G62 — Plan AI con superficie real (antes solo toast). */}
            {planResult && planResult.items.length > 0 && (
              <motion.div
                {...(fadeUp ?? {})}
                className="exec-plan"
                data-testid="exec-plan-result"
              >
                <div className="exec-plan__header">
                  <h3 className="exec-plan__title">
                    Plan de Acción AI — {planResult.items.length} acciones priorizadas
                  </h3>
                  <Button variant="ghost" size="sm" onClick={() => setPlanOpen((v) => !v)}>
                    {planOpen ? "Ocultar" : "Ver plan"}
                  </Button>
                </div>
                {planOpen && (
                  <ol className="exec-plan__list">
                    {planResult.items.map((it, idx) => (
                      <li
                        key={it.id ?? idx}
                        className="exec-plan__item"
                      >
                        <span className="exec-plan__num">
                          {String(idx + 1).padStart(2, "0")}
                        </span>
                        <div className="exec-plan__body">
                          <p className="exec-plan__action">
                            {it.title ?? it.action ?? "Acción"}
                          </p>
                          {(it.reasoning || it.impact) && (
                            <p className="exec-plan__meta">
                              {it.reasoning}
                              {it.impact ? ` — Impacto: ${it.impact}` : ""}
                            </p>
                          )}
                          {it.priority && (
                            <span className="exec-plan__priority">
                              {it.priority}
                            </span>
                          )}
                        </div>
                      </li>
                    ))}
                  </ol>
                )}
              </motion.div>
            )}


            {modalInsight?.action && (
              <AdvisorActionModal
                isOpen={!!modalInsight}
                onClose={() => setModalInsight(null)}
                onConfirm={handleModalConfirm}
                action={modalInsight.action}
                insightTitle={modalInsight.title}
                insightReasoning={modalInsight.reasoning}
                executionState={actionStates[modalInsight.id] ?? "idle"}
              />
            )}

            {/* G64·fixA1b — los chips de "Acciones" del panel de decisión pasan
                por el MISMO modal HITL: confirmación → execute → reaction. */}
            {suggestedInsight?.action && (
              <AdvisorActionModal
                isOpen={!!suggestedInsight}
                onClose={() => setSuggestedInsight(null)}
                onConfirm={() => {
                  void handleSuggestedExecute(suggestedInsight);
                  setSuggestedInsight(null);
                }}
                action={suggestedInsight.action}
                insightTitle={suggestedInsight.title}
                insightReasoning={suggestedInsight.reasoning}
                executionState={actionStates[suggestedInsight.id] ?? "idle"}
              />
            )}
          </motion.div>
        )}


        {/* Signal Bus Debug (DEV-only — F47-E) */}
        {import.meta.env.DEV && (
          <SignalBusDebugPanel />
        )}

        {/* Intelligence Strip (own queries: health, approvals, calendar) */}
        <motion.div
          {...(fadeUp ?? {})}
          transition={{ ...fadeUp?.transition, delay: 0.05 }}
        >
          <ExecutiveIntelligenceStrip
            period={period}
            kpiRevenue={kpiData?.revenue}
            kpiRevenueChange={kpiData?.revenueChange}
          />
        </motion.div>

        {/* AI Decision Panel (on-demand — Regla #19) */}
        <motion.div
          {...(fadeUp ?? {})}
          transition={{ ...fadeUp?.transition, delay: 0.10 }}
        >
          {/* G64·fixA1b — onActionClick cableado: los chips de Acciones ejecutan
              tools reales del registry vía handleSuggestedAction (antes muertos). */}
          <AIDecisionPanel
            scope="executive"
            period={period}
            onActionClick={handleSuggestedAction}
          />
        </motion.div>

        {/* KPI cards — YoY context (disabled until backend provides) */}
        <motion.div
          {...(fadeUp ?? {})}
          transition={{ ...fadeUp?.transition, delay: 0.15 }}
        >
          {kpiData && (
            <YearOverYearToggle yoyData={null}>
              <KPICards data={kpiData} />
            </YearOverYearToggle>
          )}
        </motion.div>

        {/* Charts: Revenue Sources (2/3) + Membership Donut (1/3) */}
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          <div className="lg:col-span-2">
            {revenueData && <RevenueChart data={revenueData} />}
          </div>
          <div>{tierData && <MembershipDonut data={tierData} />}</div>
        </div>

        {/* Top Activities */}
        {activityData && <TopActivities data={activityData} />}

        {/* ═══════════════════════════════════════════════════
           INTELIGENCIA DEL CLUB — Grouped Intelligence CTAs
           ═══════════════════════════════════════════════════ */}
        <section className="space-y-4">
          <div className="flex items-center gap-2">
            <Sparkles className="w-5 h-5 text-[var(--color-gold-400)]" />
            <h2 className="text-lg font-semibold text-[var(--color-silver-100)] font-[family-name:var(--font-display)]">
              Inteligencia del Club
            </h2>
          </div>

          {/* Intelligence grid — 3 columns on desktop */}
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
            {/* Card 1: Anomalías */}
            {showAnomalies ? (
              <div className="sm:col-span-2 lg:col-span-3 space-y-3">
                <div className="flex items-center justify-between">
                  <h3 className="text-base font-semibold text-[var(--color-silver-100)] font-[family-name:var(--font-display)]">
                    Alertas inteligentes
                  </h3>
                  <Button
                    variant="ghost"
                    size="sm"
                    onClick={() => setShowAnomalies(false)}
                  >
                    Ocultar
                  </Button>
                </div>
                {anomalyQ.isLoading && <Skeleton className="h-48 rounded-[var(--radius-lg)]" />}
                {anomalyQ.isError && (
                  <SectionError
                    title="Error al cargar alertas"
                    description="No se pudieron cargar las alertas inteligentes."
                    onRetry={() => anomalyQ.refetch()}
                  />
                )}
                {anomalyUIList && anomalyUIList.length === 0 && (
                  <EmptyState
                    icon={<AlertTriangle size={40} strokeWidth={1} />}
                    title="Sin alertas activas"
                    description="El club opera dentro de los parámetros normales."
                  />
                )}
                {anomalyUIList && anomalyUIList.length > 0 && (
                  <AnomalyFeed
                    anomalies={anomalyUIList}
                    onAnomalyClick={(anomaly) => {
                      navigate(
                        `/admin/${anomaly.category === "membership" ? "families" : anomaly.category}`,
                      );
                    }}
                  />
                )}
              </div>
            ) : (
              <motion.div
                initial={reduced ? false : { opacity: 0, y: 12 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.3, delay: 0 }}
              >
                <Button
                  variant="secondary"
                  onClick={() => setShowAnomalies(true)}
                  className="w-full p-4 rounded-[var(--radius-lg)] justify-start hover:border-[var(--color-amber-400)]/20 group h-full active:scale-100"
                >
                  <div className="flex items-start gap-3 w-full">
                    <div className="p-2 rounded-md bg-[color-mix(in srgb,var(--color-amber-400)12%,transparent)] flex-shrink-0">
                      <AlertTriangle size={20} strokeWidth={1.5} className="text-[var(--color-amber-400)]" />
                    </div>
                    <div className="flex-1 min-w-0 text-left">
                      <p className="text-sm font-semibold text-[var(--color-silver-200)]">
                        Anomalías
                      </p>
                      <p className="text-xs text-[var(--color-silver-400)] mt-0.5">
                        Detección inteligente de irregularidades
                      </p>
                    </div>
                    <ChevronRight size={16} strokeWidth={1.5} className="text-[var(--color-silver-500)] group-hover:text-[var(--color-silver-300)] transition-colors flex-shrink-0 mt-1" />
                  </div>
                </Button>
              </motion.div>
            )}

            {/* Card 2: Balance etario */}
            {showAgeBalance ? (
              <div className="sm:col-span-2 lg:col-span-3 space-y-3">
                <div className="flex items-center justify-between">
                  <h3 className="text-base font-semibold text-[var(--color-silver-100)] font-[family-name:var(--font-display)]">
                    Balance etario
                  </h3>
                  <Button variant="ghost" size="sm" onClick={() => setShowAgeBalance(false)}>
                    Ocultar
                  </Button>
                </div>
                {ageBalanceQ.isLoading && <Skeleton className="h-72 rounded-[var(--radius-lg)]" />}
                {ageBalanceQ.isError && (
                  <SectionError
                    title="Error al cargar balance etario"
                    description="No se pudieron obtener los datos demográficos."
                    onRetry={() => ageBalanceQ.refetch()}
                  />
                )}
                {ageBalanceData && (
                  <AgeBalanceWidget
                    data={ageBalanceData}
                    giniCoefficient={ageBalanceQ.data?.gini_coefficient ?? 0}
                    aiRecommendation={ageBalanceQ.data?.recommendations?.[0]}
                  />
                )}
              </div>
            ) : (
              <motion.div
                initial={reduced ? false : { opacity: 0, y: 12 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.3, delay: 0.08 }}
              >
                <Button
                  variant="secondary"
                  onClick={() => setShowAgeBalance(true)}
                  className="w-full p-4 rounded-[var(--radius-lg)] justify-start hover:border-[var(--color-teal-400)]/20 group h-full active:scale-100"
                >
                  <div className="flex items-start gap-3 w-full">
                    <div className="p-2 rounded-md bg-[color-mix(in srgb,var(--color-teal-400)12%,transparent)] flex-shrink-0">
                      <Scale size={20} strokeWidth={1.5} className="text-[var(--color-teal-400)]" />
                    </div>
                    <div className="flex-1 min-w-0 text-left">
                      <p className="text-sm font-semibold text-[var(--color-silver-200)]">
                        Balance etario
                      </p>
                      <p className="text-xs text-[var(--color-silver-400)] mt-0.5">
                        Distribución por grupo etario y coeficiente de Gini
                      </p>
                    </div>
                    <ChevronRight size={16} strokeWidth={1.5} className="text-[var(--color-silver-500)] group-hover:text-[var(--color-silver-300)] transition-colors flex-shrink-0 mt-1" />
                  </div>
                </Button>
              </motion.div>
            )}

            {/* Card 3: Predictivo ML */}
            {showPredictive ? (
              <div className="sm:col-span-2 lg:col-span-3 space-y-3">
                <div className="flex items-center justify-between">
                  <h3 className="text-base font-semibold text-[var(--color-silver-100)] font-[family-name:var(--font-display)]">
                    Inteligencia Predictiva
                  </h3>
                  <Button variant="ghost" size="sm" onClick={() => setShowPredictive(false)}>
                    Ocultar
                  </Button>
                </div>
                {/* G65·fixH — el orbe del paquete durante la carga: antes un
                    Skeleton mudo ("no me entero si es error o está cargando");
                    ahora la orbe pensante + fase textual visible desde la
                    PRIMERA carga. Las queries de esta sección son on-demand
                    (enabled: showPredictive) → su isLoading es la PRIMERA vez. */}
                {orbVisible && (
                  <div className="exec-predictive-loading" role="status" aria-label="Cargando inteligencia predictiva">
                    <ThinkingOrbInline state="analizando" size={32} paused={reduced} />
                    <div className="exec-predictive-loading__text">
                      <p className="exec-predictive-loading__title">Analizando datos del club…</p>
                      <p className="exec-predictive-loading__meta">
                        Revenue forecast · churn ML · anomalías · calidad de datos
                      </p>
                    </div>
                  </div>
                )}
                {(revenueForecastQ.isError || anomalyMLQ.isError) && !orbVisible && (
                  <SectionError
                    title="Error al cargar datos predictivos"
                    description="No se pudieron obtener los reportes de ML."
                    onRetry={() => {
                      revenueForecastQ.refetch();
                      churnMLQ.refetch();
                      anomalyMLQ.refetch();
                      dataQualityQ.refetch();
                    }}
                  />
                )}
                {/* G65·fixH — durante la carga SOLO el orbe (arriba); el feed
                    se monta al terminar. Antes: "Inteligencia predictiva no
                    disponible" aparecía DURANTE la carga y parecía un error
                    ("no me entero si es error o está cargando"). */}
                {!orbVisible && (
                  <PredictiveIntelligenceFeed
                    revenueForecast={revenueForecastQ.data?.forecast ?? revenueForecastQ.data?.revenue_forecast ?? null}
                    churnReport={churnMLQ.data?.report ?? churnMLQ.data?.churn_report ?? null}
                    anomalyReport={anomalyMLQ.data?.report ?? anomalyMLQ.data?.anomaly_report ?? null}
                    dataQuality={dataQualityQ.data?.report ?? dataQualityQ.data?.quality_report ?? null}
                    onNavigateToML={() => navigate("/admin/ml")}
                  />
                )}
              </div>
            ) : (
              <motion.div
                initial={reduced ? false : { opacity: 0, y: 12 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.3, delay: 0.16 }}
              >
                <Button
                  variant="secondary"
                  onClick={() => setShowPredictive(true)}
                  className="w-full p-4 rounded-[var(--radius-lg)] justify-start hover:border-[var(--color-gold-400)]/20 group h-full active:scale-100"
                >
                  <div className="flex items-start gap-3 w-full">
                    <div className="p-2 rounded-md bg-[color-mix(in srgb,var(--color-gold-400)12%,transparent)] flex-shrink-0">
                      <Brain size={20} strokeWidth={1.5} className="text-[var(--color-gold-400)]" />
                    </div>
                    <div className="flex-1 min-w-0 text-left">
                      <p className="text-sm font-semibold text-[var(--color-silver-200)]">
                        Predictivo ML
                      </p>
                      <p className="text-xs text-[var(--color-silver-400)] mt-0.5">
                        Revenue forecast, churn, anomalías y calidad de datos
                      </p>
                    </div>
                    <ChevronRight size={16} strokeWidth={1.5} className="text-[var(--color-silver-500)] group-hover:text-[var(--color-silver-300)] transition-colors flex-shrink-0 mt-1" />
                  </div>
                </Button>
              </motion.div>
            )}

            {/* Card 4: Recomendaciones IA */}
            {showAdvisor ? (
              <div className="sm:col-span-2 lg:col-span-3">
                <div className="rounded-[var(--radius-lg)] bg-[var(--color-surface-2)] border border-white/[0.06] shadow-[var(--shadow-card)] p-6">
                  <div className="flex items-center justify-between mb-5">
                    <div className="flex items-center gap-2">
                      <Sparkles size={20} strokeWidth={1.5} className="text-[var(--color-gold-400)]" />
                      <h3 className="text-base font-semibold text-[var(--color-silver-100)] font-[family-name:var(--font-display)]">
                        Recomendaciones Ejecutivas
                      </h3>
                    </div>
                    <Button variant="ghost" size="sm" onClick={() => setShowAdvisor(false)}>
                      Ocultar
                    </Button>
                  </div>

                  {recommendations.length === 0 ? (
                    <EmptyState
                      icon={<Sparkles size={40} strokeWidth={1} />}
                      title="Sin recomendaciones"
                      description="Todos los indicadores están dentro de los parámetros esperados."
                    />
                  ) : (
                    <div className="space-y-3">
                      {recommendations.map((rec) => (
                        <div
                          key={rec.id}
                          className="p-4 rounded-[var(--radius-md)] border border-white/[0.06] transition-all duration-200 hover:shadow-[var(--shadow-card)]"
                        >
                          <div className="flex items-center gap-2 mb-2">
                            <span
                              className="px-2 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider font-[family-name:var(--font-mono)]"
                              style={{
                                backgroundColor: RECO_PRIORITY_CONFIG[rec.priority].bg,
                                color: RECO_PRIORITY_CONFIG[rec.priority].color,
                              }}
                            >
                              {RECO_PRIORITY_CONFIG[rec.priority].label}
                            </span>
                          </div>
                          <p className="text-sm font-semibold text-[var(--color-silver-200)] font-[family-name:var(--font-ui)] mb-1">
                            {rec.title}
                          </p>
                          <p className="text-xs text-[var(--color-silver-400)] font-[family-name:var(--font-ui)] mb-3">
                            {rec.description}
                          </p>
                          <Button
                            variant="ghost"
                            size="sm"
                            onClick={() => {
                              navigate(rec.action.route);
                              showToast({ type: "info", message: rec.action.toast });
                            }}
                            icon={<ChevronRight size={14} strokeWidth={1.5} />}
                          >
                            {rec.action.label}
                          </Button>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              </div>
            ) : (
              <motion.div
                initial={reduced ? false : { opacity: 0, y: 12 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.3, delay: 0.24 }}
              >
                <Button
                  variant="secondary"
                  onClick={() => setShowAdvisor(true)}
                  className="w-full p-4 rounded-[var(--radius-lg)] justify-start hover:border-[var(--color-gold-400)]/20 group h-full active:scale-100"
                >
                  <div className="flex items-start gap-3 w-full">
                    <div className="p-2 rounded-md bg-[color-mix(in srgb,var(--color-gold-400)12%,transparent)] flex-shrink-0">
                      <Sparkles size={20} strokeWidth={1.5} className="text-[var(--color-gold-400)]" />
                    </div>
                    <div className="flex-1 min-w-0 text-left">
                      <p className="text-sm font-semibold text-[var(--color-silver-200)]">
                        Recomendaciones IA
                      </p>
                      <p className="text-xs text-[var(--color-silver-400)] mt-0.5">
                        Acciones priorizadas con análisis inteligente
                      </p>
                    </div>
                    <ChevronRight size={16} strokeWidth={1.5} className="text-[var(--color-silver-500)] group-hover:text-[var(--color-silver-300)] transition-colors flex-shrink-0 mt-1" />
                  </div>
                </Button>
              </motion.div>
            )}
          </div>
        </section>

        {/* ═══════════════════════════════════════════════════
           NAVEGACIÓN RÁPIDA
           ═══════════════════════════════════════════════════ */}
        <section className="space-y-3">
          <h2 className="text-sm font-semibold text-[var(--color-silver-400)] font-[family-name:var(--font-ui)] uppercase tracking-wider">
            Navegación rápida
          </h2>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <motion.div
              initial={reduced ? false : { opacity: 0, y: 12 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.3, delay: 0.32 }}
            >
              <Button
                variant="secondary"
                onClick={() => navigate("/admin/finance")}
                className="w-full p-4 rounded-[var(--radius-lg)] justify-start hover:border-[var(--color-gold-400)]/20 group active:scale-100"
              >
                <div className="flex items-center gap-3 w-full">
                  <div className="p-2 rounded-md bg-[color-mix(in srgb,var(--color-gold-400)12%,transparent)] flex-shrink-0">
                    <DollarSign size={20} strokeWidth={1.5} className="text-[var(--color-gold-400)]" />
                  </div>
                  <div className="flex-1 min-w-0 text-left">
                    <p className="text-sm font-semibold text-[var(--color-silver-200)]">Detalle financiero</p>
                    <p className="text-xs text-[var(--color-silver-400)]">P&L, presupuestos, análisis con IA</p>
                  </div>
                  <ChevronRight size={16} strokeWidth={1.5} className="text-[var(--color-silver-500)] group-hover:text-[var(--color-silver-300)] transition-colors flex-shrink-0" />
                </div>
              </Button>
            </motion.div>

            <motion.div
              initial={reduced ? false : { opacity: 0, y: 12 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.3, delay: 0.40 }}
            >
              <Button
                variant="secondary"
                onClick={() => navigate("/admin/families")}
                className="w-full p-4 rounded-[var(--radius-lg)] justify-start hover:border-[var(--color-teal-400)]/20 group active:scale-100"
              >
                <div className="flex items-center gap-3 w-full">
                  <div className="p-2 rounded-md bg-[color-mix(in srgb,var(--color-teal-400)12%,transparent)] flex-shrink-0">
                    <Users size={20} strokeWidth={1.5} className="text-[var(--color-teal-400)]" />
                  </div>
                  <div className="flex-1 min-w-0 text-left">
                    <p className="text-sm font-semibold text-[var(--color-silver-200)]">Salud de membresía</p>
                    <p className="text-xs text-[var(--color-silver-400)]">Familias, tiers, engagement, churn</p>
                  </div>
                  <ChevronRight size={16} strokeWidth={1.5} className="text-[var(--color-silver-500)] group-hover:text-[var(--color-silver-300)] transition-colors flex-shrink-0" />
                </div>
              </Button>
            </motion.div>
          </div>
        </section>

        {/* ═══════════════════════════════════════════════════
           INFORMES Y EXPORTACIÓN — Compact
           ═══════════════════════════════════════════════════ */}
        <motion.div
          initial={reduced ? false : { opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.3, delay: 0.48 }}
        >
          <div className="rounded-[var(--radius-lg)] bg-[var(--color-surface-2)] border border-white/[0.06] shadow-[var(--shadow-card)] p-4 sm:p-5">
            <div className="flex items-center justify-between mb-4">
              <div className="flex items-center gap-2">
                <FileText size={18} strokeWidth={1.5} className="text-[var(--color-gold-400)]" />
                <h3 className="text-sm font-semibold text-[var(--color-silver-100)] font-[family-name:var(--font-ui)]">
                  Informes y Exportación
                </h3>
              </div>
            </div>
            <div className="flex flex-wrap gap-2">
              <Button
                variant="primary"
                size="sm"
                onClick={() => boardReportMut.mutate({
                  year: currentYear,
                  quarter: currentQuarter,
                  requested_by: user?.name ?? "unknown",
                })}
                disabled={boardReportMut.isPending}
                icon={boardReportMut.isPending ? (
                  <div className="w-3.5 h-3.5 border-2 border-white/30 border-t-white rounded-full animate-spin" />
                ) : (
                  <ClipboardList size={14} strokeWidth={1.5} />
                )}
              >
                Informe {currentQuarter} {currentYear}
              </Button>
              <Button
                variant="ghost"
                size="sm"
                onClick={() => exportMut.mutate({ report_type: "executive_summary", export_format: "pdf", audience: "internal" })}
                disabled={exportMut.isPending}
                icon={<Download size={14} strokeWidth={1.5} />}
              >
                PDF
              </Button>
              <Button
                variant="ghost"
                size="sm"
                onClick={() => exportMut.mutate({ report_type: "executive_summary", export_format: "excel", audience: "internal" })}
                disabled={exportMut.isPending}
                icon={<FileSpreadsheet size={14} strokeWidth={1.5} />}
              >
                Excel
              </Button>
              <Button
                variant="ghost"
                size="sm"
                onClick={() => exportMut.mutate({ report_type: "executive_summary", export_format: "csv", audience: "internal" })}
                disabled={exportMut.isPending}
                icon={<FileText size={14} strokeWidth={1.5} />}
              >
                CSV
              </Button>
            </div>
          </div>
        </motion.div>
          </>
        )}
      </div>

      {/* Quick Actions FAB */}
      <QuickActions actions={quickActions} />



    </PageContainer>
  );
}
