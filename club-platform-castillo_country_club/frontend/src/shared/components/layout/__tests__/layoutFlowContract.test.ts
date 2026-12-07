// src/shared/components/layout/__tests__/layoutFlowContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DE LAYOUT — el documento scrollea · el welcome no ciega
// (G58 · fixes R3 + R4 — cuarta ronda del propietario)
//
// Reproducido en vivo contra el árbol del propietario (93579b2,
// run #125 VERDE): el shell h-screen + overflow-hidden + main
// overflow-y-auto ENTERRABA el contenido — El Pulse con el radar
// cortado al 55% y las cards a y=793 invisibles en un viewport
// de 577 (docScroll=false). Y el WelcomeModal z-90 tapaba el
// sidebar al 100% en primera visita con el botón "Entendido"
// rozando el fold ("desapareciste todo el panel lateral").
//
// Este contrato congela las DOS curas a nivel de fuente: si
// alguien reintroduce la prisión de scroll o un modal sin
// salida de emergencia, el test grita.
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const layoutSrc = readFileSync(
  resolve(__dirname, "../DashboardLayout.tsx"),
  "utf8",
);
const modalTsx = readFileSync(
  resolve(__dirname, "../WelcomeModal.tsx"),
  "utf8",
);
const modalCss = readFileSync(
  resolve(__dirname, "../WelcomeModal.css"),
  "utf8",
);

describe("contrato R3 — el layout fluye en el DOCUMENTO (no scroll interno)", () => {
  it("REGRESIÓN: el shell NO vuelve a clavar h-screen + overflow-hidden", () => {
    // el defecto original: <div className="glass-layout-shell flex h-screen overflow-hidden">
    expect(layoutSrc).not.toMatch(
      /glass-layout-shell flex h-screen overflow-hidden/,
    );
  });

  it("el shell fluye: min-h-screen, sin overflow-hidden global", () => {
    expect(layoutSrc).toMatch(/glass-layout-shell flex min-h-screen flex-col/);
  });

  it("REGRESIÓN: el main NO vuelve a tener overflow-y-auto (la prisión de scroll)", () => {
    // el main debe fluir — su scroll vive en el documento
    expect(layoutSrc).not.toMatch(/flex-1 overflow-y-auto p-4/);
  });

  it("el listener de auto-colapso escucha al DOCUMENTO (window.scrollY), no al main interno", () => {
    expect(layoutSrc).toMatch(/window\.scrollY > 100/);
    expect(layoutSrc).not.toMatch(/main\.scrollTop > 100/);
  });
});

describe("contrato R4 — el welcome no ciega al propietario", () => {
  it("REGRESIÓN: ESC cierra el modal (salida de emergencia garantizada)", () => {
    expect(modalTsx).toMatch(/e\.key === "Escape"/);
  });

  it("el panel está acotado: max-height 85vh con footer fijo", () => {
    expect(modalCss).toMatch(/max-height:\s*85vh/);
    expect(modalCss).toMatch(/flex-direction:\s*column/);
    expect(modalCss).toMatch(/flex-shrink:\s*0/);
  });

  it("el cuerpo scrollea INTERNO (no el panel entero que empuja el botón al fold)", () => {
    expect(modalCss).toMatch(/overflow-y:\s*auto/);
  });
});
