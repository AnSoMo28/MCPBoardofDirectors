// src/features/operations/components/__tests__/facilityOccupancyContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL SEAM get_facility_occupancy — el shape REAL
// (G59 · fixP3 — quinta ronda del propietario)
//
// Reporte: "en centro de operaciones al ingresar en la pestaña
// horarios no carga instalaciones". Reproducido: "Error al cargar
// instalaciones — No se pudo obtener el estado". La causa: el
// contrato TS inventaba data:{facilities:[...]}, pero el backend
// (facility_management_agent.py) y el mock dev emiten
// {status, message, occupancy:[...]} en la RAÍZ. El componente
// leía data?.facilities → siempre undefined → error UI.
//
// Este contrato congela la alineación: las tres partes del seam
// (backend · mock · contrato+componente) hablan el MISMO idioma.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import {
  createMockGetFacilityOccupancy,
} from "@/shared/mocks/factories";

const contractsSrc = readFileSync(
  resolve(__dirname, "../../../../shared/mocks/contracts.ts"),
  "utf8",
);
const scheduleSrc = readFileSync(
  resolve(__dirname, "../SmartSchedule.tsx"),
  "utf8",
);
const briefingSrc = readFileSync(
  resolve(__dirname, "../DailyBriefing.tsx"),
  "utf8",
);

describe("contrato P3 — occupancy[] en la raíz (shape real del seam)", () => {
  it("REGRESIÓN: el contrato NO vuelve a inventar data:{facilities}", () => {
    expect(contractsSrc).not.toMatch(
      /get_facility_occupancy_Contract extends BaseToolResponse \{\s*\n\s*data:/,
    );
  });

  it("el contrato expone occupancy: FacilityOccupancyItem[]", () => {
    expect(contractsSrc).toMatch(
      /get_facility_occupancy_Contract extends BaseToolResponse \{[\s\S]*?occupancy: FacilityOccupancyItem\[\]/,
    );
  });

  it("REGRESIÓN: el componente NO vuelve a leer data?.facilities", () => {
    expect(scheduleSrc).not.toMatch(/data\?\.facilities/);
    expect(briefingSrc).not.toMatch(/data\.facilities/);
  });

  it("SmartSchedule y DailyBriefing leen occupancy[]", () => {
    expect(scheduleSrc).toMatch(/data\?\.occupancy/);
    expect(briefingSrc).toMatch(/data\.occupancy/);
  });

  it("el MOCK emite el shape del contrato: occupancy[] en la raíz", () => {
    const mock = createMockGetFacilityOccupancy();
    expect(Array.isArray(mock.occupancy)).toBe(true);
    expect(mock.occupancy.length).toBeGreaterThan(0);
    const first = mock.occupancy[0];
    for (const key of [
      "facility_id",
      "facility_name",
      "facility_type",
      "status",
      "current_setups",
      "active_maintenance",
      "capacity",
      "opening_time",
      "closing_time",
    ]) {
      expect(first).toHaveProperty(key);
    }
    // el mock NO debe mentir con data.facilities (el shape viejo)
    expect(mock).not.toHaveProperty("data");
    expect(mock).not.toHaveProperty("facilities");
  });

  it("status success y mensaje con conteo (paridad con el backend)", () => {
    const mock = createMockGetFacilityOccupancy();
    expect(mock.status).toBe("success");
    expect(mock.message).toContain(String(mock.occupancy.length));
  });
});
