// src/features/guests/lib/__tests__/guestsPaletteContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DE PALETA — guests SIN amarillo (G56 · fix 13)
//
// El propietario pidió explícitamente ELIMINAR las burbujas
// amarillas. La G55 re-tokenizó el canvas pero mapeó hot →
// amber-400 (#D4A840) — que ES el amarillo saturado. Este
// contrato congela la ausencia: ningún archivo de guests puede
// volver a referenciar el token amber o el amarillo vivo.
//
// La rampa permitida (Silver Tide):
//   blazing → rose-500 #D64457 · hot/warm → gold-400 #C9A96E
//   cool → teal-400 #2A9AB5 · cold/frozen → silver-500/600
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { computeTemperature } from "../guestIntelligence";
import * as fs from "node:fs";
import * as path from "node:path";

/* ── La rampa viva: temperature → color token ── */

describe("contrato de paleta — guests sin amarillo (fix 13)", () => {
  it("hot ya NO es amber-400 (el amarillo que el propietario pidió eliminar)", () => {
    const t = computeTemperature(75); // zona hot (70-89)
    expect(t.color).toBe("var(--color-gold-400)");
    expect(t.color).not.toContain("amber");
  });

  it("la rampa completa no contiene amber", () => {
    for (const value of [95, 80, 60, 40, 20, 5]) {
      const t = computeTemperature(value);
      expect(t.color).not.toContain("amber");
    }
  });

  it("blazing sigue siendo rose (el rojo de urgencia se conserva)", () => {
    const t = computeTemperature(95);
    expect(t.color).toBe("var(--color-rose-400)");
  });

  it("cool sigue siendo teal", () => {
    const t = computeTemperature(40);
    expect(t.color).toBe("var(--color-teal-400)");
  });

  /* ── G57·fix13b: la MASA del canvas es neutra (no dorada) ── */

  it("G57: el freezer también proscribe el dorado MASIVO — los tokens gold en guests se limitan al comentario y al modo celebration", () => {
    // El canvas puede usar gold SOLO como acento de celebración
    // (rgba 0.2); las partículas y el glow calm ya no lo usan.
    const canvas = fs.readFileSync(
      path.resolve(__dirname, "../../components/GuestAmbientCanvas.tsx"),
      "utf8",
    );
    // pickTemperatureColor NO puede devolver warm/hot/gold
    const pickFn =
      canvas.split("function pickTemperatureColor")[1]?.split("\n}")[0] ?? "";
    expect(pickFn).not.toMatch(/return TEMPERATURE_COLORS[.](warm|hot)\b/);
    // el glow calm NO es dorado
    expect(canvas).toMatch(/calm: "rgba\(107, 117, 133, 0\.15\)"/);
  });

  /* ── El freezer: ningún fuente de guests puede revivir el amarillo ── */

  it("NINGÚN archivo de guests referencia el token amber ni el amarillo vivo", () => {
    const guestsDir = path.resolve(__dirname, "../..");
    const forbidden = [
      "amber-400",
      "amber-500",
      "amber-bg",
      "#ffa726",
      "#f5a623",
      "#fbbf24",
      "#D4A840",
      "#d4a853",
      "255, 167, 38",
    ];
    const offenders: string[] = [];

    const walk = (dir: string) => {
      for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        if (entry.name === "__tests__" || entry.name === "node_modules") continue;
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) {
          walk(full);
        } else if (/\.(css|ts|tsx)$/.test(entry.name)) {
          const content = fs.readFileSync(full, "utf8");
          for (const bad of forbidden) {
            // Los comentarios de auditoría (G56·fix13) documentan el
            // amarillo eliminado — se permiten como bitácora.
            for (const line of content.split("\n")) {
              const trimmed = line.trim();
              if (
                trimmed.includes(bad) &&
                !trimmed.startsWith("//") &&
                !trimmed.startsWith("*") &&
                !trimmed.includes("G56·fix13") &&
                !trimmed.includes("e.g.") // docstring de types.ts
              ) {
                offenders.push(`${path.relative(guestsDir, full)}: ${trimmed.slice(0, 80)}`);
              }
            }
          }
        }
      }
    };

    walk(guestsDir);
    expect(offenders).toEqual([]);
  });
});
