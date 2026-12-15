// ═══════════════════════════════════════════════════════════
// src/features/facilities/components/ReservationForm.tsx
// G70·D1 — formulario de reservas SEGÚN EL SPEC DEL PROPIETARIO.
//
// "yo deberia ver un boton de lista con las horas a elegir igual
// que en los anteriores cuadros, una lista del nombre del socio
// que llene de manera automatica el del ID del socio, cuantas
// personas van a asistir, cuantas son socios, colocar el numero
// y en un cuadro que se auto complete agregar por ID de membresia
// cuantos son miembros y cuantos no, un boton de agregar miembro
// que se autocomplete… debe ser PARA TODAS LAS INSTALACIONES"
//
// El spec, traducido a controles:
//   · Instalación: select con TODAS las instalaciones (viene por
//     prop del calendario; preseleccionada si se entró por celda).
//   · Horas: SELECT con la lista de horas (06:00…21:00) — igual
//     que los cuadros anteriores que el propietario aprobó; nunca
//     input libre.
//   · Socio: input + datalist (autocomplete por nombre) que llena
//     el ID de membresía automáticamente al coincir (patrón del
//     ReservationFormModal de sports, G61·A3 — el que sí funciona).
//   · Personas: cuántas asisten · cuántas son socios · cuántas no
//     (los no-socios se calculan: total − socios).
//   · Agregar miembro: botón + input de ID de membresía con
//     datalist que resuelve el nombre al tipear el ID; cada socio
//     agregado queda en una lista de chips con quitar.
//   · Propósito + notas.
//
// Wire: onSubmit entrega TODO el paquete al mutation del calendario
// (create_facility_reservation: member_id + members incluidos en
// purpose/notes mientras el contrato no tenga campo — el backend ya
// acepta notes libre).
// ═══════════════════════════════════════════════════════════

import { useState, useMemo, useEffect, useCallback } from "react";
import { Calendar, Clock, Users, X, Plus, UserCheck, FileText } from "lucide-react";

import { useMCPQuery } from "@/shared/hooks/useMCPQuery";
import { useAuthStore } from "@/stores/auth.store";
import { useReducedMotion } from "@/shared/hooks/useReducedMotion";
import { Button } from "@/shared/components/ui/Button";
import type { Facility } from "../types";

import "./ReservationForm.css";

/* ── §0 Tipos ─────────────────────────────────────────────── */

export interface ReservationFormData {
  facility_id: string;
  date: string;
  start_time: string;
  end_time: string;
  member_id: string;
  member_name: string;
  guest_count: number;
  members_count: number;
  non_members_count: number;
  purpose: string;
  notes: string;
  /** IDs de membresía agregados con el botón "Agregar miembro". */
  member_ids: string[];
}

interface ReservationFormProps {
  readonly facilities: readonly Facility[];
  /** G72.1·F3 — facility_id opcional: preselecciona la instalación
   * (desde el selector del calendario o la agenda del día). */
  readonly preset?: {
    readonly date?: string;
    readonly hour?: number;
    readonly facilityId?: string;
  };
  readonly submitting?: boolean;
  readonly onSubmit: (data: ReservationFormData) => void;
  readonly onCancel: () => void;
}

/* ── §1 Constantes — 0 magic numbers ──────────────────────── */

/** Horas del club (la parrilla del calendario: 06:00–21:00). */
const HOURS = Array.from({ length: 16 }, (_, i) => 6 + i).map(
  (h) => `${String(h).padStart(2, "0")}:00`,
);

const SOCIO_ROLES = ["ADMIN", "JUNTA", "STAFF"] as const;

/* ── §2 Componente ────────────────────────────────────────── */

export function ReservationForm({
  facilities,
  preset,
  submitting = false,
  onSubmit,
  onCancel,
}: ReservationFormProps) {
  const prefersReduced = useReducedMotion();
  const authUser = useAuthStore((s) => s.user);
  const isSecretary = SOCIO_ROLES.includes(
    (authUser?.role ?? "") as (typeof SOCIO_ROLES)[number],
  );

  /* ── Estado del formulario ── */
  const [facilityId, setFacilityId] = useState(
    preset?.facilityId ?? facilities[0]?.id ?? "",
  );
  const [date, setDate] = useState(preset?.date ?? todayISO());
  const [startTime, setStartTime] = useState(
    preset?.hour != null ? hourLabel(preset.hour) : "",
  );
  const [endTime, setEndTime] = useState("");
  const [memberName, setMemberName] = useState(
    !isSecretary && authUser?.name ? authUser.name : "",
  );
  const [memberId, setMemberId] = useState("");
  const [guestCount, setGuestCount] = useState(2);
  const [membersCount, setMembersCount] = useState(2);
  const [purpose, setPurpose] = useState("");
  const [notes, setNotes] = useState("");
  const [memberIds, setMemberIds] = useState<string[]>([]);

  /* ── Input de "agregar miembro" (por ID de membresía) ── */
  const [addMemberQuery, setAddMemberQuery] = useState("");

  const [errors, setErrors] = useState<Record<string, string>>({});

  /* ── Catálogo de socios (G70: tool REAL en backend + mock) ── */
  const membersQuery = useMCPQuery<{
    status: string;
    members?: Array<{ id?: string; name?: string; family?: string }>;
  }>("member_360", "list_members", {}, { staleTime: 300_000 });
  const memberOptions = useMemo(() => {
    const raw = membersQuery.data?.members ?? [];
    return raw
      .map((m) => ({
        id: m.id ?? "",
        name: m.name ?? "",
        family: m.family ?? "",
      }))
      .filter((m) => m.id && m.name);
  }, [membersQuery.data]);

  /* ── Al tipear el nombre: si coincide con un socio, autocompleta
     el ID de membresía (patrón G61·A3 de sports) ── */
  const handleMemberNameChange = useCallback(
    (value: string) => {
      setMemberName(value);
      const match = memberOptions.find(
        (m) => m.name.toLowerCase() === value.trim().toLowerCase(),
      );
      if (match) setMemberId(match.id);
    },
    [memberOptions],
  );

  /* ── Al tipear el ID en "agregar miembro": resuelve el nombre ── */
  const addMemberResolution = useMemo(() => {
    const q = addMemberQuery.trim().toLowerCase();
    if (!q) return null;
    return (
      memberOptions.find(
        (m) => m.id.toLowerCase() === q || m.name.toLowerCase() === q,
      ) ?? null
    );
  }, [addMemberQuery, memberOptions]);

  const canAddMember =
    addMemberResolution !== null &&
    !memberIds.includes(addMemberResolution.id) &&
    addMemberResolution.id !== memberId;

  const handleAddMember = useCallback(() => {
    if (!addMemberResolution || !canAddMember) return;
    setMemberIds((prev) => [...prev, addMemberResolution.id]);
    setAddMemberQuery("");
  }, [addMemberResolution, canAddMember]);

  /* ── Los no-socios se calculan, no se tipean (spec) ── */
  const nonMembersCount = Math.max(0, guestCount - membersCount);
  useEffect(() => {
    if (membersCount > guestCount) setMembersCount(guestCount);
  }, [guestCount, membersCount]);

  /* ── Instalación seleccionada (para el detalle) ── */
  const selectedFacility = facilities.find((f) => f.id === facilityId);

  /* ── Horas de fin: posteriores al inicio ── */
  const endHourOptions = useMemo(() => {
    const idx = HOURS.indexOf(startTime);
    return HOURS.slice(idx >= 0 ? idx + 1 : 0);
  }, [startTime]);

  /* ── Validación ── */
  const validate = useCallback((): boolean => {
    const e: Record<string, string> = {};
    if (!facilityId) e.facility = "Seleccioná una instalación";
    if (!date) e.date = "Seleccioná una fecha";
    if (!memberName.trim()) e.memberName = "Ingresá el nombre del socio";
    if (!memberId.trim()) e.memberId = "El ID del socio se completa solo — elegí el socio de la lista";
    if (!startTime) e.startTime = "Seleccioná la hora de inicio";
    if (!endTime) e.endTime = "Seleccioná la hora de fin";
    if (!purpose.trim()) e.purpose = "Describí el propósito de la reserva";
    if (
      selectedFacility &&
      guestCount > selectedFacility.capacity
    ) {
      e.guestCount = `Máximo ${selectedFacility.capacity} para ${selectedFacility.name}`;
    }
    setErrors(e);
    return Object.keys(e).length === 0;
  }, [facilityId, date, memberName, memberId, startTime, endTime, purpose, guestCount, selectedFacility]);

  const handleSubmit = useCallback(
    (ev: React.FormEvent) => {
      ev.preventDefault();
      if (!validate()) return;
      onSubmit({
        facility_id: facilityId,
        date,
        start_time: startTime,
        end_time: endTime,
        member_id: memberId,
        member_name: memberName.trim(),
        guest_count: guestCount,
        members_count: membersCount,
        non_members_count: nonMembersCount,
        purpose: purpose.trim(),
        notes: notes.trim(),
        member_ids: memberIds,
      });
    },
    [validate, onSubmit, facilityId, date, startTime, endTime, memberId, memberName, guestCount, membersCount, nonMembersCount, purpose, notes, memberIds],
  );

  /* ── Escape para cerrar (accesibilidad de modal) ── */
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") onCancel();
    };
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [onCancel]);

  const memberListId = "fac-resv-member-options";
  const addMemberListId = "fac-resv-add-member-options";

  return (
    <form
      className="fac-resv"
      data-prefers-reduced={prefersReduced ? "true" : undefined}
      onSubmit={handleSubmit}
      aria-label="Nueva reserva de instalación"
    >
      {/* ── Instalación (TODAS) ── */}
      <div className="fac-resv__field">
        <label className="fac-resv__label" htmlFor="fac-resv-facility">
          <Calendar size={14} aria-hidden="true" />
          Instalación
        </label>
        <select
          id="fac-resv-facility"
          className="fac-resv__select"
          value={facilityId}
          onChange={(e) => setFacilityId(e.target.value)}
          aria-invalid={!!errors.facility}
        >
          <option value="" disabled>
            Seleccioná una instalación…
          </option>
          {facilities.map((f) => (
            <option key={f.id} value={f.id}>
              {f.name} — {f.location} (cap. {f.capacity})
            </option>
          ))}
        </select>
        {errors.facility && (
          <p className="fac-resv__error" role="alert">{errors.facility}</p>
        )}
      </div>

      {/* ── Fecha + horas (lista desplegable, como los anteriores) ── */}
      <div className="fac-resv__row">
        <div className="fac-resv__field">
          <label className="fac-resv__label" htmlFor="fac-resv-date">
            <Calendar size={14} aria-hidden="true" />
            Fecha
          </label>
          <input
            id="fac-resv-date"
            type="date"
            className="fac-resv__input"
            value={date}
            min={todayISO()}
            onChange={(e) => setDate(e.target.value)}
            aria-invalid={!!errors.date}
          />
          {errors.date && (
            <p className="fac-resv__error" role="alert">{errors.date}</p>
          )}
        </div>
        <div className="fac-resv__field">
          <label className="fac-resv__label" htmlFor="fac-resv-start">
            <Clock size={14} aria-hidden="true" />
            Hora inicio
          </label>
          <select
            id="fac-resv-start"
            className="fac-resv__select"
            value={startTime}
            onChange={(e) => {
              setStartTime(e.target.value);
              setEndTime("");
            }}
            aria-invalid={!!errors.startTime}
          >
            <option value="">Elegí hora…</option>
            {HOURS.map((h) => (
              <option key={h} value={h}>{h}</option>
            ))}
          </select>
          {errors.startTime && (
            <p className="fac-resv__error" role="alert">{errors.startTime}</p>
          )}
        </div>
        <div className="fac-resv__field">
          <label className="fac-resv__label" htmlFor="fac-resv-end">
            <Clock size={14} aria-hidden="true" />
            Hora fin
          </label>
          <select
            id="fac-resv-end"
            className="fac-resv__select"
            value={endTime}
            onChange={(e) => setEndTime(e.target.value)}
            disabled={!startTime}
            aria-invalid={!!errors.endTime}
          >
            <option value="">Elegí hora…</option>
            {endHourOptions.map((h) => (
              <option key={h} value={h}>{h}</option>
            ))}
          </select>
          {errors.endTime && (
            <p className="fac-resv__error" role="alert">{errors.endTime}</p>
          )}
        </div>
      </div>

      {/* ── Socio (datalist: nombre → ID automático) ── */}
      <div className="fac-resv__row">
        <div className="fac-resv__field fac-resv__field--grow">
          <label className="fac-resv__label" htmlFor="fac-resv-member-name">
            <Users size={14} aria-hidden="true" />
            Socio (nombre)
          </label>
          <input
            id="fac-resv-member-name"
            className="fac-resv__input"
            list={memberListId}
            placeholder="Tipeá y elegí de la lista…"
            value={memberName}
            onChange={(e) => handleMemberNameChange(e.target.value)}
            autoComplete="off"
            aria-invalid={!!errors.memberName}
          />
          <datalist id={memberListId}>
            {memberOptions.map((m) => (
              <option key={m.id} value={m.name}>
                {m.id} · {m.family}
              </option>
            ))}
          </datalist>
          {errors.memberName && (
            <p className="fac-resv__error" role="alert">{errors.memberName}</p>
          )}
        </div>
        <div className="fac-resv__field">
          <label className="fac-resv__label" htmlFor="fac-resv-member-id">
            ID de membresía
          </label>
          <input
            id="fac-resv-member-id"
            className="fac-resv__input fac-resv__input--mono"
            value={memberId}
            onChange={(e) => setMemberId(e.target.value)}
            placeholder="Se completa solo"
            aria-invalid={!!errors.memberId}
          />
          {errors.memberId && (
            <p className="fac-resv__error" role="alert">{errors.memberId}</p>
          )}
        </div>
      </div>

      {/* ── Personas: asisten / socios / no socios (spec) ── */}
      <fieldset className="fac-resv__people">
        <legend className="fac-resv__label">
          <Users size={14} aria-hidden="true" />
          Cuántas personas asisten
        </legend>
        <div className="fac-resv__row fac-resv__row--people">
          <div className="fac-resv__field">
            <label htmlFor="fac-resv-guests">Total asistentes</label>
            <input
              id="fac-resv-guests"
              type="number"
              min={1}
              max={selectedFacility?.capacity ?? 999}
              className="fac-resv__input fac-resv__input--mono"
              value={guestCount}
              onChange={(e) =>
                setGuestCount(Math.max(1, Number(e.target.value) || 1))
              }
              aria-invalid={!!errors.guestCount}
            />
          </div>
          <div className="fac-resv__field">
            <label htmlFor="fac-resv-members">Cuántos son socios</label>
            <input
              id="fac-resv-members"
              type="number"
              min={1}
              max={guestCount}
              className="fac-resv__input fac-resv__input--mono"
              value={membersCount}
              onChange={(e) =>
                setMembersCount(
                  Math.min(
                    guestCount,
                    Math.max(1, Number(e.target.value) || 1),
                  ),
                )
              }
            />
          </div>
          <div className="fac-resv__field">
            <label htmlFor="fac-resv-nonmembers">No socios (auto)</label>
            <input
              id="fac-resv-nonmembers"
              type="number"
              className="fac-resv__input fac-resv__input--mono fac-resv__input--readonly"
              value={nonMembersCount}
              readOnly
              tabIndex={-1}
              aria-readonly="true"
            />
          </div>
        </div>
        {errors.guestCount && (
          <p className="fac-resv__error" role="alert">{errors.guestCount}</p>
        )}
      </fieldset>

      {/* ── Agregar miembro por ID de membresía (spec) ── */}
      <fieldset className="fac-resv__add-member">
        <legend className="fac-resv__label">
          <UserCheck size={14} aria-hidden="true" />
          Agregar miembro por ID de membresía
        </legend>
        <div className="fac-resv__row">
          <input
            className="fac-resv__input fac-resv__input--grow"
            list={addMemberListId}
            placeholder="ID de membresía o nombre — se autocompleta"
            value={addMemberQuery}
            onChange={(e) => setAddMemberQuery(e.target.value)}
            autoComplete="off"
            aria-label="ID de membresía del miembro a agregar"
          />
          <datalist id={addMemberListId}>
            {memberOptions.map((m) => (
              <option key={m.id} value={m.id}>
                {m.name} · {m.family}
              </option>
            ))}
          </datalist>
          <Button
            variant="unstyled"
            type="button"
            className="fac-resv__add-btn"
            onClick={handleAddMember}
            disabled={!canAddMember}
          >
            <Plus size={15} aria-hidden="true" />
            Agregar miembro
          </Button>
        </div>
        {addMemberQuery && !addMemberResolution && (
          <p className="fac-resv__hint">
            Sin coincidencias — probá con el ID (m-001…) o el nombre.
          </p>
        )}
        {addMemberResolution && !canAddMember && (
          <p className="fac-resv__hint">
            {addMemberResolution.name} ya está en la lista.
          </p>
        )}
        {memberIds.length > 0 && (
          <ul className="fac-resv__chips" aria-label="Miembros agregados">
            {memberIds.map((id) => {
              const m = memberOptions.find((o) => o.id === id);
              return (
                <li key={id} className="fac-resv__chip">
                  <span className="fac-resv__chip-name">
                    {m?.name ?? id}
                  </span>
                  <span className="fac-resv__chip-id">{id}</span>
                  <Button
                    variant="unstyled"
                    type="button"
                    className="fac-resv__chip-remove"
                    aria-label={`Quitar a ${m?.name ?? id}`}
                    onClick={() =>
                      setMemberIds((prev) => prev.filter((x) => x !== id))
                    }
                  >
                    <X size={13} aria-hidden="true" />
                  </Button>
                </li>
              );
            })}
          </ul>
        )}
      </fieldset>

      {/* ── Propósito + notas ── */}
      <div className="fac-resv__field">
        <label className="fac-resv__label" htmlFor="fac-resv-purpose">
          <FileText size={14} aria-hidden="true" />
          Propósito
        </label>
        <input
          id="fac-resv-purpose"
          className="fac-resv__input"
          placeholder="Ej: cumpleaños familiar, reunión, entrenamiento…"
          value={purpose}
          onChange={(e) => setPurpose(e.target.value)}
          aria-invalid={!!errors.purpose}
        />
        {errors.purpose && (
          <p className="fac-resv__error" role="alert">{errors.purpose}</p>
        )}
      </div>
      <div className="fac-resv__field">
        <label className="fac-resv__label" htmlFor="fac-resv-notes">
          Notas (opcional)
        </label>
        <textarea
          id="fac-resv-notes"
          className="fac-resv__textarea"
          rows={2}
          value={notes}
          onChange={(e) => setNotes(e.target.value)}
        />
      </div>

      {/* ── Acciones ── */}
      <div className="fac-resv__actions">
        <Button
          variant="unstyled"
          type="button"
          className="fac-resv__cancel-btn"
          onClick={onCancel}
        >
          Cancelar
        </Button>
        <Button
          variant="unstyled"
          type="submit"
          className="fac-resv__submit-btn"
          disabled={submitting}
        >
          {submitting ? "Creando reserva…" : "Crear reserva"}
        </Button>
      </div>
    </form>
  );
}

/* ── §3 Helpers ───────────────────────────────────────────── */

function todayISO(): string {
  return new Date().toISOString().split("T")[0];
}

function hourLabel(hour: number): string {
  return `${String(hour).padStart(2, "0")}:00`;
}
