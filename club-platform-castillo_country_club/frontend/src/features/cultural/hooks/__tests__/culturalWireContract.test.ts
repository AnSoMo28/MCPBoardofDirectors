// src/features/cultural/hooks/__tests__/culturalWireContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL WIRE — cultural_social (G55 · fix 7)
//
// Congela los shapes QUE EL BACKEND ENVÍA de verdad:
//   - summary/analytics → objeto Pydantic plano (status dentro)
//   - calendar → sobre {status, calendar: [...], total_items}
//   - entidades → manage_*(action:"list") → sobres con su clave
//   - proposals → sobre {status, proposals: [...]}
//
// El crash original: "data.proposals.map is not a function" — el
// hook tipaba el sobre como array; para un objeto, .length es
// undefined ≠ 0 → el guard pasaba → .map reventaba.
//
// Fuente: club_mcp/agents/cultural_social_agent.py (returns
// verificados línea a línea contra el árbol @ 14224f0).
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { unwrapEnvelope, unwrapObject } from "../adaptCulturalWire";

/* ── Fixtures: wires serializados REALES (model_dump del backend) ── */

const WIRE_PROPOSALS = {
  status: "success",
  message: "🎯 3 propuestas de engagement cultural para all",
  proposals: [
    {
      id: "prop-001",
      title: "Serie Gastronómica Mediterránea",
      description: "Cenas temáticas mensuales con chef invitado.",
      category: "dining",
      target_demographic: "families",
      estimated_budget: 450_000,
      implementation_effort: "medium",
      suggested_timeline: "Q1 2027",
      expected_impact: "high",
    },
  ],
  engagement_score: 72,
  total_proposals: 3,
  focus_area: "all",
  priority_ranking: ["Serie Gastronómica Mediterránea"],
};

const WIRE_EVENTS = {
  status: "success",
  message: "📋 Encontramos 2 eventos sociales.",
  events: [
    {
      id: "evt-001",
      name: "Mix de Bienvenida 2027",
      event_type: "mixer",
      venue: "Terraza Principal",
      date: "2027-01-15",
      status: "confirmed",
    },
  ],
};

const WIRE_ERROR = {
  status: "error",
  message: "Error generando propuestas: boom",
  proposals: [],
  total_proposals: 0,
};

const WIRE_CALENDAR = {
  status: "success",
  message: "📅 Calendario cultural: 4 actividad(es) programada(s).",
  calendar: [
    { id: "cal-001", title: "Brunch de temporada", type: "event", date: "2027-01-10" },
  ],
  total_items: 4,
  summary: { event: 2, exhibition: 1, program: 1 },
};

describe("contrato del wire — cultural_social", () => {
  it("los fixtures del backend NO son arrays (el sobre existe)", () => {
    // Base del contrato: si el backend dejara de enviar sobres,
    // este test obliga a revisar el adapter.
    expect(Array.isArray(WIRE_PROPOSALS)).toBe(false);
    expect(Array.isArray(WIRE_EVENTS)).toBe(false);
  });

  it("unwrapEnvelope desenvuelve proposals del sobre", () => {
    const proposals = unwrapEnvelope<{ id: string }>(WIRE_PROPOSALS, "proposals");
    expect(proposals).toHaveLength(1);
    expect(proposals![0].id).toBe("prop-001");
  });

  it("unwrapEnvelope desenvuelve events/acts/programs/exhibitions", () => {
    const events = unwrapEnvelope<{ id: string }>(WIRE_EVENTS, "events");
    expect(events).toHaveLength(1);
    expect(events![0].id).toBe("evt-001");

    const acts = unwrapEnvelope(WIRE_EVENTS, "acts");
    expect(acts).toEqual([]); // clave ausente → fallback, sin crash
  });

  it("unwrapEnvelope desenvuelve calendar", () => {
    const calendar = unwrapEnvelope<{ id: string }>(WIRE_CALENDAR, "calendar");
    expect(calendar).toHaveLength(1);
  });

  it("un sobre de error degrada a lista vacía — NUNCA a crash", () => {
    const proposals = unwrapEnvelope<{ id: string }>(WIRE_ERROR, "proposals");
    expect(proposals).toEqual([]);
  });

  it("el crash original ya no reproducen: .map sobre el unwrap funciona", () => {
    // Exactamente lo que useCulturalDashboard hacía cuando reventaba.
    const data = {
      proposals: unwrapEnvelope<{ id: string }>(WIRE_PROPOSALS, "proposals"),
    };
    expect(() =>
      data.proposals!.map((p) => p.id),
    ).not.toThrow();
  });

  it("undefined (cargando) se preserva — no es lista vacía", () => {
    expect(unwrapEnvelope(undefined, "proposals")).toBeUndefined();
  });

  it("un array plano (mocks dev) pasa tal cual", () => {
    const plain = [{ id: "a" }, { id: "b" }];
    expect(unwrapEnvelope(plain, "proposals")).toEqual(plain);
  });

  it("un objeto roto sin clave esperada degrada a vacío", () => {
    expect(unwrapEnvelope({ status: "success", data: 42 }, "proposals")).toEqual([]);
    expect(unwrapEnvelope(null, "proposals")).toEqual([]);
    expect(unwrapEnvelope("string", "proposals")).toEqual([]);
  });

  it("unwrapObject desenvuelve preferences de un sobre de objeto", () => {
    const wire = {
      status: "success",
      preferences: { preferred_categories: ["music"] },
    };
    const prefs = unwrapObject<{ preferred_categories: string[] }>(wire, "preferences");
    expect(prefs?.preferred_categories).toEqual(["music"]);
  });

  it("unwrapObject con objeto plano (mock dev) lo pasa tal cual", () => {
    const plain = { preferred_categories: ["art"] };
    expect(unwrapObject(plain, "preferences")).toEqual(plain);
  });
});
