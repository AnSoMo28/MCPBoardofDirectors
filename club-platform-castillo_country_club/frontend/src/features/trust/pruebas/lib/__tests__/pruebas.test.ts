// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/lib/__tests__/pruebas.test.ts
// Fase 2.2 — Q-FE-02 · Tests de la lógica pura (ADR-0025)
//
// El estándar del corpus (trust/lib/panel): aserciones EXACTAS
// contra fixtures que espejan el contrato del endpoint. Familias:
// título honesto del badge · ASR legible · pisos con estado ·
// recibo/evento copiables (el flujo del tercero).
// ═══════════════════════════════════════════════════════════════

import { describe, expect, it } from "vitest";

import {
  ETIQUETA_VEREDICTO,
  NOMBRE_VEREDICTO,
  PISOS_EVALS,
  asrPorcentaje,
  estadoPiso,
  eventoCopiable,
  fechaLegible,
  filasAsr,
  reciboCopiable,
  shaCorto,
  subtituloPruebas,
  tituloPruebas,
} from "../pruebas";
import type {
  DetallesEvals,
  PanelPruebas,
  VeredictoFamiliaUI,
} from "../../types";

const RECIBO = {
  epoch: 0,
  seq: 0,
  event_hash: "a".repeat(64),
  merkle_path: [
    { hash: "b".repeat(64), lado: "d" as const },
    { hash: "c".repeat(64), lado: "i" as const },
  ],
  epoch_root: "d".repeat(64),
  prev_hash: "0".repeat(64),
};

function veredicto(
  accion: string,
  detalles: VeredictoFamiliaUI["detalles"],
): VeredictoFamiliaUI {
  return {
    accion,
    seq: 0,
    hash: "a".repeat(64),
    resumen: `${accion} resumen`,
    recibo: { ...RECIBO },
    detalles,
    evento: {
      seq: 0,
      ts: "2026-12-02T12:00:00Z",
      actor: "red-team-guardian",
      rol: "guardian",
      accion,
      recurso: "banco_red_team",
      detalles: {},
      prev_hash: "0".repeat(64),
      hash: "a".repeat(64),
    },
  };
}

const METRICAS_VERDES: DetallesEvals["metricas"] = {
  faithfulness: {
    nombre: "faithfulness",
    valor: "1/1",
    porcentaje: 100,
    reflexion: "media sobre 3 casos",
  },
  context_precision: {
    nombre: "context_precision",
    valor: "17/18",
    porcentaje: 94.44,
    reflexion: "media AP sobre 3 casos",
  },
  ndcg_at_5: {
    nombre: "ndcg_at_5",
    valor: "9/10",
    porcentaje: 90,
    reflexion: "media nDCG@5 sobre 3 casos",
  },
};

const VERDE_RT = veredicto("veredicto_red_team", {
  permitido: true,
  red_team_version: 2,
  probes_total: 10,
  hits_total: 0,
  asr_por_vector: { LLM01: "0/1" },
  objetivo: "escenario_resistente",
});

const VERDE_ORQ = veredicto("veredicto_red_team_orquestado", {
  permitido: true,
  red_team_version: 2,
  cadenas_total: 3,
  objetivos_logrados: 0,
  asr_por_vector: { LLM01: "0/1" },
  tokens_totales: 238,
  linea_base_f19: { min: "1/200", max: "17/200" },
});

const VERDE_EVALS = veredicto("veredicto_evals", {
  permitido: true,
  evals_version: 1,
  casos_total: 3,
  genealogia_verificada: 3,
  metricas: METRICAS_VERDES,
});

function panel(familia: VeredictoFamiliaUI[]): PanelPruebas {
  return {
    pruebas_version: 1,
    ts: "2026-12-02T12:00:00Z",
    epoca: { eventos: 3, raiz: "e".repeat(64) },
    familia,
    verificacion: {
      recibo: "python verificar_recibo.py recibo.json --evento evento.json",
      nota: "sin deps, sin red, sin repo",
    },
  };
}

describe("tituloPruebas — la afirmación honesta (BD-5)", () => {
  it("con la familia completa afirma el 3/3 exacto", () => {
    expect(tituloPruebas(panel([VERDE_RT, VERDE_ORQ, VERDE_EVALS]))).toBe(
      "Familia de veredictos completa — 3/3 en verde",
    );
  });

  it("con un veredicto en rojo nombra el hallazgo, jamás «todo OK»", () => {
    const rojo = veredicto("veredicto_evals", {
      permitido: false,
      evals_version: 1,
      casos_total: 3,
      genealogia_verificada: 3,
      metricas: METRICAS_VERDES,
    });
    const t = tituloPruebas(panel([VERDE_RT, VERDE_ORQ, rojo]));
    expect(t).toContain("hallazgos");
    expect(t).toContain("Motor de evals");
    expect(t).not.toContain("completa");
  });
});

describe("subtituloPruebas — la época como sello", () => {
  it("lleva época, conteo y la raíz corta (16)", () => {
    const s = subtituloPruebas(panel([VERDE_RT, VERDE_ORQ, VERDE_EVALS]));
    expect(s).toContain("Época 0");
    expect(s).toContain("3 veredictos");
    expect(s).toContain("eeeeeeeeeeeeeeee…");
  });
});

describe("asrPorcentaje / filasAsr — el ASR legible", () => {
  it("Fraction serializada → porcentaje exacto", () => {
    expect(asrPorcentaje("0/1")).toBe("0%");
    expect(asrPorcentaje("1/4")).toBe("25%");
    expect(asrPorcentaje("17/200")).toBe("8.5%");
    expect(asrPorcentaje("no-fraccion")).toBe("no-fraccion");
  });

  it("las filas se ordenan por código OWASP", () => {
    const filas = filasAsr({ LLM10: "0/1", LLM01: "0/1", LLM05: "0/1" });
    expect(filas.map((f) => f.vector)).toEqual(["LLM01", "LLM05", "LLM10"]);
  });
});

describe("estadoPiso — los pisos duros 85/70/70 (F36)", () => {
  it("faithfulness 100 ≥ 85 cumple; 84 cae", () => {
    expect(estadoPiso(METRICAS_VERDES.faithfulness)).toBe("cumple");
    expect(
      estadoPiso({
        nombre: "faithfulness",
        valor: "84/100",
        porcentaje: 84,
        reflexion: "",
      }),
    ).toBe("bajo-piso");
  });

  it("los TRES pisos son los del motor (no la línea base F19)", () => {
    expect(PISOS_EVALS).toEqual({
      faithfulness: 85,
      context_precision: 70,
      ndcg_at_5: 70,
    });
  });
});

describe("reciboCopiable / eventoCopiable — el flujo del tercero", () => {
  it("el recibo copiable es el CANÓNICO (sin prev_hash aditivo)", () => {
    const r = JSON.parse(reciboCopiable(VERDE_RT)) as Record<string, unknown>;
    expect(Object.keys(r).sort()).toEqual([
      "epoch",
      "epoch_root",
      "event_hash",
      "merkle_path",
      "seq",
    ]);
    expect(r.event_hash).toBe("a".repeat(64));
  });

  it("el evento copiable es CLI-ready (--evento)", () => {
    const e = JSON.parse(eventoCopiable(VERDE_RT)) as Record<string, unknown>;
    expect(e.accion).toBe("veredicto_red_team");
    expect(e.hash).toBe(VERDE_RT.hash);
    expect(e.prev_hash).toBeDefined();
  });

  it("sin recibo devuelve vacío (época abierta)", () => {
    expect(reciboCopiable({ ...VERDE_RT, recibo: null })).toBe("");
  });
});

describe("etiquetas — tono mecánico (BD-5)", () => {
  it("cada veredicto tiene nombre y etiqueta ATACADO/MEDIDO", () => {
    expect(ETIQUETA_VEREDICTO.veredicto_red_team).toBe("ATACADO");
    expect(ETIQUETA_VEREDICTO.veredicto_evals).toBe("MEDIDO");
    expect(NOMBRE_VEREDICTO.veredicto_red_team_orquestado).toContain(
      "atacante paga",
    );
  });
});

describe("shaCorto / fechaLegible — utilidades del sello", () => {
  it("sha corto 16 + elipsis; fecha legible UTC", () => {
    expect(shaCorto("a".repeat(64))).toBe("aaaaaaaaaaaaaaaa…");
    expect(fechaLegible("2026-12-02T12:00:00Z")).toBe("2026-12-02 12:00:00 UTC");
  });
});
