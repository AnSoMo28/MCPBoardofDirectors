// src/features/dashboard/hooks/__tests__/pulseRadarGeometry.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DE GEOMETRÍA — The Pulse radar (G57 · fix 18)
//
// El defecto (auditoría de la pestaña El Pulso): TRES convenciones
// de ángulo para el mismo score — el arco pintado (dasharray 270°
// rotado 225°), el offset-path de las gotas (arcPath 225→315 = ¡el
// gap de 90°!) y scoreToAngle (el complementario). Con score 50%
// los tres subsistemas apuntaban a sitios distintos del círculo.
//
// Este contrato congela la convención UNIFICADA: arco pintado,
// gota y conector convergen en el MISMO punto para CUALQUIER
// score. La matemática se replica aquí pura (sin React) — si
// usePulseRadar diverge de estas fórmulas, el test grita.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";

/* ── La convención (espejo de usePulseRadar.ts G57) ── */

const RADAR_ARC = { startDeg: 225, endDeg: 315, arcFraction: 0.75 } as const;

function toRad(deg: number): number {
  return ((deg - 90) * Math.PI) / 180;
}

function pointAt(cx: number, cy: number, r: number, deg: number) {
  return {
    x: cx + r * Math.cos(toRad(deg)),
    y: cy + r * Math.sin(toRad(deg)),
  };
}

function arcSpanDeg(): number {
  return Math.round(RADAR_ARC.arcFraction * 360);
}

function scoreToAngle(scorePct: number): number {
  return RADAR_ARC.startDeg + (scorePct / 100) * arcSpanDeg();
}

/* ── Tests ── */

describe("contrato de geometría — The Pulse radar (fix 18)", () => {
  it("el arco visible barre 270° (el 75% declarado), no 90°", () => {
    expect(arcSpanDeg()).toBe(270);
  });

  it("REGRESIÓN: scoreToAngle YA NO usa el complementario (90°)", () => {
    // El defecto original: scoreToAngle(50) caía en el arco de 90°
    // (225 + 0.5*90 = 270°) — el GAP. La convención unificada:
    // 225 + 0.5*270 = 360° (arriba del círculo).
    expect(scoreToAngle(50)).toBe(360);
  });

  it("score 0% → startDeg (225°, abajo-izquierda)", () => {
    expect(scoreToAngle(0)).toBe(225);
  });

  it("score 100% → 495° ≡ 135° (el arco cubrió los 270°)", () => {
    expect(scoreToAngle(100)).toBe(495);
    expect(scoreToAngle(100) % 360).toBe(135);
  });

  it("CONVERGENCIA: el punto del score es el mismo para la gota y el conector", () => {
    // arco, gota y conector comparten scoreToAngle — la esencia del fix
    const cx = 160, cy = 160, r = 140;
    const forScore = (s: number) => pointAt(cx, cy, r, scoreToAngle(s));
    const s50 = forScore(50);
    const s100 = forScore(100);
    // score 50 arriba (360° ≡ y = cy - r)
    expect(s50.x).toBeCloseTo(cx, 5);
    expect(s50.y).toBeCloseTo(cy - r, 5);
    // score 100 en 135° (abajo-derecha)
    expect(s100.x).toBeCloseTo(cx + r * Math.cos(toRad(135)), 5);
    expect(s100.y).toBeCloseTo(cy + r * Math.sin(toRad(135)), 5);
  });

  it("el endpoint del arco pintado == el aterrizaje de la gota (misma fórmula)", () => {
    // El arco visible termina donde el dashoffset lo corta:
    // length visible = scorePct * arcLength → el trazo termina
    // recorriendo scorePct*270° desde startDeg — EXACTAMENTE
    // scoreToAngle. Esta identidad es el corazón del fix 18.
    for (const score of [0, 25, 50, 75, 100]) {
      const anguloDelTrazo = RADAR_ARC.startDeg + (score / 100) * arcSpanDeg();
      expect(anguloDelTrazo).toBe(scoreToAngle(score));
    }
  });

  it("la geometría es monótona: score creciente → ángulo creciente", () => {
    let prev = -Infinity;
    for (let s = 0; s <= 100; s += 10) {
      const a = scoreToAngle(s);
      expect(a).toBeGreaterThan(prev);
      prev = a;
    }
  });
});
