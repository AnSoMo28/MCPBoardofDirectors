// src/features/facilities/ReservationCalendar.tsx
// ═══════════════════════════════════════════════════════════
// RESERVATION CALENDAR — "El Compás"
//
// Week/Day calendar view for facility reservations.
// Consumes reservation data via useMCPQuery.
//
// Living Component Protocol (7/7):
//   ✅ SENSE 1: RESPIRACIÓN — block stagger, current hour line
//   ✅ SENSE 2: REACCIÓN — block hover translateY(-1px)
//   ✅ SENSE 3: MEMORIA — reservation count, status legend
//   ✅ SENSE 4: INTENCIÓN — Nueva reserva CTA, slot click
//   ✅ SENSE 5: SINIESTRÍA — today column accent, current hour
//   ✅ SENSE 6: EMPATÍA — data-mode responsive
//   ✅ SENSE 7: NARRATIVA — calendar summary sentence
// ═══════════════════════════════════════════════════════════

import { useState, useMemo, useCallback } from "react";
import { useParams, useNavigate } from "react-router";

import {
  ChevronLeft,
  ChevronRight,
  Plus,
  AlertTriangle,
} from "lucide-react";

import { useMCPQuery, useMCPMutation } from "@/shared/hooks/useMCPQuery";
import { useQueryClient } from "@tanstack/react-query";
import { useReducedMotion } from "@/shared/hooks/useReducedMotion";
import { showToast } from "@/shared/components/ui/Toast";
import { PageContainer } from "@/shared/components/layout/PageContainer";
import { PermissionGate } from "@/shared/components/auth/PermissionGate";

import { RESERVATION_STATUS_DISPLAY } from "../types";

import type {
  FacilityReservation,
  Facility,
  ReservationStatus,
  FacilitiesDashboardMode,
} from "../types";

import { ReservationForm } from "./ReservationForm";
import type { ReservationFormData } from "./ReservationForm";

import "./ReservationCalendar.css";
import { Button } from "@/shared/components/ui/Button";

// ═══════════════════════════════════════════════════════════
// TYPES
// ═══════════════════════════════════════════════════════════

type ViewMode = "week" | "day";

interface CalendarQueryResponse {
  reservations: FacilityReservation[];
}

// ═══════════════════════════════════════════════════════════
// CONSTANTS
// ═══════════════════════════════════════════════════════════

const OPEN_HOUR = 6;
const CLOSE_HOUR = 22;
const WEEK_DAYS = 7;
const SKELETON_ROWS = CLOSE_HOUR - OPEN_HOUR;

const HOUR_SLOTS: ReadonlyArray<number> = (() => {
  const slots: number[] = [];
  for (let h = OPEN_HOUR; h < CLOSE_HOUR; h++) slots.push(h);
  return slots;
})();

const STATUS_ORDER: ReadonlyArray<ReservationStatus> = [
  "confirmed",
  "pending",
  "completed",
  "no_show",
  "cancelled",
];

// ═══════════════════════════════════════════════════════════
// HELPERS
// ═══════════════════════════════════════════════════════════

function todayISO(): string {
  return new Date().toISOString().split("T")[0];
}

function currentHour(): number {
  return new Date().getHours();
}

function formatHour(hour: number): string {
  return `${String(hour).padStart(2, "0")}:00`;
}

function parseHour(timeStr: string): number {
  return parseInt(timeStr.split(":")[0], 10);
}

function getDayName(dateStr: string): string {
  return new Date(dateStr + "T12:00:00").toLocaleDateString("es-CR", { weekday: "short" });
}

function getDayLabel(dateStr: string): string {
  return new Date(dateStr + "T12:00:00").toLocaleDateString("es-CR", { day: "numeric", month: "short" });
}

function getFullDateLabel(dateStr: string): string {
  return new Date(dateStr + "T12:00:00").toLocaleDateString("es-CR", {
    weekday: "long",
    day: "numeric",
    month: "long",
  });
}

function getDayNum(dateStr: string): number {
  return new Date(dateStr + "T12:00:00").getDate();
}

function addDays(dateStr: string, days: number): string {
  const d = new Date(dateStr + "T12:00:00");
  d.setDate(d.getDate() + days);
  return d.toISOString().split("T")[0];
}

function getWeekDates(anchor: string): string[] {
  const d = new Date(anchor + "T12:00:00");
  const dow = d.getDay();
  const monday = new Date(d);
  monday.setDate(d.getDate() - ((dow + 6) % 7));
  const dates: string[] = [];
  for (let i = 0; i < WEEK_DAYS; i++) {
    const dd = new Date(monday);
    dd.setDate(monday.getDate() + i);
    dates.push(dd.toISOString().split("T")[0]);
  }
  return dates;
}

function groupByDate(reservations: FacilityReservation[]): Map<string, FacilityReservation[]> {
  const map = new Map<string, FacilityReservation[]>();
  for (const r of reservations) {
    if (!map.has(r.date)) map.set(r.date, []);
    map.get(r.date)!.push(r);
  }
  return map;
}

function buildHourMap(dayRes: FacilityReservation[]): Map<number, FacilityReservation> {
  const map = new Map<number, FacilityReservation>();
  for (const res of dayRes) {
    const startH = parseHour(res.start_time);
    const endH = parseHour(res.end_time);
    for (let h = startH; h < endH; h++) {
      map.set(h, res);
    }
  }
  return map;
}

// ═══════════════════════════════════════════════════════════
// NARRATIVE — Sense 7
// ═══════════════════════════════════════════════════════════

function buildNarrative(
  reservations: FacilityReservation[],
  _viewMode: ViewMode,
  dateLabel: string,
): string {
  if (reservations.length === 0) {
    return `Sin reservas para ${dateLabel}.`;
  }

  const confirmed = reservations.filter((r) => r.status === "confirmed").length;
  const pending = reservations.filter((r) => r.status === "pending").length;

  const parts: string[] = [];
  parts.push(`${reservations.length} reserva${reservations.length > 1 ? "s" : ""} para ${dateLabel}.`);

  if (confirmed > 0) {
    parts.push(`${confirmed} confirmada${confirmed > 1 ? "s" : ""}.`);
  }
  if (pending > 0) {
    parts.push(`${pending} pendiente${pending > 1 ? "s" : ""}.`);
  }

  return parts.join(" ");
}

// ═══════════════════════════════════════════════════════════
// PROPS
// ═══════════════════════════════════════════════════════════

export interface ReservationCalendarProps {
  ambientMode?: FacilitiesDashboardMode;
}

// ═══════════════════════════════════════════════════════════
// SUB-COMPONENTS
// ═══════════════════════════════════════════════════════════

function CalendarSkeleton() {
  return (
    <div className="fac-cal__skeleton">
      <div className="fac-cal__skeleton-toolbar" />
      <div className="fac-cal__skeleton-grid">
        <div className="fac-cal__skeleton-gutter">
          {Array.from({ length: SKELETON_ROWS }).map((_, i) => (
            <div key={i} className="fac-cal__skeleton-gutter-cell" />
          ))}
        </div>
        {Array.from({ length: WEEK_DAYS }).map((_, col) => (
          <div key={col} className="fac-cal__skeleton-col">
            <div className="fac-cal__skeleton-col-head" />
            {Array.from({ length: SKELETON_ROWS }).map((_, i) => (
              <div key={i} className="fac-cal__skeleton-slot" />
            ))}
          </div>
        ))}
      </div>
    </div>
  );
}

function TimeGutter() {
  return (
    <div className="fac-cal__gutter" aria-hidden="true">
      <div className="fac-cal__gutter-head" />
      {HOUR_SLOTS.map((hour) => (
        <div key={hour} className="fac-cal__gutter-slot">
          <span className="fac-cal__gutter-label">{formatHour(hour)}</span>
        </div>
      ))}
    </div>
  );
}

function DayHeader({ date, isToday }: { date: string; isToday: boolean }) {
  return (
    <div className="fac-cal__day-head" data-today={isToday}>
      <span className="fac-cal__day-name">{getDayName(date)}</span>
      <span className="fac-cal__day-num">{getDayNum(date)}</span>
    </div>
  );
}

function WeekBlock({
  reservation,
  blockIndex,
  prefersReduced,
  onClick,
}: {
  reservation: FacilityReservation;
  blockIndex: number;
  prefersReduced: boolean;
  onClick: () => void;
}) {
  return (
    <div
      className="fac-cal__block"
      data-status={reservation.status}
      style={
        prefersReduced
          ? undefined
          : ({ "--stagger-i": blockIndex } as React.CSSProperties)
      }
      onClick={(e) => {
        e.stopPropagation();
        onClick();
      }}
      onKeyDown={(e) => {
        if (e.key === "Enter") {
          e.stopPropagation();
          onClick();
        }
      }}
      role="button"
      tabIndex={0}
      aria-label={`${reservation.family_name} — ${reservation.start_time} a ${reservation.end_time}`}
    >
      <span className="fac-cal__block-name">{reservation.family_name}</span>
      <span className="fac-cal__block-time">
        {reservation.start_time}–{reservation.end_time}
      </span>
    </div>
  );
}

function DayColumn({
  date,
  reservations,
  isToday,
  nowHour,
  prefersReduced,
  onSlotClick,
  onOccupiedSlotClick,
  onReservationClick,
}: {
  date: string;
  reservations: FacilityReservation[];
  isToday: boolean;
  nowHour: number;
  prefersReduced: boolean;
  onSlotClick: (date: string, hour: number) => void;
  onOccupiedSlotClick: (date: string) => void;
  onReservationClick: (id: string) => void;
}) {
  const hourMap = useMemo(() => buildHourMap(reservations), [reservations]);
  let blockIdx = 0;

  return (
    <div className="fac-cal__day-col" data-today={isToday}>
      <DayHeader date={date} isToday={isToday} />

      {HOUR_SLOTS.map((hour) => {
        const reservation = hourMap.get(hour);
        const isStart = reservation && parseHour(reservation.start_time) === hour;
        const isCurrentHour = isToday && hour === nowHour;

        return (
          <div
            key={hour}
            className="fac-cal__slot"
            data-occupied={!!reservation}
            data-current={isCurrentHour ? "true" : undefined}
            onClick={() => {
              // G72·F1 — la celda de doble acción (retro 17):
              // vacía → formulario de nueva reserva con la casilla
              // preseleccionada; ocupada → agenda del día completa
              // (el chip de la reserva sigue abriendo su detalle).
              if (!reservation) onSlotClick(date, hour);
              else onOccupiedSlotClick(date);
            }}
            role="button"
            tabIndex={0}
            aria-label={
              !reservation
                ? `Crear reserva ${date} ${formatHour(hour)}`
                : `Ver agenda del día ${date} — reservas de ${formatHour(hour)}`
            }
          >
            {isCurrentHour && <span className="fac-cal__slot-now-line" />}
            {isStart && reservation && (
              <WeekBlock
                reservation={reservation}
                blockIndex={blockIdx++}
                prefersReduced={prefersReduced}
                onClick={() => onReservationClick(reservation.id)}
              />
            )}
          </div>
        );
      })}
    </div>
  );
}

function WeekView({
  weekDates,
  today,
  nowHour,
  prefersReduced,
  reservationsByDate,
  onSlotClick,
  onOccupiedSlotClick,
  onReservationClick,
}: {
  weekDates: string[];
  today: string;
  nowHour: number;
  prefersReduced: boolean;
  reservationsByDate: Map<string, FacilityReservation[]>;
  onSlotClick: (date: string, hour: number) => void;
  onOccupiedSlotClick: (date: string) => void;
  onReservationClick: (id: string) => void;
}) {
  return (
    <div className="fac-cal__week" role="grid">
      <TimeGutter />
      {weekDates.map((date) => (
        <DayColumn
          key={date}
          date={date}
          reservations={reservationsByDate.get(date) ?? []}
          isToday={date === today}
          nowHour={nowHour}
          prefersReduced={prefersReduced}
          onSlotClick={onSlotClick}
          onOccupiedSlotClick={onOccupiedSlotClick}
          onReservationClick={onReservationClick}
        />
      ))}
    </div>
  );
}

function DayBlock({
  reservation,
  onClick,
}: {
  reservation: FacilityReservation;
  onClick: () => void;
}) {
  return (
    <div
      className="fac-cal__day-block"
      data-status={reservation.status}
      onClick={(e) => {
        e.stopPropagation();
        onClick();
      }}
      onKeyDown={(e) => {
        if (e.key === "Enter") {
          e.stopPropagation();
          onClick();
        }
      }}
      role="button"
      tabIndex={0}
      aria-label={`${reservation.family_name} — ${reservation.start_time} a ${reservation.end_time}`}
    >
      <div className="fac-cal__day-block-head">
        <span className="fac-cal__day-block-name">{reservation.family_name}</span>
        <span className="fac-cal__day-block-time">
          {reservation.start_time} — {reservation.end_time}
        </span>
      </div>
      {reservation.notes && (
        <p className="fac-cal__day-block-notes">{reservation.notes}</p>
      )}
      {reservation.guest_count > 0 && (
        <span className="fac-cal__day-block-guests">
          {reservation.guest_count} invitado{reservation.guest_count !== 1 ? "s" : ""}
        </span>
      )}
    </div>
  );
}

function DayView({
  anchorDate,
  reservations,
  nowHour,
  onSlotClick,
  onOccupiedSlotClick,
  onReservationClick,
}: {
  anchorDate: string;
  reservations: FacilityReservation[];
  nowHour: number;
  onSlotClick: (date: string, hour: number) => void;
  onOccupiedSlotClick: (date: string) => void;
  onReservationClick: (id: string) => void;
}) {
  const hourMap = useMemo(() => buildHourMap(reservations), [reservations]);
  const isToday = anchorDate === todayISO();

  return (
    <div className="fac-cal__day" role="grid">
      {/* Legend */}
      <div className="fac-cal__legend" aria-label="Leyenda de estados">
        {STATUS_ORDER.map((status) => {
          const cfg = RESERVATION_STATUS_DISPLAY[status];
          if (!cfg) return null;
          return (
            <div key={status} className="fac-cal__legend-item">
              <span className="fac-cal__legend-swatch" data-status={status} />
              <span className="fac-cal__legend-label">{cfg.label}</span>
            </div>
          );
        })}
      </div>

      {/* Hour rows */}
      {HOUR_SLOTS.map((hour) => {
        const reservation = hourMap.get(hour);
        const isStart = reservation && parseHour(reservation.start_time) === hour;
        const isCurrentHour = isToday && hour === nowHour;

        return (
          <div
            key={hour}
            className="fac-cal__day-row"
            data-occupied={!!reservation}
            data-current={isCurrentHour ? "true" : undefined}
            onClick={() => {
              // G72·F1 — celda de doble acción también en vista día
              if (!reservation) onSlotClick(anchorDate, hour);
              else onOccupiedSlotClick(anchorDate);
            }}
            role="button"
            tabIndex={0}
          >
            <div className="fac-cal__day-row-gutter">
              <span className="fac-cal__day-row-label">{formatHour(hour)}</span>
            </div>
            <div className="fac-cal__day-row-content">
              {isCurrentHour && <span className="fac-cal__day-now-line" />}
              {isStart && reservation && (
                <DayBlock
                  reservation={reservation}
                  onClick={() => onReservationClick(reservation.id)}
                />
              )}
            </div>
          </div>
        );
      })}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════
// MAIN COMPONENT
// ═══════════════════════════════════════════════════════════

export default function ReservationCalendar({
  ambientMode = "calm",
}: ReservationCalendarProps) {
  // G72·F1 — LA raíz del "no aparece el registro": la ruta es
  // /admin/facilities/:id/reservations pero useParams leía
  // {facilityId} (nombre que NO existe en la ruta) → undefined →
  // la query nacía enabled:false → "Sin reservas" eterno aunque la
  // reserva se hubiera creado con éxito (toast verde incluido).
  const params = useParams<{ id: string }>();
  const routeFacilityId = params.id;

  // G72.1·F3 — el formulario crea reservas en CUALQUIER instalación
  // (lista todas) pero el calendario solo mostraba la de la ruta:
  // crear en Salón El Dorado y mirar el calendario de Piscina =
  // "lo genero y no aparece". Selector honesto: "Todas" (vista
  // global del club, como el backend sin facility_id) o una
  // específica. Default: Todas — se ve TODO lo registrado.
  const [facilityFilter, setFacilityFilter] = useState<string>(
    routeFacilityId ?? "all",
  );
  const facilityId = facilityFilter === "all" ? undefined : facilityFilter;
  const navigate = useNavigate();
  const prefersReduced = useReducedMotion();
  const queryClient = useQueryClient();

  const [anchorDate, setAnchorDate] = useState(todayISO);
  const [viewMode, setViewMode] = useState<ViewMode>("week");

  // G61·A4 — antes: navigate a /reservations/new (ruta INEXISTENTE en
  // el router → 404). Ahora: overlay con el formulario real (la
  // mutation create_facility_reservation vive en SmartBooking.submit).
  const [bookingOpen, setBookingOpen] = useState(false);
  const [preset, setPreset] = useState<{
    date?: string;
    hour?: number;
    facilityId?: string;
  }>({});

  // G72·F1 — agenda del día: al clickar una celda ocupada se abre el
  // cuadro con TODAS las reservas de ese día + "Nueva reserva" arriba
  // a la derecha (la doble acción de la celda que pedía la retro 17:
  // vacía → formulario directo; ocupada → agenda del día).
  const [agendaDate, setAgendaDate] = useState<string | null>(null);

  // Catálogo de instalaciones para el formulario (manage_facilities)
  const facilitiesQuery = useMCPQuery<{
    status: string;
    facilities?: Facility[];
  }>("facility_management", "manage_facilities", { action: "list" }, { staleTime: 300_000 });
  const facilities = facilitiesQuery.data?.facilities ?? [];

  // G61·A4 — mutation real (mock y backend tienen la tool, AUTO)
  const createMut = useMCPMutation<
    { status?: string; message?: string; reservation?: { id?: string } },
    Record<string, unknown>
  >("facility_management", "create_facility_reservation", {
    onSuccess: (resp) => {
      showToast({
        type: "success",
        message: resp?.message ?? "Reserva creada.",
      });
      setBookingOpen(false);
      // G72·F1 — refrescar el calendario: la queryKey REAL de
      // useMCPQuery es [agent, tool, params] (sin prefijo "mcp").
      // Antes se invalidaba una key inexistente → la reserva creada
      // NO aparecía hasta recargar la página.
      void queryClient.invalidateQueries({
        queryKey: ["facility_management", "get_facility_reservations"],
      });
    },
    onError: (err: Error) => {
      showToast({
        type: "error",
        message: err.message || "No se pudo crear la reserva.",
      });
    },
  });

  const today = todayISO();
  const nowHour = currentHour();
  const weekDates = useMemo(() => getWeekDates(anchorDate), [anchorDate]);

  const dateFrom = viewMode === "week" ? weekDates[0] : anchorDate;
  const dateTo = viewMode === "week" ? weekDates[6] : anchorDate;

  const { data, isLoading, isError, error } = useMCPQuery<CalendarQueryResponse>(
    "facility_management",
    "get_facility_reservations",
    { facility_id: facilityId, date_from: dateFrom, date_to: dateTo },
    // G72.1·F3 — sin facility_id lista TODAS (como el backend:
    // list_reservations facility_id or None). La vista por
    // instalación sigue disponible vía el selector.
    { enabled: true },
  );

  const reservations = data?.reservations ?? [];
  const reservationsByDate = useMemo(() => groupByDate(reservations), [reservations]);

  // Narrative (Sense 7)
  const dateLabel = viewMode === "week"
    ? `${getDayLabel(weekDates[0])} — ${getDayLabel(weekDates[6])}`
    : getFullDateLabel(anchorDate);
  const narrative = buildNarrative(reservations, viewMode, dateLabel);

  // Handlers
  const handlePrev = useCallback(() => {
    setAnchorDate((d) => (viewMode === "week" ? addDays(d, -7) : addDays(d, -1)));
  }, [viewMode]);

  const handleNext = useCallback(() => {
    setAnchorDate((d) => (viewMode === "week" ? addDays(d, 7) : addDays(d, 1)));
  }, [viewMode]);

  const handleToday = useCallback(() => {
    setAnchorDate(todayISO());
  }, []);

  const handleSlotClick = useCallback(
    (date: string, hour: number) => {
      // G61·A4 — antes: navigate a ruta inexistente (404). Ahora abre
      // el formulario con la casilla preseleccionada.
      setPreset({ date, hour, facilityId: facilityFilter === "all" ? undefined : facilityFilter });
      setBookingOpen(true);
    },
    [],
  );

  // G72·F1 — la segunda acción de la celda: ocupada → agenda del día
  const handleOccupiedSlotClick = useCallback((date: string) => {
    setAgendaDate(date);
  }, []);

  // G70·D1 — el formulario del spec entrega TODO el paquete: socio
  // (nombre + ID autocompletados), conteo de asistentes/socios/no-
  // socios, miembros agregados por ID y notas. El contrato del
  // backend (create_facility_reservation) recibe family_name +
  // notes: el nombre del socio va en family_name y el detalle de
  // miembros/asistentes en notes (contrato vivo, sin cambios de
  // backend — los IDs viajan en notes para trazabilidad).
  const handleFormSubmit = useCallback(
    (data: ReservationFormData) => {
      const membersDetail = [
        `Socio: ${data.member_name} (${data.member_id})`,
        `Asistentes: ${data.guest_count} · socios: ${data.members_count} · no socios: ${data.non_members_count}`,
        data.member_ids.length > 0
          ? `Miembros: ${data.member_ids.join(", ")}`
          : null,
        data.notes || null,
      ]
        .filter(Boolean)
        .join(" · ");

      createMut.mutate({
        facility_id: data.facility_id,
        family_name: data.member_name,
        date: data.date,
        start_time: data.start_time,
        end_time: data.end_time,
        guest_count: data.guest_count,
        purpose: data.purpose,
        notes: membersDetail,
        member_id: data.member_id,
      });
    },
    [createMut],
  );

  const handleReservationClick = useCallback(
    (reservationId: string) => {
      navigate(`/admin/events/${reservationId}`);
    },
    [navigate],
  );

  return (
    <PageContainer
      title="Reservaciones"
      subtitle={`${reservations.length} reservas en el período`}
      breadcrumbs={[
        { label: "Instalaciones", href: "/admin/facilities" },
        { label: "Reservaciones" },
      ]}
      actions={
        <PermissionGate roles={["ADMIN", "STAFF", "SOCIO"]}>
          <Button
            variant="unstyled"
            type="button"
            className="fac-cal__new-btn"
            onClick={() => {
              setPreset({
                facilityId: facilityFilter === "all" ? undefined : facilityFilter,
              });
              setBookingOpen(true);
            }}
          >
            <Plus className="fac-cal__new-icon" />
            Nueva reserva
          </Button>
        </PermissionGate>
      }
    >
      <div
        className="fac-cal"
        data-mode={ambientMode}
        data-view={viewMode}
        data-prefers-reduced={prefersReduced ? "true" : undefined}
      >
        {/* Toolbar */}
        <nav className="fac-cal__toolbar" aria-label="Navegación del calendario">
          <div className="fac-cal__toolbar-left">
            <Button variant="unstyled" type="button" className="fac-cal__nav-btn" onClick={handlePrev} aria-label={viewMode === "week" ? "Semana anterior" : "Día anterior"}>
              <ChevronLeft className="fac-cal__nav-icon" />
            </Button>
            <Button variant="unstyled" type="button" className="fac-cal__today-btn" onClick={handleToday}>
              Hoy
            </Button>
            <Button variant="unstyled" type="button" className="fac-cal__nav-btn" onClick={handleNext} aria-label={viewMode === "week" ? "Semana siguiente" : "Día siguiente"}>
              <ChevronRight className="fac-cal__nav-icon" />
            </Button>
            <h3 className="fac-cal__toolbar-title">{dateLabel}</h3>
          </div>

          {/* G72.1·F3 — selector de instalación: "Todas" (default,
              vista global del club) o una específica. Antes el
              calendario solo mostraba la instalación de la ruta y
              las reservas creadas para OTRA instalación "no
              aparecían". */}
          <label className="fac-cal__facility-filter">
            <span className="fac-cal__facility-filter-label">Instalación</span>
            <select
              className="fac-cal__facility-select"
              value={facilityFilter}
              onChange={(e) => setFacilityFilter(e.target.value)}
              aria-label="Filtrar por instalación"
            >
              <option value="all">Todas las instalaciones</option>
              {facilities.map((f) => (
                <option key={f.id} value={f.id}>
                  {f.name}
                </option>
              ))}
            </select>
          </label>

          <div className="fac-cal__toggle" role="group" aria-label="Vista">
            {(["week", "day"] as const).map((mode) => (
              <Button
                variant="unstyled"
                key={mode}
                type="button"
                className="fac-cal__toggle-btn"
                data-active={viewMode === mode ? "true" : undefined}
                onClick={() => setViewMode(mode)}
                aria-pressed={viewMode === mode}
              >
                {mode === "week" ? "Semana" : "Día"}
              </Button>
            ))}
          </div>
        </nav>

        {/* Narrative (Sense 7) */}
        <p className="fac-cal__narrative">{narrative}</p>

        {/* Content */}
        {isLoading ? (
          <CalendarSkeleton />
        ) : isError ? (
          <div className="fac-cal__error" role="alert">
            <AlertTriangle className="fac-cal__error-icon" />
            <p className="fac-cal__error-title">Error al cargar reservas</p>
            <p className="fac-cal__error-desc">
              {(error as Error)?.message ?? "Intentá de nuevo más tarde."}
            </p>
          </div>
        ) : viewMode === "week" ? (
          <WeekView
            onOccupiedSlotClick={handleOccupiedSlotClick}
            weekDates={weekDates}
            today={today}
            nowHour={nowHour}
            prefersReduced={prefersReduced}
            reservationsByDate={reservationsByDate}
            onSlotClick={handleSlotClick}
            onReservationClick={handleReservationClick}
          />
        ) : (
          <DayView
            anchorDate={anchorDate}
            reservations={reservationsByDate.get(anchorDate) ?? []}
            nowHour={nowHour}
            onSlotClick={handleSlotClick}
            onOccupiedSlotClick={handleOccupiedSlotClick}
            onReservationClick={handleReservationClick}
          />
        )}
      </div>

      {/* G61·A4 — overlay de nueva reserva (antes: navigate 404) */}
      {bookingOpen && (
        <div
          className="fac-cal__booking-overlay"
          role="dialog"
          aria-modal="true"
          aria-label="Nueva reserva de instalación"
        >
          <div
            className="fac-cal__booking-backdrop glass-modal-overlay"
            onClick={() => setBookingOpen(false)}
            aria-hidden="true"
          />
          <div className="fac-cal__booking-panel">
            <div className="fac-cal__booking-header">
              <h3 className="fac-cal__booking-title">Nueva reserva</h3>
              <Button
                variant="unstyled"
                type="button"
                className="fac-cal__booking-close"
                onClick={() => setBookingOpen(false)}
                aria-label="Cerrar"
              >
                ✕
              </Button>
            </div>
            {/* G70·D1 — formulario según spec: horas en lista,
                socio con autocomplete que llena el ID, conteo de
                asistentes/socios/no-socios, agregar miembro por ID
                de membresía. PARA TODAS las instalaciones. */}
            <ReservationForm
              facilities={facilities}
              preset={preset.date || preset.facilityId ? preset : undefined}
              submitting={createMut.isPending}
              onSubmit={handleFormSubmit}
              onCancel={() => setBookingOpen(false)}
            />
            {preset.date && preset.hour != null && (
              <p className="fac-cal__booking-hint">
                Casilla preseleccionada: {preset.date} — {preset.hour}:00 h
              </p>
            )}
          </div>
        </div>
      )}

      {/* G72·F1 — agenda del día: la segunda acción de la celda
          ocupada. Lista TODAS las reservas del día con estado,
          horario, familia e instalación; "Nueva reserva" vive arriba
          a la derecha (retro 17: "un cuadro con todas las actividades
          registradas y en ese mismo cuadro en la parte superior
          derecha un botón que indique Nueva reserva"). */}
      {agendaDate && (
        <div
          className="fac-cal__booking-overlay"
          role="dialog"
          aria-modal="true"
          aria-label={`Agenda del día ${agendaDate}`}
        >
          <div
            className="fac-cal__booking-backdrop glass-modal-overlay"
            onClick={() => setAgendaDate(null)}
            aria-hidden="true"
          />
          <div className="fac-cal__booking-panel fac-cal__agenda">
            <div className="fac-cal__booking-header">
              <div>
                <h3 className="fac-cal__booking-title">
                  Agenda · {getFullDateLabel(agendaDate)}
                </h3>
                <p className="fac-cal__agenda-count">
                  {(reservationsByDate.get(agendaDate) ?? []).length}{" "}
                  reserva{(reservationsByDate.get(agendaDate) ?? []).length !== 1 ? "s" : ""}{" "}
                  este día
                </p>
              </div>
              <div className="fac-cal__agenda-actions">
                <Button
                  variant="unstyled"
                  type="button"
                  className="fac-cal__agenda-new-btn"
                  onClick={() => {
                    setPreset({
                      date: agendaDate,
                      facilityId:
                        facilityFilter === "all" ? undefined : facilityFilter,
                    });
                    setAgendaDate(null);
                    setBookingOpen(true);
                  }}
                >
                  <Plus className="fac-cal__new-icon" />
                  Nueva reserva
                </Button>
                <Button
                  variant="unstyled"
                  type="button"
                  className="fac-cal__booking-close"
                  onClick={() => setAgendaDate(null)}
                  aria-label="Cerrar"
                >
                  ✕
                </Button>
              </div>
            </div>
            <ul className="fac-cal__agenda-list">
              {(reservationsByDate.get(agendaDate) ?? [])
                .slice()
                .sort((a, b) => a.start_time.localeCompare(b.start_time))
                .map((res) => {
                  const cfg = RESERVATION_STATUS_DISPLAY[res.status];
                  return (
                    <li
                      key={res.id}
                      className="fac-cal__agenda-item"
                      data-status={res.status}
                      role="button"
                      tabIndex={0}
                      onClick={() => {
                        setAgendaDate(null);
                        handleReservationClick(res.id);
                      }}
                      onKeyDown={(e) => {
                        if (e.key === "Enter") {
                          setAgendaDate(null);
                          handleReservationClick(res.id);
                        }
                      }}
                    >
                      <span className="fac-cal__agenda-time">
                        {res.start_time} — {res.end_time}
                      </span>
                      <span className="fac-cal__agenda-body">
                        <span className="fac-cal__agenda-name">
                          {res.family_name}
                        </span>
                        <span className="fac-cal__agenda-meta">
                          {res.facility_name}
                          {res.purpose ? ` · ${res.purpose}` : ""}
                          {res.guest_count > 0
                            ? ` · ${res.guest_count} invitado${res.guest_count !== 1 ? "s" : ""}`
                            : ""}
                        </span>
                      </span>
                      <span className="fac-cal__agenda-status">
                        {cfg?.label ?? res.status}
                      </span>
                    </li>
                  );
                })}
            </ul>
          </div>
        </div>
      )}
    </PageContainer>
  );
}