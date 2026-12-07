// src/shared/components/layout/__tests__/performanceContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DE PERFORMANCE — el fondo no puede tirar el CPU
// (G59 · fixP1 — quinta ronda del propietario)
//
// Reporte: "antes no se daba una activación de los ventiladores de
// mi pc al ingresar a la plataforma; ahora apenas ingreso se
// disparan a máxima potencia". Medido en el árbol del propietario
// (52c0524): el fluid sim Navier-Stokes full-viewport consumía el
// main thread (en dev: ~2100ms/s de long tasks). Curas aplicadas
// y verificadas en build de PRODUCCIÓN (0 long tasks · 60fps ·
// 0 jank): cap de cadencia 30fps + presupuesto liviano + auto-pausa
// tras 30s de inactividad.
//
// Este contrato congela las curas a nivel de fuente: si alguien
// sube el presupuesto del sim o quita los frenos, el test grita.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const src = readFileSync(
  resolve(__dirname, "../WebGLBackground.tsx"),
  "utf8",
);

describe("contrato P1 — el fondo es AMBIENTE, no un juego", () => {
  it("REGRESIÓN: el presupuesto del sim NO vuelve a los valores de juego", () => {
    // el costo original: SIM 128 · DYE 1024 · PRESIÓN×20 · BLOOM×8
    expect(src).not.toMatch(/SIM_RESOLUTION:\s*128/);
    expect(src).not.toMatch(/DYE_RESOLUTION:\s*1024/);
    expect(src).not.toMatch(/PRESSURE_ITERATIONS:\s*20/);
    expect(src).not.toMatch(/BLOOM_ITERATIONS:\s*8/);
  });

  it("presupuesto liviano: SIM 96 · DYE 512 · PRESIÓN×10 · BLOOM×4", () => {
    expect(src).toMatch(/SIM_RESOLUTION:\s*96/);
    expect(src).toMatch(/DYE_RESOLUTION:\s*512/);
    expect(src).toMatch(/PRESSURE_ITERATIONS:\s*10/);
    expect(src).toMatch(/BLOOM_ITERATIONS:\s*4/);
  });

  it("SUNRAYS desactivado (el pase más caro del render)", () => {
    expect(src).toMatch(/SUNRAYS:\s*false/);
  });

  it("cap de cadencia: máximo 30fps para el sim de fondo", () => {
    expect(src).toMatch(/FRAME_INTERVAL_MS\s*=\s*1000\s*\/\s*30/);
  });

  it("auto-pausa por inactividad: 30s sin interacción → el loop DUERME", () => {
    expect(src).toMatch(/IDLE_TIMEOUT_MS\s*=\s*30_000/);
    // el loop se detiene de verdad (return), no solo salta frames
    expect(src).toMatch(/if \(config\.PAUSED\) return;/);
  });

  it("el despertar está cableado: mousemove/touch/mousedown reviven el fondo", () => {
    expect(src).toMatch(/window\.addEventListener\("mousemove", wake/);
    expect(src).toMatch(/window\.addEventListener\("touchstart", wake/);
  });

  it("cleanup: destroy() remueve los listeners de wake (sin fugas)", () => {
    expect(src).toMatch(
      /window\.removeEventListener\("mousemove", wake\)/,
    );
  });
});
