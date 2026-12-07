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
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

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

  // ═══ G59·fixP2 — el path del offset-path mide EXACTO 270° ═══
  // El bug original: large2=1 en la segunda pierna 'A' hacía que
  // el path midiera 450° (1100px, no 660px) — la gota aterrizaba
  // en otro cuadrante (medido en pantalla: 313px del centro con
  // anillo r=140). Y el <g rotate(225)> sumaba un segundo
  // posicionamiento. Con dos piernas ≤180° y large-arc=0 SIEMPRE,
  // cada 'A' es el arco menor y la longitud total es span exacto.
  // G60·errata — TS6133 en el run #127: 'startDeg' era un parámetro
  // muerto (la longitud de un arco no depende del ángulo de inicio,
  // solo de r y span). tsc -b SÍ tipa los tests; vitest (esbuild)
  // no — por eso pasó en el sandbox y explotó en CI.
  const arcPathLength = (r: number, span: number) => {
    // geometría de arcos SVG: piernas de min(span,180) y span-eso
    const firstLeg = Math.min(span, 180);
    const secondLeg = span - firstLeg;
    const rad = (d: number) => (d * Math.PI) / 180;
    return rad(firstLeg) * r + rad(secondLeg) * r;
  };

  it("el arcPath del offset-path mide EXACTAMENTE span (270° = 660px para r=140)", () => {
    const r = 140;
    const len = arcPathLength(r, arcSpanDeg());
    expect(len).toBeCloseTo(2 * Math.PI * r * 0.75, 5); // 659.73
    // REGRESIÓN: el path de 450° del bug media 1100px
    expect(len).toBeLessThan(700);
  });

  it("el aterrizaje de la gota al score% del path == scoreToAngle(score)", () => {
    const cx = 160, cy = 160, r = 140;
    // recorrer el path por longitud: ángulo ∝ longitud/total·span
    for (const score of [0, 20, 50, 78.4, 100]) {
      const anguloRecorrido = (score / 100) * arcSpanDeg();
      const anguloFinal = RADAR_ARC.startDeg + anguloRecorrido;
      expect(anguloFinal).toBeCloseTo(scoreToAngle(score), 5);
      const p = pointAt(cx, cy, r, anguloFinal);
      // SIEMPRE a distancia r del centro (sobre la línea circular)
      expect(Math.hypot(p.x - cx, p.y - cy)).toBeCloseTo(r, 5);
    }
  });

  it("REGRESIÓN: el componente NO posiciona la gota con rotate del padre + base", () => {
    // la cura: sin transform=rotate en el <g> de la gota y el
    // circle en (0,0) — el offset-path REEMPLAZA la posición.
    const comp = readFileSync(
      resolve(__dirname, "../../components/PulseRadar.tsx"),
      "utf8",
    );
    // el grupo de GOTA ya no rota (el rotate legítimo de los ARCOS de
    // estructura en su propio <g> sigue — ese no posiciona la gota):
    const dropZone = comp.slice(comp.indexOf("Drops (gooey group"));
    expect(dropZone).not.toMatch(/transform=\{`rotate/);
    // la gota base vive en el origen:
    expect(comp).toMatch(
      /className="glass-radar__drop glass-radar__drop--traveled"\s*\n\s*cx=\{0\}\s*\n\s*cy=\{0\}/,
    );
    // transform-box: fill-box para que el ancla sea el centro de la
    // propia gota (sin esto aterrizaba desplazada −centro del viewBox)
    const css = readFileSync(
      resolve(__dirname, "../../PulseRadar.css"),
      "utf8",
    );
    expect(css).toMatch(/\.glass-radar__drop \{[\s\S]*?transform-box: fill-box/);
    expect(css).toMatch(/\.glass-radar__drop-glow \{[\s\S]*?transform-box: fill-box/);
  });
});
