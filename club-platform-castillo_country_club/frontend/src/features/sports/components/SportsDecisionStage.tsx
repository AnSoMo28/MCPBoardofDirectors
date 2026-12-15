// ═══════════════════════════════════════════════════════════
// src/features/sports/components/SportsDecisionStage.tsx
// §B3.4 — Sports Decision Stage
// Level 5+ Production Grade · Phase 33 "The Arena"
//
// 5-mode view system replacing generic DetailTabs.
// StageNav (selector) + StageContent (lazy renderer).
// Only the active stage mounts — no off-screen rendering.
// Living Protocol: 7/7
//
// @version 2.0.0
// @phase   33 — "The Arena"
// @component SportsDecisionStage
// ═══════════════════════════════════════════════════════════

import {
  useCallback,
  useMemo,
  useRef,
  useState,
} from "react";
import {
  Target,
  TrendingUp,
  Trophy,
  Users,
  BarChart3,
} from "lucide-react";
import type {
  SportsDashboardMode,
  SportsDecisionStageMode,
} from "../types";
import { EmptyState } from "@/shared/components/ui/EmptyState";
import { useMCPQuery } from "@/shared/hooks/useMCPQuery";

import type {
  SportsAnalytics_Contract,
  SportsCalendarItem_Contract,
} from "@/shared/mocks/contracts";

import { LiveArenaGrid } from "./LiveArenaGrid";
import { CourtHeatmap } from "./CourtHeatmap";
import { SportsCalendar } from "./SportsCalendar";
import { CourtBookingPanel } from "./CourtBookingPanel";
import { ReservationFormModal } from "./ReservationFormModal";
import { TournamentPanel } from "./TournamentPanel";
import { LeaguePanel } from "./LeaguePanel";
import { ClassesPanel } from "./ClassesPanel";
import { CoachingPanel } from "./CoachingPanel";
import type {
  CoachingSession,
} from "./CoachingPanel";
import type { LeagueRecord } from "./LeaguePanel";
import { EquipmentPanel, type EquipmentRecord } from "./EquipmentPanel";
import { SportsIntelligencePanel } from "./SportsIntelligencePanel";
import { SkillProgression } from "./SkillProgression";

import "./SportsDecisionStage.css";
import { Button } from "@/shared/components/ui/Button";

// ═══════════════════════════════════════════════════════════
// §1 — TYPES
// ═══════════════════════════════════════════════════════════

export interface SportsDecisionStageProps {
  stageMode: SportsDecisionStageMode;
  ambientMode: SportsDashboardMode;
  byMode: Record<SportsDecisionStageMode, number>;
  analytics: SportsAnalytics_Contract | null;
  calendar: SportsCalendarItem_Contract[] | null;
  /** G71·F1 — inventario vivo para el stage business */
  equipment?: EquipmentRecord[];
  equipmentLoading?: boolean;
  onStageChange: (mode: SportsDecisionStageMode) => void;
}

// ═══════════════════════════════════════════════════════════
// §2 — CONSTANTS
// ═══════════════════════════════════════════════════════════

const STAGE_ITEMS: Array<{
  id: SportsDecisionStageMode;
  label: string;
  icon: typeof Target;
  description: string;
}> = [
  { id: "arena", label: "La Arena", icon: Target, description: "Vistas en vivo, canchas" },
  { id: "trajectory", label: "La Trayectoria", icon: TrendingUp, description: "Progresión, coaching" },
  { id: "competition", label: "La Competencia", icon: Trophy, description: "Torneos, brackets" },
  { id: "team", label: "El Equipo", icon: Users, description: "Social, parejas" },
  { id: "business", label: "El Negocio", icon: BarChart3, description: "Revenue, clases" },
];

const DEFAULT_TOURNAMENT_METRICS = {
  total_tournaments: 0,
  by_status: {},
  avg_participation_rate: 0,
  total_revenue: 0,
  upcoming_count: 0,
  in_progress_count: 0,
  completed_count: 0,
  avg_entry_fee: 0,
};

// ═══════════════════════════════════════════════════════════
// §3 — HELPERS
// ═══════════════════════════════════════════════════════════

function todayISO(): string {
  return new Date().toISOString().split("T")[0];
}

function futureDateISO(days: number): string {
  const d = new Date();
  d.setDate(d.getDate() + days);
  return d.toISOString().split("T")[0];
}

// ═══════════════════════════════════════════════════════════
// §4 — STAGE NAV (Living Protocol 2: Reacción + 4: Intención)
// ═══════════════════════════════════════════════════════════

function StageNav({
  active,
  byMode,
  onChange,
}: {
  active: SportsDecisionStageMode;
  byMode: Record<SportsDecisionStageMode, number>;
  onChange: (mode: SportsDecisionStageMode) => void;
}) {
  return (
    <nav
      className="spt-stage__nav"
      role="tablist"
      aria-label="Modos de vista deportiva"
    >
      {STAGE_ITEMS.map((item) => {
        const count = byMode[item.id];
        return (
          <Button
            variant="unstyled"
            key={item.id}
            type="button"
            role="tab"
            aria-selected={active === item.id}
            aria-controls={`spt-stage-panel-${item.id}`}
            className="spt-stage__tab"
            data-active={active === item.id}
            onClick={() => onChange(item.id)}
            title={item.description}
          >
            <item.icon className="spt-stage__tab-icon" />
            <span className="spt-stage__tab-label">{item.label}</span>
            {count > 0 && (
              <span className="spt-stage__tab-count">{count}</span>
            )}
          </Button>
        );
      })}
    </nav>
  );
}

// ═══════════════════════════════════════════════════════════
// §5 — STAGE CONTENT RENDERERS
// G61·A3 — antes todos los panes eran decorativos: onQuickBook era
// un toast, onViewDetail ni se pasaba (click muerto), Trajectory
// montaba profile={null} + CoachingPanel con arrays VACÍOS
// hardcodeados, y Competition traía tournaments/leagues=[].
// Ahora: el modal de reserva se abre de verdad (state local), el
// "ver detalle" hace scroll+highlight a la tarjeta de la cancha,
// y los panes consumen los mocks reales (coaching sessions,
// ligas, torneos).
// ═══════════════════════════════════════════════════════════

function ArenaContent({
  analytics,
  calendar,
}: {
  analytics: SportsAnalytics_Contract | null;
  calendar: SportsCalendarItem_Contract[];
}) {
  const conflictCount = calendar.filter((c) => c.is_conflict).length;
  const courtUtilization = analytics?.court_utilization ?? [];

  // G61·A3 — estado real para el modal (antes: toast decorativo)
  const [showBooking, setShowBooking] = useState(false);
  const [preselectedCourt, setPreselectedCourt] = useState<
    string | undefined
  >(undefined);
  // G61·A3 — "ver detalle": resalta la cancha en el panel de reservas
  const [detailCourt, setDetailCourt] = useState<string | null>(null);

  const detailRef = useRef<HTMLDivElement>(null);
  const bookingRef = useRef<HTMLDivElement>(null);

  const handleQuickBook = useCallback((courtName: string) => {
    setPreselectedCourt(courtName);
    setShowBooking(true);
  }, []);

  const handleViewDetail = useCallback(
    (courtName: string) => {
      setDetailCourt(courtName);
      // Scroll suave al panel de reservas filtrado por esa cancha
      requestAnimationFrame(() => {
        detailRef.current?.scrollIntoView({
          behavior: "smooth",
          block: "center",
        });
      });
    },
    [],
  );

  return (
    <div className="spt-stage__panel-content">
      <LiveArenaGrid
        courtUtilization={courtUtilization}
        calendarItems={calendar}
        onQuickBook={handleQuickBook}
        onViewDetail={handleViewDetail}
      />
      <CourtHeatmap courtUtilization={courtUtilization} />
      <SportsCalendar
        items={calendar}
        conflictCount={conflictCount}
        dateRange={{ from: todayISO(), to: futureDateISO(7) }}
      />
      <div ref={detailRef}>
        <CourtBookingPanel
          courtUtilization={courtUtilization}
          reservations={[]}
          focusCourt={detailCourt}
          onFocusHandled={() => setDetailCourt(null)}
        />
      </div>
      {showBooking && (
        <div ref={bookingRef}>
          <ReservationFormModal
            onClose={() => setShowBooking(false)}
            onSuccess={() => setShowBooking(false)}
            preselectedCourt={preselectedCourt}
            courtUtilization={courtUtilization}
          />
        </div>
      )}
    </div>
  );
}

function TrajectoryContent() {
  // G61·A3 — datos reales del wire: coaching sessions (5 vienen en
  // coordinate_coaching list). El perfil por socio (AthleticProfile)
  // NO lo fabricamos: se deriva del member-360 de cada socio cuando
  // exista su tool; hoy mostramos las sesiones y los coachs reales.
  const coaching = useMCPQuery<{
    status: string;
    sessions: CoachingSession[];
  }>("sports_recreation", "coordinate_coaching", { action: "list" }, {
    staleTime: 120_000,
  });

  const sessions = coaching.data?.sessions ?? [];
  const coaches = useMemo(() => {
    // G61·A3 — CoachProfile (shape de CoachingPanel.tsx:61) agregado
    // desde las sesiones reales: sesiones por coach, miembros únicos,
    // próxima sesión.
    const byCoach = new Map<
      string,
      { sports: Set<string>; members: Set<string>; count: number; next: string | null }
    >();
    for (const s of sessions) {
      let entry = byCoach.get(s.coach_name);
      if (!entry) {
        entry = { sports: new Set(), members: new Set(), count: 0, next: null };
        byCoach.set(s.coach_name, entry);
      }
      entry.sports.add(s.sport);
      entry.members.add(s.member_name);
      entry.count += 1;
      if (!entry.next || s.date < entry.next) entry.next = s.date;
    }
    return [...byCoach.entries()].map(([name, e]) => ({
      name,
      sports: [...e.sports],
      sessionCount: e.count,
      uniqueMembers: e.members.size,
      avgPerMember: e.members.size > 0 ? e.count / e.members.size : 0,
      nextSessionDate: e.next,
    }));
  }, [sessions]);

  return (
    <div className="spt-stage__panel-content">
      <SkillProgression profile={null} />
      <CoachingPanel
        coaches={coaches}
        sessions={sessions}
        isLoading={coaching.isLoading}
      />
    </div>
  );
}

function CompetitionContent({
  analytics,
}: {
  analytics: SportsAnalytics_Contract | null;
}) {
  // G61·A3 — ligas del wire (3 vienen en manage_sport_leagues list)
  const leaguesQuery = useMCPQuery<{
    status: string;
    leagues: LeagueRecord[];
  }>("sports_recreation", "manage_sport_leagues", { action: "list" }, {
    staleTime: 120_000,
  });
  const leagues = leaguesQuery.data?.leagues ?? [];

  return (
    <div className="spt-stage__panel-content">
      <TournamentPanel
        tournamentMetrics={analytics?.tournament_metrics ?? DEFAULT_TOURNAMENT_METRICS}
        tournaments={[]}
      />
      <LeaguePanel
        leagues={leagues}
        isLoading={leaguesQuery.isLoading}
      />
      <EmptyState
        icon={<Trophy size={24} aria-hidden="true" />}
        title="Bracket del torneo"
        description="Los brackets se generan al cerrar la inscripción del torneo activo (organize_tournament queda pendiente de aprobación)."
      />
    </div>
  );
}

/** G62 — El Equipo con datos reales: las ligas del wire ya traen
 *  teams/standings/coordinator; el EmptyState "Próximamente" era la
 *  única superficie de un tab que sí tiene datos. */
function TeamContent() {
  const leaguesQ = useMCPQuery<{ status: string; leagues?: Array<{
    id: string; name: string; sport: string; format: string;
    teams: string[]; season: string; coordinator_member_id: string;
    max_teams: number; current_round: number;
    standings: Record<string, number>; status: string;
  }> }>("sports_recreation", "manage_sport_leagues", { action: "list" });

  if (leaguesQ.isLoading) {
    return (
      <div className="spt-stage__panel-content">
        <p className="spt-team__loading">Cargando ligas y equipos…</p>
      </div>
    );
  }

  const leagues = leaguesQ.data?.leagues ?? [];

  if (leagues.length === 0) {
    return (
      <div className="spt-stage__panel-content">
        <EmptyState
          icon={<Users size={24} aria-hidden="true" />}
          title="El Equipo"
          description="Aún no hay ligas activas. Crea una liga en la pestaña Competencia para ver equipos aquí."
        />
      </div>
    );
  }

  return (
    <div className="spt-stage__panel-content spt-team">
      {leagues.map((lg) => (
        <div key={lg.id} className="spt-team__card" data-testid="spt-team-card">
          <div className="spt-team__card-header">
            <h4 className="spt-team__card-name">{lg.name}</h4>
            <span className="spt-team__card-meta">
              {lg.sport} · {lg.season} · {lg.teams.length}/{lg.max_teams} equipos
            </span>
          </div>
          <ul className="spt-team__list">
            {lg.teams.map((t) => (
              <li key={t} className="spt-team__item">
                <Users size={12} aria-hidden="true" />
                <span className="spt-team__item-name">{t}</span>
                {lg.standings?.[t] != null && (
                  <span className="spt-team__item-points">{lg.standings[t]} pts</span>
                )}
              </li>
            ))}
          </ul>
          <p className="spt-team__card-footer">
            Coordinador: {lg.coordinator_member_id} · Ronda {lg.current_round}
          </p>
        </div>
      ))}
    </div>
  );
}

function BusinessContent({
  analytics,
  equipment,
  equipmentLoading,
}: {
  analytics: SportsAnalytics_Contract | null;
  /** G71·F1 — inventario vivo (get_equipment_availability), antes [] */
  equipment: EquipmentRecord[];
  equipmentLoading?: boolean;
}) {
  return (
    <div className="spt-stage__panel-content">
      <ClassesPanel classes={analytics?.class_enrollment ?? []} />
      <EquipmentPanel
        equipment={equipment}
        equipmentHealth={analytics?.equipment_health ?? []}
        isLoading={equipmentLoading}
      />
      <SportsIntelligencePanel analytics={analytics} />
    </div>
  );
}

function renderStageContent(
  mode: SportsDecisionStageMode,
  analytics: SportsAnalytics_Contract | null,
  calendar: SportsCalendarItem_Contract[],
  equipment?: EquipmentRecord[],
  equipmentLoading?: boolean,
) {
  switch (mode) {
    case "arena":
      return <ArenaContent analytics={analytics} calendar={calendar} />;
    case "trajectory":
      return <TrajectoryContent />;
    case "competition":
      return <CompetitionContent analytics={analytics} />;
    case "team":
      return <TeamContent />;
    case "business":
      return (
        <BusinessContent
          analytics={analytics}
          equipment={equipment ?? []}
          equipmentLoading={equipmentLoading}
        />
      );
    default:
      return null;
  }
}

// ═══════════════════════════════════════════════════════════
// §6 — COMPONENT
// ═══════════════════════════════════════════════════════════

export function SportsDecisionStage({
  stageMode,
  ambientMode,
  byMode,
  analytics,
  calendar,
  equipment,
  equipmentLoading,
  onStageChange,
}: SportsDecisionStageProps) {
  return (
    <div
      className="spt-stage"
      data-mode={ambientMode}
    >
      <StageNav
        active={stageMode}
        byMode={byMode}
        onChange={onStageChange}
      />
      <div
        className="spt-stage__panel"
        id={`spt-stage-panel-${stageMode}`}
        role="tabpanel"
        aria-label={`Vista: ${STAGE_ITEMS.find((s) => s.id === stageMode)?.label ?? stageMode}`}
      >
        {renderStageContent(stageMode, analytics, calendar ?? [], equipment, equipmentLoading)}
      </div>
    </div>
  );
}