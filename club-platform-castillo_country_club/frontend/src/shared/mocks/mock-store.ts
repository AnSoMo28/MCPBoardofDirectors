// src/shared/mocks/mock-store.ts
// ═══════════════════════════════════════════════════════════
// G62 · Ronda 8 — Mock Store persistente para el registry DEV
//
// PROBLEMA QUE CURA: las fábricas de mock eran funciones SIN ESTADO —
// event_create/family_create/manage_court_reservations devolvían
// "success/pending_approval" pero no escribían en ningún lado, y
// event_get_calendar/family_search/get_facility_reservations servían
// arrays enlatados que jamás contenían lo creado. El propietario veía
// "se creó" → el calendario/listado → nada. "Se ghostea".
//
// DISEÑO:
//   - Estado en memoria (arrays por dominio) + espejo en localStorage
//     (`castillo-mock-store-v1`) con try/catch (quota/SSR) — si el
//     almacenamiento falla, la sesión en memoria sigue funcionando.
//   - Las fábricas CREATE escriben aquí; las fábricas LIST/DETAIL/
//     CALENDAR combinan semilla enlatada + store (creados al frente).
//   - IDs deterministas y legibles (evt-mock-001, fam-mock-001…).
//   - Sin dependencias: puro TS, importable por factories.ts.
//   - DEV-only por construcción: mock-registry solo se carga en dev
//     (loadMockRegistry gatea import.meta.env.DEV).
// ═══════════════════════════════════════════════════════════

import type {
  EventCategory,
  EventStatus,
  FamilyStatus,
  MemberTier,
} from "@shared/types/domain-enums";

/** Entrada mínima de evento creado vía mock (calendario + detalle). */
export interface MockStoreEvent {
  readonly id: string;
  readonly title: string;
  readonly category: EventCategory;
  readonly status: EventStatus;
  readonly date_start: string; // ISO;
  readonly date_end: string; // ISO;
  readonly location: string;
  readonly current_attendance: number;
  readonly max_capacity: number;
  /* Espejo del union EventPricingModel de features/events/types.ts
   * (shared no puede importar de features; mantener sincronizado). */
  readonly pricing_model: "free" | "subsidized" | "paid" | "premium";
  readonly description?: string;
  readonly created_at: string;
}

/** Entrada mínima de familia creada vía mock (listado + detalle). */
export interface MockStoreFamily {
  readonly id: string;
  readonly familyName: string;
  readonly status: FamilyStatus;
  readonly tier: MemberTier;
  readonly since: string;
  readonly memberCount: number;
  readonly totalBalance: number;
  readonly engagementScore: number;
  readonly churnRisk: "low" | "medium" | "high";
  readonly lastActivity: string;
  readonly address?: string;
  readonly notes?: string;
  readonly primaryContact: {
    id: string;
    firstName: string;
    lastName: string;
    dateOfBirth: string;
    email: string;
    phone: string;
    role: "titular";
    engagementScore: number;
    activities: string[];
    status: "active";
    joinedAt: string;
  };
  readonly members: Array<{
    id: string;
    firstName: string;
    lastName: string;
    dateOfBirth: string;
    email?: string;
    phone?: string;
    role: string;
  }>;
  readonly created_at: string;
}

/** Reserva de cancha deportiva creada vía mock (arena + listado). */
export interface MockStoreCourtReservation {
  readonly id: string;
  readonly court_name: string;
  readonly sport: string;
  readonly member_id: string;
  readonly member_name: string;
  readonly date: string; // YYYY-MM-DD;
  readonly start_time: string; // HH:MM;
  readonly end_time: string; // HH:MM;
  readonly status: "confirmed" | "inactive";
  readonly purpose: string;
  readonly notes: string | null;
  readonly created_at: string;
}

/** Reserva de instalación (facilities) creada vía mock (calendario). */
export interface MockStoreFacilityReservation {
  readonly id: string;
  readonly facility_id: string;
  readonly facility_name: string;
  readonly family_name: string;
  readonly member_id?: string;
  readonly date: string; // YYYY-MM-DD;
  readonly start_time: string;
  readonly end_time: string;
  readonly guest_count: number;
  readonly purpose: string;
  readonly status: string;
  readonly created_at: string;
}

/* Estado interno del store: se muta SOLO por reemplazo de arrays/entradas
 * (las interfaces DTO de arriba son readonly; este registro interno es el
 * único writers' room). X-22 aplica a interfaces públicas — este es el
 * tipo privado del módulo, representado como type para dejar explícito
 * que no es un contrato que viaja. */
type MockStoreState = {
  events: MockStoreEvent[];
  families: MockStoreFamily[];
  courtReservations: MockStoreCourtReservation[];
  facilityReservations: MockStoreFacilityReservation[];
  seq: Record<string, number>;
};

const STORAGE_KEY = "castillo-mock-store-v1";

function emptyState(): MockStoreState {
  return {
    events: [],
    families: [],
    courtReservations: [],
    facilityReservations: [],
    seq: {},
  };
}

function loadState(): MockStoreState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return emptyState();
    const parsed = JSON.parse(raw) as Partial<MockStoreState>;
    return {
      events: Array.isArray(parsed.events) ? parsed.events : [],
      families: Array.isArray(parsed.families) ? parsed.families : [],
      courtReservations: Array.isArray(parsed.courtReservations)
        ? parsed.courtReservations
        : [],
      facilityReservations: Array.isArray(parsed.facilityReservations)
        ? parsed.facilityReservations
        : [],
      seq: parsed.seq ?? {},
    };
  } catch {
    return emptyState();
  }
}

const state: MockStoreState = loadState();

function persist(): void {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
  } catch {
    /* quota excedida o entorno sin storage: la memoria de sesión manda */
  }
}

function nextId(prefix: string): string {
  const n = (state.seq[prefix] ?? 0) + 1;
  state.seq[prefix] = n;
  return `${prefix}-${String(n).padStart(3, "0")}`;
}

export const mockStore = {
  /* ── Eventos ── */
  events: {
    list(): MockStoreEvent[] {
      return [...state.events].sort((a, b) =>
        a.date_start.localeCompare(b.date_start),
      );
    },
    add(
      ev: Omit<MockStoreEvent, "id" | "created_at">,
    ): MockStoreEvent & { id: string } {
      const entry: MockStoreEvent = {
        ...ev,
        id: nextId("evt-mock"),
        created_at: new Date().toISOString(),
      };
      state.events.unshift(entry);
      persist();
      return entry;
    },
    get(id: string): MockStoreEvent | undefined {
      return state.events.find((e) => e.id === id);
    },
  },

  /* ── Familias ── */
  families: {
    list(): MockStoreFamily[] {
      return [...state.families].sort((a, b) =>
        b.created_at.localeCompare(a.created_at),
      );
    },
    add(
      fam: Omit<MockStoreFamily, "id" | "created_at">,
    ): MockStoreFamily {
      const entry: MockStoreFamily = {
        ...fam,
        id: nextId("fam-mock"),
        created_at: new Date().toISOString(),
      };
      state.families.unshift(entry);
      persist();
      return entry;
    },
    get(id: string): MockStoreFamily | undefined {
      return state.families.find((f) => f.id === id);
    },
  },

  /* ── Reservas de cancha (deportes) ── */
  courtReservations: {
    list(): MockStoreCourtReservation[] {
      return [...state.courtReservations].sort((a, b) =>
        `${a.date}${a.start_time}`.localeCompare(`${b.date}${b.start_time}`),
      );
    },
    add(
      res: Omit<MockStoreCourtReservation, "id" | "created_at">,
    ): MockStoreCourtReservation {
      const entry: MockStoreCourtReservation = {
        ...res,
        id: nextId("res-mock"),
        created_at: new Date().toISOString(),
      };
      state.courtReservations.unshift(entry);
      persist();
      return entry;
    },
    cancel(id: string): boolean {
      const idx = state.courtReservations.findIndex((r) => r.id === id);
      if (idx === -1) return false;
      state.courtReservations[idx] = {
        ...state.courtReservations[idx],
        status: "inactive",
      };
      persist();
      return true;
    },
  },

  /* ── Reservas de instalaciones (facilities) ── */
  facilityReservations: {
    list(): MockStoreFacilityReservation[] {
      return [...state.facilityReservations].sort((a, b) =>
        `${a.date}${a.start_time}`.localeCompare(`${b.date}${b.start_time}`),
      );
    },
    add(
      res: Omit<MockStoreFacilityReservation, "id" | "created_at">,
    ): MockStoreFacilityReservation {
      const entry: MockStoreFacilityReservation = {
        ...res,
        id: nextId("facres-mock"),
        created_at: new Date().toISOString(),
      };
      state.facilityReservations.unshift(entry);
      persist();
      return entry;
    },
  },

  /** Total de entradas persistidas — para diagnósticos y tests. */
  size(): { events: number; families: number; courtReservations: number; facilityReservations: number } {
    return {
      events: state.events.length,
      families: state.families.length,
      courtReservations: state.courtReservations.length,
      facilityReservations: state.facilityReservations.length,
    };
  },

  /** Limpieza manual (consola del dev o Settings): borra el store. */
  reset(): void {
    state.events = [];
    state.families = [];
    state.courtReservations = [];
    state.facilityReservations = [];
    state.seq = {};
    persist();
  },
};
