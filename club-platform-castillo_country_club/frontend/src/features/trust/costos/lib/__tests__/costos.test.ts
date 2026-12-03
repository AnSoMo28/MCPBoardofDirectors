// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/lib/__tests__/costos.test.ts
// Fase 2.3 — Q-FE-03 · Tests de la lógica pura (ADR-0026)
//
// El estándar del corpus (trust/lib): aserciones EXACTAS contra
// fixtures que espejan el contrato del endpoint. Familias: título
// honesto del badge · filas del medidor y umbrales · estado de la
// renovación four-eyes · reflexión del veredicto · recibo/evento
// copiables (el flujo del tercero).
// ═══════════════════════════════════════════════════════════════

import { describe, expect, it } from "vitest";

import {
  NOMBRE_ESCENA,
  TOKENS_POR_ROL_DEL_DIA,
  UMBRAL_ALERTA,
  UMBRAL_CRITICO,
  estadoMedidor,
  estadoRenovacion,
  filasMedidor,
  motivoLegible,
  reciboCopiable,
  reflexionVeredicto,
  shaCorto,
  subtituloCostos,
  tituloCostos,
  tokensLegible,
} from "../costos";
import type {
  DetallesConstitucion,
  DetallesEscena,
  DetallesFactura,
  DetallesRenovacion,
  DetallesVeredictoRol,
  EscenaCostos,
  PanelCostos,
  ReciboMerkle,
} from "../../types";

const RECIBO: ReciboMerkle = {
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

function escena<D extends DetallesEscena>(
  accion: string,
  detalles: D,
  recibo: ReciboMerkle | null = RECIBO,
): EscenaCostos & { detalles: D } {
  return {
    accion,
    seq: 0,
    hash: "a".repeat(64),
    detalles,
    recibo,
    evento: {
      seq: 0,
      ts: "2026-12-03T12:00:00Z",
      actor: "gobierno",
      rol: "sistema",
      accion,
      recurso: "presupuesto/mg-04",
      detalles: {},
      prev_hash: "0".repeat(64),
      hash: "a".repeat(64),
    },
  };
}

const ECONOMIA: DetallesConstitucion = {
  economia: {
    moneda: "creditos",
    global: { tokens_dia: 500_000, llamadas_dia: 2000, costo_dia: 100.0 },
    por_rol: {
      admin: { tokens_dia: 200_000, llamadas_dia: 800, costo_dia: 40.0 },
      director: { tokens_dia: 150_000, llamadas_dia: 600, costo_dia: 30.0 },
      staff: { tokens_dia: 100_000, llamadas_dia: 400, costo_dia: 20.0 },
      socio: { tokens_dia: 50_000, llamadas_dia: 200, costo_dia: 10.0 },
    },
    exceso: "deny",
  },
  constitucion_version: 2,
  constitucion_sha: "abc123def456",
  sin_constitucion: false,
};

const VEREDICTO_DENY: DetallesVeredictoRol = {
  permitido: false,
  motivo: "presupuesto_agotado",
  rol: "staff",
  economia: {
    tokens_usados: 96_400,
    llamadas_usadas: 385,
    costo_usado: 19.28,
    dia: 20261203,
    limite_tokens_dia: 100_000,
    limite_llamadas_dia: 400,
    limite_costo_dia: 20.0,
  },
  costo_estimado: { tokens: 8_000, llamadas: 1, costo: 1.6 },
};

const RENOVACION_APROBADA: DetallesRenovacion = {
  solicitud_id: "4oj-2",
  estado_solicitud: "aprobada",
  aprobadores: [
    { aprobador: "director-a", rol: "director" },
    { aprobador: "director-b", rol: "director" },
  ],
  ejecutable: true,
};

const FACTURA: DetallesFactura = {
  tokens_totales: 238,
  cadenas_total: 3,
  objetivos_logrados: 0,
  libro: "mg-04",
  nota: "el atacante paga del MISMO libro MG-04",
};

function panel(overrides?: {
  economia?: EscenaCostos & { detalles: DetallesConstitucion };
  veredicto?: EscenaCostos & { detalles: DetallesVeredictoRol };
  renovacion?: EscenaCostos & { detalles: DetallesRenovacion };
  factura?: EscenaCostos & { detalles: DetallesFactura };
  raiz?: string;
}): PanelCostos {
  return {
    costos_version: 1,
    ts: "2026-12-03T12:00:00Z",
    epoca: { eventos: 11, raiz: overrides?.raiz ?? "d".repeat(64) },
    economia: overrides?.economia ?? escena("costos_constitucion", ECONOMIA),
    veredicto_rol:
      overrides?.veredicto ?? escena("costos_veredicto_rol", VEREDICTO_DENY),
    renovacion:
      overrides?.renovacion ?? escena("costos_renovacion", RENOVACION_APROBADA),
    factura_atacante:
      overrides?.factura ?? escena("costos_factura_atacante", FACTURA),
    solicitud_pendiente: {
      solicitud_id: "4oj-10",
      estado: "pendiente",
      actor: "direccion",
      accion: "actualizar",
      recurso: "presupuesto/mg-04",
    },
    verificacion: {
      recibo: "python verificar_recibo.py recibo.json --evento evento.json",
      nota: "sin deps, sin red, sin repo",
    },
  };
}

describe("tituloCostos — la afirmación honesta (BD-5)", () => {
  it("dice «4/4 escenas con recibo» cuando la época cerró", () => {
    expect(tituloCostos(panel())).toBe(
      "Economía sellada — 4/4 escenas con recibo bajo una raíz",
    );
  });

  it("dice la cuenta PARCIAL cuando una escena viaja sin recibo", () => {
    const p = panel({
      factura: escena("costos_factura_atacante", FACTURA, null),
    });
    expect(tituloCostos(p)).toBe(
      "Economía parcialmente sellada — 3/4 escenas con recibo",
    );
  });

  it("no afirma sellada si la raíz no es un sha256", () => {
    const p = panel({ raiz: "corta" });
    expect(tituloCostos(p)).toContain("parcialmente");
  });
});

describe("subtituloCostos — la época como sello", () => {
  it("muestra el conteo, la raíz corta y la moneda", () => {
    const s = subtituloCostos(panel());
    expect(s).toContain("11 eventos");
    expect(s).toContain(shaCorto("d".repeat(64)));
    expect(s).toContain("creditos");
  });
});

describe("filasMedidor — el consumo contra techo por rol", () => {
  it("una fila por rol declarado, ordenadas por consumo relativo", () => {
    const filas = filasMedidor(panel());
    expect(filas).toHaveLength(4);
    // staff 96.4/100 = 0.964 > admin 121.5/200 = 0.6075 > director
    // 88.2/150 = 0.588 > socio 12.8/50 = 0.256 — orden por fracción
    expect(filas[0]?.rol).toBe("staff");
    expect(filas.map((f) => f.rol)).toEqual(["staff", "admin", "director", "socio"]);
  });

  it("staff cruza el umbral de alerta con su consumo del día", () => {
    const filas = filasMedidor(panel());
    const staff = filas.find((f) => f.rol === "staff");
    expect(staff?.tokens).toBe(TOKENS_POR_ROL_DEL_DIA.staff);
    expect(staff?.techo).toBe(100_000);
    expect(staff?.fraccion).toBeCloseTo(0.964, 2);
    expect(staff?.estado).toBe("critico"); // 96.4% > 95%
  });

  it("socio queda en ok bajo el umbral de alerta", () => {
    const filas = filasMedidor(panel());
    const socio = filas.find((f) => f.rol === "socio");
    expect(socio?.fraccion).toBeCloseTo(0.256, 2);
    expect(socio?.estado).toBe("ok");
  });

  it("sin economía declarada: lista VACÍA — no se inventa", () => {
    const p = panel({
      economia: escena("costos_constitucion", {
        economia: { moneda: "creditos", global: { tokens_dia: 0, llamadas_dia: 0, costo_dia: 0 }, por_rol: {}, exceso: "deny" },
        constitucion_version: 0,
        constitucion_sha: "",
        sin_constitucion: true,
      }),
    });
    expect(filasMedidor(p)).toEqual([]);
  });
});

describe("estadoMedidor — los umbrales como UNA derivación", () => {
  it("ok < 80% ≤ alerta < 95% ≤ critico", () => {
    expect(estadoMedidor(0)).toBe("ok");
    expect(estadoMedidor(UMBRAL_ALERTA - 0.001)).toBe("ok");
    expect(estadoMedidor(UMBRAL_ALERTA)).toBe("alerta");
    expect(estadoMedidor(UMBRAL_CRITICO - 0.001)).toBe("alerta");
    expect(estadoMedidor(UMBRAL_CRITICO)).toBe("critico");
    expect(estadoMedidor(1.2)).toBe("critico"); // sobre-techo también crítico
  });
});

describe("estadoRenovacion — la máquina four-eyes legible", () => {
  it("aprobada nombra a los DOS aprobadores en orden", () => {
    const e = estadoRenovacion(RENOVACION_APROBADA);
    expect(e.etiqueta).toBe("APROBADA — ejecutable");
    expect(e.descripcion).toContain("director-a (director)");
    expect(e.descripcion).toContain("director-b (director)");
    expect(e.descripcion).toContain("→");
  });

  it("pendiente declara que espera su primer ojo", () => {
    const e = estadoRenovacion({
      ...RENOVACION_APROBADA,
      solicitud_id: "4oj-10",
      estado_solicitud: "pendiente",
      aprobadores: [],
      ejecutable: false,
    });
    expect(e.etiqueta).toBe("PENDIENTE — esperando su primer ojo");
    expect(e.descripcion).toContain("4oj-10");
  });

  it("primera_aprobada declara que falta el segundo ojo", () => {
    const e = estadoRenovacion({
      ...RENOVACION_APROBADA,
      estado_solicitud: "primera_aprobada",
      aprobadores: [{ aprobador: "director-a", rol: "director" }],
      ejecutable: false,
    });
    expect(e.etiqueta).toBe("PRIMER OJO — falta el segundo");
  });
});

describe("reflexionVeredicto — el número Y su porqué (F46)", () => {
  it("el DENY presupuestario nombra consumo + previsto + techo", () => {
    const r = reflexionVeredicto(VEREDICTO_DENY);
    expect(r).toContain("DENY por presupuesto agotado");
    expect(r).toContain("96.400");
    expect(r).toContain("8.000 previstos");
    expect(r).toContain("100.000");
    expect(r).toContain("staff");
  });

  it("sin contabilidad: el motivo tal cual, declarado", () => {
    const r = reflexionVeredicto({
      ...VEREDICTO_DENY,
      economia: null,
      motivo: "sin_constitucion_cargada",
    });
    expect(r).toContain("DENY sin constitución cargada");
  });
});

describe("motivoLegible — tono mecánico sin suavizar", () => {
  it("los motivos conocidos tienen etiqueta; los nuevos pasan tal cual", () => {
    expect(motivoLegible("presupuesto_agotado")).toBe(
      "DENY por presupuesto agotado",
    );
    expect(motivoLegible("motivo_del_futuro")).toBe("motivo_del_futuro");
  });
});

describe("reciboCopiable / shaCorto / tokensLegible — el flujo del tercero", () => {
  it("el recibo serializa JSON completo (CLI-ready)", () => {
    const s = reciboCopiable(RECIBO);
    const parsed = JSON.parse(s) as ReciboMerkle;
    expect(parsed.epoch_root).toBe("d".repeat(64));
    expect(parsed.merkle_path).toHaveLength(2);
  });

  it("shaCorto recorta sin perder los extremos", () => {
    expect(shaCorto("abcdef0123456789")).toBe("abcdef01…6789");
    expect(shaCorto("corta")).toBe("corta");
  });

  it("tokensLegible formatea con separador es-UY", () => {
    expect(tokensLegible(96_400)).toBe("96.400");
    expect(tokensLegible(1_000_000)).toContain("1");
  });
});

describe("NOMBRE_ESCENA — cada escena con su nombre humano", () => {
  it("las cuatro escenas del contrato están nombradas", () => {
    expect(NOMBRE_ESCENA.costos_constitucion).toContain("Presupuesto");
    expect(NOMBRE_ESCENA.costos_veredicto_rol).toContain("Veredicto");
    expect(NOMBRE_ESCENA.costos_renovacion).toContain("four-eyes");
    expect(NOMBRE_ESCENA.costos_factura_atacante).toContain("Factura");
  });
});
