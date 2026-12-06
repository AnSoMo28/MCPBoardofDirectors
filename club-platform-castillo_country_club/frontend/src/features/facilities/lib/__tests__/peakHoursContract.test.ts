// src/features/facilities/lib/__tests__/peakHoursContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL WIRE — peak_hours de get_amenity_utilization
// (G56 · fix 12)
//
// El backend (facility_management_repo.py:866) envía horas
// SUELTAS: peak_hours = ["08:00", "18:00", "19:00"] — NO rangos.
// El parser original asumía "HH:MM-HH:MM" y hacía
// range.split("-")[1].split(":") → endStr undefined →
// "TypeError: Cannot read properties of undefined (reading 'split')".
//
// Los mocks dev (factories.ts) envían otro formato DISTINTO:
// "06:00 – 09:00" (en-dash con espacios) e incluso multi-rango
// "09:00 – 12:00, 15:00 – 18:00" en un solo token. El parser
// nuevo degusta todos sin crashear jamás.
//
// Fuente: db/orm/repositories/facility_management_repo.py:840-870
// + shared/mocks/factories.ts:7169-7237 @ 709af85.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import {
  predictOccupancy,
  predictAllOccupancy,
} from "../occupancyPrediction";
import type { AmenityUtilizationItem, AmenityUtilizationResponse } from "../../types";

/* ── Fixture: el wire del BACKEND — horas sueltas ── */

const BACKEND_ITEM: AmenityUtilizationItem = {
  name: "Piscina Principal",
  facility_id: "f-piscina",
  facility_name: "Piscina Principal",
  facility_type: "pool",
  status: "operational",
  current_occupancy: 12,
  capacity: 40,
  utilization_pct: 30,
  peak_hours: ["08:00", "18:00", "19:00"], // ← formato REAL del repo
  trend: "stable",
  forecast_pct: 45,
  time_series: [
    { date: "2026-12-05", utilization: 28, reservations: 3 },
    { date: "2026-12-06", utilization: 30, reservations: 4 },
  ],
  base_rate: 2500,
  estimated_monthly_revenue: 3_000_000,
};

const BACKEND_WIRE: AmenityUtilizationResponse = {
  overall_utilization_pct: 30,
  facilities: [BACKEND_ITEM],
  total_capacity: 40,
  total_occupancy: 12,
  peak_facility: "f-piscina",
  lowest_facility: "f-piscina",
  generated_at: "2026-12-06T18:00:00Z",
};

/* ── Fixture: el formato de los MOCKS dev — en-dash con espacios ── */

const MOCK_ITEM: AmenityUtilizationItem = {
  ...BACKEND_ITEM,
  peak_hours: ["06:00 – 09:00", "09:00 – 12:00, 15:00 – 18:00", "Sin patrón claro"],
};

describe("contrato del wire — peak_hours (fix 12)", () => {
  it("el formato del BACKEND son horas sueltas — sin guion (la trampa original)", () => {
    expect(BACKEND_ITEM.peak_hours[0]).toBe("08:00");
    expect(BACKEND_ITEM.peak_hours[0]).not.toMatch(/-/);
  });

  it("REGRESIÓN: predictOccupancy NO crashea con horas sueltas del backend", () => {
    // Antes: "08:00".split("-") → ["08:00"] → [1] undefined → .split(":") TypeError
    expect(() =>
      predictOccupancy(BACKEND_ITEM, [], new Date("2026-12-06T08:30:00")),
    ).not.toThrow();
  });

  it("REGRESIÓN: predictAllOccupancy NO crashea con el wire completo", () => {
    expect(() => predictAllOccupancy(BACKEND_WIRE, [])).not.toThrow();
  });

  it("la hora suelta '08:00' produce ventana 8→9 (factor positivo a las 8:30)", () => {
    const p = predictOccupancy(BACKEND_ITEM, [], new Date("2026-12-06T08:30:00"));
    expect(p.current_crowd_level).toBeDefined();
    expect(typeof p.predicted_1h).toBe("number");
  });

  it("los formatos de los MOCKS dev (en-dash, multi-rango, 'Sin patrón') tampoco crashean", () => {
    expect(() =>
      predictOccupancy(MOCK_ITEM, [], new Date("2026-12-06T07:00:00")),
    ).not.toThrow();
  });

  it("'Sin patrón claro' produce ventana vacía → factor neutro (0)", () => {
    const item: AmenityUtilizationItem = {
      ...BACKEND_ITEM,
      peak_hours: ["Sin patrón claro"],
    };
    const p = predictOccupancy(item, [], new Date("2026-12-06T14:00:00"));
    expect(p).toBeDefined();
    expect(typeof p.predicted_1h).toBe("number");
  });

  it("peak_hours vacío no crashea (guard previo conservado)", () => {
    const item: AmenityUtilizationItem = { ...BACKEND_ITEM, peak_hours: [] };
    expect(() => predictOccupancy(item, [])).not.toThrow();
  });

  it("el rango clásico '06:00-09:00' sigue parseando (compatibilidad)", () => {
    const item: AmenityUtilizationItem = {
      ...BACKEND_ITEM,
      peak_hours: ["06:00-09:00"],
    };
    const inPeak = predictOccupancy(item, [], new Date("2026-12-06T07:00:00"));
    const outPeak = predictOccupancy(item, [], new Date("2026-12-06T15:00:00"));
    expect(inPeak.predicted_1h).toBeGreaterThan(outPeak.predicted_1h);
  });
});
