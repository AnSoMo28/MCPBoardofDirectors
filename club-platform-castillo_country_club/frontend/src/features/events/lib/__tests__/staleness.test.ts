// ═══════════════════════════════════════════════════════════════
// src/features/events/lib/__tests__/staleness.test.ts
// Fase 2.4 — Q-FE-04 · Tests de la lógica pura de staleness (ADR-0027)
//
// El estándar del corpus: aserciones EXACTAS. La deuda A-05 se
// cierra con la moneda REAL (dataUpdatedAt) — estos tests blindan
// que la etiqueta nunca mienta: fresca es fresca, vieja se nombra,
// y sin moneda no se inventa nada.
// ═══════════════════════════════════════════════════════════════

import { describe, expect, it } from "vitest";

import {
  STALE_THRESHOLD_MS,
  badgeFrescura,
  edadDatos,
  etiquetaEdad,
} from "../staleness";

const AHORA = 1_700_000_000_000; // reloj fijo: sin flakiness

describe("edadDatos — la moneda REAL del query", () => {
  it("sin moneda (0/undefined) no hay edad — se declara, no se inventa", () => {
    expect(edadDatos(0, AHORA)).toBeNull();
    expect(edadDatos(Number.NaN, AHORA)).toBeNull();
  });

  it("la edad es la resta aritmética contra el reloj", () => {
    expect(edadDatos(AHORA - 60_000, AHORA)).toBe(60_000);
    expect(edadDatos(AHORA - 5 * 60_000, AHORA)).toBe(300_000);
  });

  it("edad negativa (reloj servidor/cliente) cuenta como fresca: 0", () => {
    expect(edadDatos(AHORA + 5_000, AHORA)).toBe(0);
  });
});

describe("etiquetaEdad — el umbral como UNA derivación", () => {
  it("fresca por debajo del umbral: null (el badge dice «En vivo»)", () => {
    expect(etiquetaEdad(0)).toBeNull();
    expect(etiquetaEdad(STALE_THRESHOLD_MS - 1)).toBeNull();
  });

  it("al cruzar el umbral: «hace N min»", () => {
    expect(etiquetaEdad(STALE_THRESHOLD_MS)).toBe("hace 5 min");
    expect(etiquetaEdad(12 * 60_000)).toBe("hace 12 min");
  });

  it("a la hora: «hace N h»", () => {
    expect(etiquetaEdad(60 * 60_000)).toBe("hace 1 h");
    expect(etiquetaEdad(3 * 60 * 60_000 + 120_000)).toBe("hace 3 h");
  });
});

describe("badgeFrescura — el color es la derivación, jamás decoración", () => {
  it("fresco: «En vivo» en esmeralda", () => {
    const b = badgeFrescura(AHORA - 10_000, AHORA);
    expect(b.label).toBe("En vivo");
    expect(b.color).toBe("var(--color-emerald-400)");
  });

  it("envejecido: «hace N min» en dorado", () => {
    const b = badgeFrescura(AHORA - 7 * 60_000, AHORA);
    expect(b.label).toBe("hace 7 min");
    expect(b.color).toBe("var(--color-gold-400)");
  });

  it("sin moneda: fresco por defecto — nunca un NaN en pantalla", () => {
    const b = badgeFrescura(0, AHORA);
    expect(b.label).toBe("En vivo");
  });
});
