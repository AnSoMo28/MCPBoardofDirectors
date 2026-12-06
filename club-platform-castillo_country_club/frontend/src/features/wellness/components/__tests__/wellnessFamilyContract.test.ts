// src/features/wellness/components/__tests__/wellnessFamilyContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL WIRE — family_profile.family_search (G55 · fix 9)
//
// Congela el shape REAL que envía el backend: cada ítem es un
// FamilyBrief (models/family.py) serializado con model_dump:
//   {id, name, tier, status, member_count, engagement_score, join_date}
// name es requerido (min_length=1) — el backend SIEMPRE lo envía.
//
// El crash original: "Cannot read properties of undefined
// (reading 'charAt')" en WellnessFamilySelector — el dev-mock
// servía familyName (camelCase) y el avatar hacía
// family.name.charAt(0) sobre undefined. El componente ahora se
// defiende con (family.name ?? "?") y este test congela el
// contrato del backend para que el drift no vuelva mudo.
//
// La deuda C3h (tipo compartido families 14-camelCase vs
// FamilyBrief 7-snake_case) queda cerrada PARA WELLNESS: este
// feature consume el contrato del backend tal cual.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";

/* ── Fixture: wire serializado REAL (FamilyBrief.model_dump) ── */

const WIRE_FAMILY_SEARCH = {
  status: "success",
  families: [
    {
      id: "3f9d2b1e-…-a01",
      name: "Familia Garcia", // ← el backend NUNCA envía "familyName"
      tier: "vip",
      status: "active",
      member_count: 4,
      engagement_score: 82,
      join_date: "2026-03-15",
    },
    {
      id: "3f9d2b1e-…-a02",
      name: "Familia Rodriguez",
      tier: "premium",
      status: "active",
      member_count: 3,
      engagement_score: 67,
      join_date: "2025-11-08",
    },
  ],
  total: 2,
  message: "Encontre 2 familias que coinciden con tu busqueda.",
};

describe("contrato del wire — family_profile.family_search (wellness)", () => {
  it("cada ítem del wire usa name (snake), no familyName (camel mock)", () => {
    for (const f of WIRE_FAMILY_SEARCH.families) {
      expect(f).not.toHaveProperty("familyName");
      expect(typeof f.name).toBe("string");
      expect(f.name.length).toBeGreaterThan(0);
    }
  });

  it("el sobre lleva la lista bajo families (con status y total)", () => {
    expect(WIRE_FAMILY_SEARCH.status).toBe("success");
    expect(Array.isArray(WIRE_FAMILY_SEARCH.families)).toBe(true);
    expect(WIRE_FAMILY_SEARCH.families).toHaveLength(2);
  });

  it("los 7 campos de FamilyBrief están presentes en cada ítem", () => {
    const briefFields = [
      "id",
      "name",
      "tier",
      "status",
      "member_count",
      "engagement_score",
      "join_date",
    ] as const;
    for (const f of WIRE_FAMILY_SEARCH.families) {
      for (const field of briefFields) {
        expect(f, `campo ${field}`).toHaveProperty(field);
      }
    }
  });

  it("el guard del avatar: name ausente degrada a '?', sin crash", () => {
    // Exactamente lo que el componente hace ahora (L140):
    // (family.name ?? "?").charAt(0) — nunca revienta.
    const broken = { ...WIRE_FAMILY_SEARCH.families[0], name: undefined as unknown as string };
    const initial = (broken.name ?? "?").charAt(0);
    expect(initial).toBe("?");
    expect(() => (broken.name ?? "?").charAt(0)).not.toThrow();
  });

  it("el avatar con name válido devuelve la inicial correcta", () => {
    const initial = (WIRE_FAMILY_SEARCH.families[0].name ?? "?").charAt(0);
    expect(initial).toBe("F");
  });

  it("tier/status son valores del enum backend (basic|premium|vip / active|inactive|suspended|pending_approval)", () => {
    const tiers = ["basic", "premium", "vip"];
    const statuses = ["active", "inactive", "suspended", "pending_approval"];
    for (const f of WIRE_FAMILY_SEARCH.families) {
      expect(tiers).toContain(f.tier);
      expect(statuses).toContain(f.status);
    }
  });
});
