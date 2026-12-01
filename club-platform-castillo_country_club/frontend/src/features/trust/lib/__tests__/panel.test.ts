// ═══════════════════════════════════════════════════════════════
// src/features/trust/lib/__tests__/panel.test.ts
// Fase 2.1 — Q-FE-01 · Tests de la lógica pura del panel (ADR-0024)
//
// El mismo estándar del corpus (guests/lib): aserciones EXACTAS
// contra fixtures que espejan el contrato del endpoint. Cuatro
// familias: el título del badge (partial success), el subtítulo con
// sello, los hallazgos nombrados, y el sha corto.
// ═══════════════════════════════════════════════════════════════

import { describe, expect, it } from "vitest";

import {
  ETIQUETA_ESTADO,
  TOKEN_ESTADO,
  guardianesConHallazgos,
  shaCorto,
  subtituloBadge,
  tituloBadge,
} from "../panel";
import type { PanelConfianza } from "../../types";

const GUARDIAN_VERDE = {
  guardian: "flota",
  estado: "verde" as const,
  version: 1,
  sha: "d2b1a3b1a1e862639faecff8630a18b67e3769ee135e73f1a5e0e0e7bf8d8dff",
  resumen: "flota VERDE: 19 agentes · 207 tools · manifest v1",
  detalle: "",
};

function fixture(permitido: boolean, estados: string[]): PanelConfianza {
  return {
    panel_version: 1,
    arranque_version: 1,
    accion_ledger: "arranque_guardianes",
    ts: "2026-12-01T12:00:00Z",
    permitido,
    resumen: "arranque VERDE · v1",
    guardianes: estados.map((estado, i) => ({
      ...GUARDIAN_VERDE,
      guardian: `g${i}`,
      estado: estado as PanelConfianza["guardianes"][number]["estado"],
    })),
    skills: {
      version: 1,
      permitido: true,
      verificadas: 6,
      indice_sha256:
        "00e42de4fe1929c5d43c7248000000000000000000000000000000000000000",
      resumen: "skills VERDE: 6 operativas",
      fallos: [],
    },
    verificacion: {
      bundle: "python verificar_bundle.py bundle.json",
      arranque: "python verificar_arranque.py ledger.json",
      recibo: "python verificar_recibo.py <recibo> <raíz>",
      nota: "CLIs stdlib-puras — sin deps, sin red, sin repo",
    },
  };
}

describe("tituloBadge — partial success (BD-5)", () => {
  it("con todo verde afirma la verificación con el conteo exacto", () => {
    const p = fixture(true, ["verde", "verde", "verde", "verde", "verde", "verde"]);
    expect(tituloBadge(p)).toBe(
      "Sistema verificado al arranque — 6/6 guardianes",
    );
  });

  it("con un deny NIEGA la afirmación total y muestra el conteo honesto", () => {
    const p = fixture(false, ["verde", "deny", "verde", "verde", "verde", "verde"]);
    expect(tituloBadge(p)).toBe(
      "Arranque con hallazgos — 5/6 guardianes en verde",
    );
  });

  it("jamás dice «todo OK» cuando permitido es false", () => {
    const p = fixture(false, ["error", "error", "verde", "verde", "verde", "verde"]);
    expect(tituloBadge(p)).not.toContain("Sistema verificado");
  });
});

describe("subtituloBadge — el sello del acta", () => {
  it(" lleva la acción del ledger + ts legible + versión", () => {
    const p = fixture(true, ["verde", "verde", "verde", "verde", "verde", "verde"]);
    const s = subtituloBadge(p);
    expect(s).toContain("arranque_guardianes");
    expect(s).toContain("2026-12-01 12:00:00 UTC");
    expect(s).toContain("v1");
  });
});

describe("guardianesConHallazgos — la línea de falla nombrada", () => {
  it("devuelve solo deny/error — los ausentes no son hallazgos", () => {
    const p = fixture(false, ["verde", "deny", "error", "verde", "ausente", "verde"]);
    const hallazgos = guardianesConHallazgos(p);
    expect(hallazgos).toHaveLength(2);
    expect(hallazgos[0].estado).toBe("deny");
    expect(hallazgos[1].estado).toBe("error");
  });
});

describe("ETIQUETA_ESTADO / TOKEN_ESTADO — trust calibration", () => {
  it("los cuatro estados tienen etiqueta y token (ninguno crudo)", () => {
    for (const estado of ["verde", "deny", "error", "ausente"] as const) {
      expect(ETIQUETA_ESTADO[estado]).toBeTruthy();
      expect(TOKEN_ESTADO[estado]).toMatch(/^var\(--color-/); // token SIEMPRE
    }
  });

  it("tono mecánico: deny es DENEGADO, no «casi listo»", () => {
    expect(ETIQUETA_ESTADO.deny).toBe("DENEGADO");
    expect(ETIQUETA_ESTADO.error).toBe("SIN EVALUAR");
  });
});

describe("shaCorto", () => {
  it("muestra 16 caracteres con elipsis; null es un guion", () => {
    expect(shaCorto("a".repeat(64))).toBe("aaaaaaaaaaaaaaaa…");
    expect(shaCorto(null)).toBe("—");
  });
});
