/**
 * useCulturalData — Data Orchestrator Hook (Hook 1 of Two-Hook Pattern)
 *
 * Responsible for ONE thing: fetching and caching all MCP data
 * that the Cultural domain needs. No computation, no transformation,
 * no business logic — pure data orchestration.
 *
 * Uses useMCPQuery for each backend call with appropriate stale times
 * from CULTURAL_FRESHNESS_TIERS in config.ts.
 *
 * Two-Hook Pattern:
 * ┌─────────────────────┐     ┌──────────────────────────┐
 * │  useCulturalData    │────▶│  useCulturalDashboard    │
 * │  (Data Orchestrator)│     │  (Neural Hub)            │
 * │                     │     │                          │
 * │  10 MCP queries     │     │  engines §C1-§C10        │
 * │  stale time mgmt    │     │  advisor R1-R20          │
 * │  loading/error      │     │  deriveCulturalDashboard │
 * └─────────────────────┘     └──────────────────────────┘
 *
 * @module cultural/hooks/useCulturalData
 */

import { useMemo } from 'react';

import { useMCPQuery } from '@/shared/hooks/useMCPQuery';
import { useAuthStore } from '@/stores/auth.store';

import type {
  CulturalSummary,
  CulturalAnalytics,
  CulturalEvent,
  CulturalProposal,
  EntertainmentAct,
  CulturalProgram,
  ArtExhibition,
  CalendarItem,
} from '../types';
import type {
  MemberAttendanceRecord,
  MemberCulturalPreferences,
} from '../lib/tasteProfile';
import {
  CULTURAL_MCP_SERVER,
  CULTURAL_MCP_TOOLS,
  CULTURAL_FRESHNESS_TIERS,
} from '../config';
import {
  unwrapEnvelope,
  unwrapObject,
  unwrapPydantic,
  type CulturalWire,
} from './adaptCulturalWire';

/* ══════════════════════════════════════════════════════════
   Wire contract (G55 · fix 7 — crash useCulturalDashboard)

   El backend envía TODOS los tools cultural como sobres
   {status, message, <clave>: [...]}. Este hook antes tipaba
   cada respuesta como el array pelado — la aserción mentía en
   runtime y `.map` reventaba. Ahora cada query se declara
   `CulturalWire` (unknown) y el adapter lo desenvuelve según
   el contrato REAL del tool (ver adaptCulturalWire.ts).
   ══════════════════════════════════════════════════════════ */

// ══════════════════════════════════════════════════════════
//  RETURN TYPE
// ══════════════════════════════════════════════════════════

export interface CulturalDataReturn {
  // ── Summary & Analytics ──
  summary: CulturalSummary | undefined;
  analytics: CulturalAnalytics | undefined;

  // ── Calendar ──
  calendar: CalendarItem[] | undefined;

  // ── Entities ──
  events: CulturalEvent[] | undefined;
  entertainmentActs: EntertainmentAct[] | undefined;
  programs: CulturalProgram[] | undefined;
  exhibitions: ArtExhibition[] | undefined;

  // ── Member-specific ──
  memberHistory: MemberAttendanceRecord[] | undefined;
  memberPreferences: MemberCulturalPreferences | undefined;

  // ── AI Proposals ──
  proposals: CulturalProposal[] | undefined;

  // ── State ──
  isLoading: boolean;
  isReady: boolean;
  error: Error | null;

  // ── Actions ──
  refetchAll: () => void;
  refetchSummary: () => void;
  refetchAnalytics: () => void;
  refetchCalendar: () => void;
  refetchEntities: () => void;
}

// ══════════════════════════════════════════════════════════
//  HOOK
// ══════════════════════════════════════════════════════════

/**
 * Fetches and caches all Cultural domain MCP data.
 *
 * @param memberId — Optional. Enables member-specific queries.
 * @returns CulturalDataReturn with all data + state + actions.
 */
export function useCulturalData(memberId?: string): CulturalDataReturn {
  const { user } = useAuthStore();
  // user type may not contain clubId in its TypeScript definition; access dynamically
  const clubId = (user as any)?.clubId ?? '';

  // ── 1. Cultural Summary ──
  const summaryQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.SUMMARY,
    { club_id: clubId },
    { staleTime: CULTURAL_FRESHNESS_TIERS.SUMMARY },
  );

  // ── 2. Cultural Analytics ──
  const analyticsQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.ANALYTICS,
    { club_id: clubId },
    { staleTime: CULTURAL_FRESHNESS_TIERS.ANALYTICS },
  );

  // ── 3. Cultural Calendar ──
  const calendarQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.CALENDAR,
    { club_id: clubId },
    { staleTime: CULTURAL_FRESHNESS_TIERS.CALENDAR },
  );

  // ── 4. Cultural Events ──
  // manage_social_events(action:"list") → sobre {status, events: [...]}
  const eventsQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.EVENTS_LIST,
    { action: 'list' },
    { staleTime: CULTURAL_FRESHNESS_TIERS.ENTITIES },
  );

  // ── 5. Entertainment Acts ──
  // manage_entertainment_acts(action:"list") → sobre {status, acts: [...]}
  const entertainmentQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.ENTERTAINMENT_LIST,
    { action: 'list' },
    { staleTime: CULTURAL_FRESHNESS_TIERS.ENTITIES },
  );

  // ── 6. Cultural Programs ──
  // manage_cultural_program(action:"list") → sobre {status, programs: [...]}
  const programsQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.PROGRAMS_LIST,
    { action: 'list' },
    { staleTime: CULTURAL_FRESHNESS_TIERS.ENTITIES },
  );

  // ── 7. Art Exhibitions ──
  // manage_art_exhibitions(action:"list") → sobre {status, exhibitions: [...]}
  const exhibitionsQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.EXHIBITIONS_LIST,
    { action: 'list' },
    { staleTime: CULTURAL_FRESHNESS_TIERS.ENTITIES },
  );

  // ── 8. Member Cultural History ──
  const memberHistoryQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.MEMBER_HISTORY,
    { club_id: clubId, member_id: memberId ?? '' },
    {
      staleTime: CULTURAL_FRESHNESS_TIERS.MEMBER,
      enabled: !!memberId,
    },
  );

  // ── 9. Member Cultural Preferences ──
  const memberPreferencesQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.MEMBER_PREFERENCES,
    { club_id: clubId, member_id: memberId ?? '' },
    {
      staleTime: CULTURAL_FRESHNESS_TIERS.MEMBER,
      enabled: !!memberId,
    },
  );

  // ── 10. Cultural Proposals (AI-generated) ──
  const proposalsQuery = useMCPQuery<CulturalWire>(
    CULTURAL_MCP_SERVER,
    CULTURAL_MCP_TOOLS.GENERATE_PROPOSALS,
    { club_id: clubId },
    { staleTime: CULTURAL_FRESHNESS_TIERS.PROPOSALS },
  );

  // ── Aggregate loading + error state ──
  const baseQueries = [
    summaryQuery,
    analyticsQuery,
    calendarQuery,
    eventsQuery,
    entertainmentQuery,
    programsQuery,
    exhibitionsQuery,
    proposalsQuery,
  ];

  const memberQueries = memberId
    ? [memberHistoryQuery, memberPreferencesQuery]
    : [];

  const allQueries = [...baseQueries, ...memberQueries];

  const isLoading = allQueries.some((q) => q.isLoading);
  const isReady = !isLoading && summaryQuery.data !== undefined;
  // G60·P2b — solo las queries BASE son críticas: las de socio son
  // opcionales (la página nació sin memberId). Una tool de socio sin
  // mock/backend ya no tumba la página entera — resonancia y mutas
  // muestran su estado vacío, el resto sigue vivo.
  const error = baseQueries.find((q) => q.error)?.error ?? null;

  // ── Refetch actions ──
  const refetchAll = useMemo(
    () => () => {
      allQueries.forEach((q) => q.refetch());
    },
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [clubId, memberId],
  );

  const refetchSummary = useMemo(
    () => () => {
      summaryQuery.refetch();
      analyticsQuery.refetch();
    },
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [summaryQuery, analyticsQuery],
  );

  const refetchAnalytics = useMemo(
    () => () => {
      analyticsQuery.refetch();
    },
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [analyticsQuery],
  );

  const refetchCalendar = useMemo(
    () => () => {
      calendarQuery.refetch();
    },
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [calendarQuery],
  );

  const refetchEntities = useMemo(
    () => () => {
      eventsQuery.refetch();
      entertainmentQuery.refetch();
      programsQuery.refetch();
      exhibitionsQuery.refetch();
    },
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [eventsQuery, entertainmentQuery, programsQuery, exhibitionsQuery],
  );

  /* ── Wire unwrap (G55 · fix 7) ──
     Contrato REAL de cada tool (cultural_social_agent.py):
       summary/analytics  → objeto Pydantic plano (lleva status dentro)
       calendar           → sobre {status, calendar: [...], total_items}
       events/acts/…      → manage_* (action:list) → sobre con su clave
       proposals          → sobre {status, proposals: [...]}
     Los tools member_* NO existen en el backend — el query da 404 y
     React Query lo deja en error; el hook ya devuelve undefined. */
  // G57·fix11b: probes de contrato — si el wire (backend o mock) no
  // trae las claves que el advisor consume, undefined, jamás crash.
  const summary = unwrapPydantic<CulturalSummary>(summaryQuery.data, 'upcoming_events_30d');
  const analytics = unwrapPydantic<CulturalAnalytics>(analyticsQuery.data, 'category_performance');
  const calendar = useMemo(
    () => unwrapEnvelope<CalendarItem>(calendarQuery.data, 'calendar'),
    [calendarQuery.data],
  );
  const events = useMemo(
    () => unwrapEnvelope<CulturalEvent>(eventsQuery.data, 'events'),
    [eventsQuery.data],
  );
  const entertainmentActs = useMemo(
    () => unwrapEnvelope<EntertainmentAct>(entertainmentQuery.data, 'acts'),
    [entertainmentQuery.data],
  );
  const programs = useMemo(
    () => unwrapEnvelope<CulturalProgram>(programsQuery.data, 'programs'),
    [programsQuery.data],
  );
  const exhibitions = useMemo(
    () => unwrapEnvelope<ArtExhibition>(exhibitionsQuery.data, 'exhibitions'),
    [exhibitionsQuery.data],
  );
  const memberHistory = useMemo(
    () => unwrapEnvelope<MemberAttendanceRecord>(memberHistoryQuery.data, 'history'),
    [memberHistoryQuery.data],
  );
  const memberPreferences = useMemo(
    () => unwrapObject<MemberCulturalPreferences>(memberPreferencesQuery.data, 'preferences'),
    [memberPreferencesQuery.data],
  );
  const proposals = useMemo(
    () => unwrapEnvelope<CulturalProposal>(proposalsQuery.data, 'proposals'),
    [proposalsQuery.data],
  );

  return {
    summary,
    analytics,
    calendar,
    events,
    entertainmentActs,
    programs,
    exhibitions,
    memberHistory,
    memberPreferences,
    proposals,

    isLoading,
    isReady,
    error,

    refetchAll,
    refetchSummary,
    refetchAnalytics,
    refetchCalendar,
    refetchEntities,
  };
}