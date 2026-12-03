// ═══════════════════════════════════════════════════════════════
// src/features/events/lib/staleness.ts
// Fase 2.4 — Q-FE-04 · La antigüedad de los datos como lógica pura
// (ADR-0027)
//
// La deuda A-04/A-05 del EventCalendar se cierra: staleness mide
// "hace cuánto VERIFICAMOS" con la moneda REAL de TanStack Query
// (dataUpdatedAt), no con un sello local que puede discrepar. Esta
// es la parte PURA (el hook useStaleness del componente la consume;
// su migración a shared/hooks avanza un dominio a la vez).
// ═══════════════════════════════════════════════════════════════

/** Umbral: por debajo, los datos cuentan como frescos (5 min). */
export const STALE_THRESHOLD_MS = 5 * 60_000;

/** La etiqueta humanizada de la edad, o null si es fresca. */
export function etiquetaEdad(ageMs: number): string | null {
  if (ageMs < STALE_THRESHOLD_MS) return null;
  const minutes = Math.floor(ageMs / 60_000);
  if (minutes < 60) return `hace ${minutes} min`;
  return `hace ${Math.floor(minutes / 60)} h`;
}

/** La edad de los datos contra su moneda (dataUpdatedAt del query).
 * Sin moneda (0/undefined) no hay edad: null — se declara, no se
 * inventa. Edad negativa (reloj del servidor vs cliente) = fresca. */
export function edadDatos(dataUpdatedAt: number, ahora = Date.now()): number | null {
  if (!Number.isFinite(dataUpdatedAt) || dataUpdatedAt <= 0) return null;
  return Math.max(0, ahora - dataUpdatedAt);
}

/** El badge de frescura: verde fresco, dorado cuando envejece. */
export function badgeFrescura(
  dataUpdatedAt: number,
  ahora = Date.now(),
): { label: string; color: string } {
  const edad = edadDatos(dataUpdatedAt, ahora);
  const etiqueta = edad === null ? null : etiquetaEdad(edad);
  if (etiqueta) return { label: etiqueta, color: "var(--color-gold-400)" };
  return { label: "En vivo", color: "var(--color-emerald-400)" };
}
