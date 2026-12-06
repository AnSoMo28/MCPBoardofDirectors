// src/features/facilities/lib/advisor/__tests__/facilitiesSignals.test.ts
// ═══════════════════════════════════════════════════════════
// REGRESIÓN DEL CICLO DE IMPORTS (G55 · fix 8)
//
// El bug: facilitiesRules ↔ facilitiesAdvisorConfig se importaban
// mutuamente (reglas→señales, config→reglas). Entrando por el
// config (el chunk lazy de la ruta Facilities), los exports de
// señales estaban en TDZ cuando las reglas ejecutaban su body →
// ReferenceError: Cannot access 'FAC_OCCUPANCY_CRITICAL' before
// initialization. Vitest no lo veía porque sus suites entran por
// las reglas directamente.
//
// Este test reproduce AMBAS entradas del grafo en el MISMO
// proceso: importa el config primero (la entrada que crasheaba),
// luego las reglas, y verifica que cada señal esté inicializada
// y que FR2 (la regla que usa FAC_OCCUPANCY_CRITICAL a nivel de
// módulo) exista con su emitSignals intacto.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";

// Entrada 1 — la que mataba el chunk lazy de la ruta.
import {
  FACILITIES_ADVISOR_CONFIG,
  FAC_COMPONENT_FAILURE,
  FAC_COMFORT_CASCADE,
  FAC_REVENUE_DECLINE,
  FAC_OCCUPANCY_CRITICAL,
  FAC_CROSS_DOMAIN_IMPACT,
  FACILITIES_SIGNALS,
} from "../facilitiesAdvisorConfig";

// Entrada 2 — la que vitest siempre usó (y por eso no veía el bug).
import { FACILITIES_RULES } from "../facilitiesRules";
import {
  FAC_OCCUPANCY_CRITICAL as FROM_LEAF,
} from "../facilitiesSignals";

describe("regresión TDZ — facilities advisor no tiene ciclo de imports", () => {
  it("las 5 señales están inicializadas entrando por el config", () => {
    // Si el ciclo volviera, esta línea es exactamente el crash
    // original (acceso a binding en TDZ).
    expect(FAC_COMPONENT_FAILURE.id).toBe("fac_component_failure");
    expect(FAC_COMFORT_CASCADE.id).toBe("fac_comfort_cascade");
    expect(FAC_REVENUE_DECLINE.id).toBe("fac_revenue_decline");
    expect(FAC_OCCUPANCY_CRITICAL.id).toBe("fac_occupancy_critical");
    expect(FAC_CROSS_DOMAIN_IMPACT.id).toBe("fac_cross_domain_impact");
  });

  it("FACILITIES_SIGNALS re-exporta las 5 señales del módulo hoja", () => {
    expect(FACILITIES_SIGNALS).toHaveLength(5);
    expect(FAC_OCCUPANCY_CRITICAL).toBe(FROM_LEAF);
  });

  it("las 18 reglas existen y FR2 tiene su emitSignals intacto", () => {
    expect(FACILITIES_RULES).toHaveLength(18);
    const fr2 = FACILITIES_RULES.find((r) => r.id === "FR2");
    expect(fr2).toBeDefined();
    expect(fr2!.emitSignals).toContain(FAC_OCCUPANCY_CRITICAL);
  });

  it("el config registra las reglas (sigue siendo el punto de registro)", () => {
    expect(FACILITIES_ADVISOR_CONFIG.rules).toHaveLength(18);
  });

  it("las señales del config y las de la hoja son el mismo objeto", () => {
    // Sanity: el re-export no clona — un solo origen de verdad.
    expect(FACILITIES_ADVISOR_CONFIG.rules).toBe(FACILITIES_RULES);
  });
});
