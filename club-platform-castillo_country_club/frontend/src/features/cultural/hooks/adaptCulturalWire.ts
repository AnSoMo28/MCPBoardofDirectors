// src/features/cultural/hooks/adaptCulturalWire.ts
// ═══════════════════════════════════════════════════════════
// Adapter wire→frontend para el dominio cultural (G55 · fix 7).
//
// El backend (cultural_social_agent) responde TODOS sus tools con
// un sobre {status, message, <clave>: [...]}. El hook tipaba cada
// respuesta como el array pelado (aserción que miente en runtime):
// para un objeto, `.length` es undefined ≠ 0 → el guard pasaba y
// `.map` reventaba ("data.proposals.map is not a function").
//
// Este módulo desenvuelve cada sobre UNA vez, en useCulturalData:
//   - sobre de éxito → la lista bajo su clave
//   - sobre de error ({status:"error"}) → lista vacía (no crash)
//   - respuesta ya plana / ausente → undefined / lista vacía
//
// Los shapes de las claves calzan con los modelos Pydantic
// (CulturalEvent, EntertainmentAct, CulturalProgram, ArtExhibition,
// CulturalProposal) — el drift era SOLO el sobre, no los ítems.
// Test de contrato: culturalWireContract.test.ts.
// ═══════════════════════════════════════════════════════════

/**
 * Desenvuelve un sobre del backend: {status, message, key: T[]}.
 * - Sobre con lista bajo `key` → la lista.
 * - Sobre de error o sin la clave → fallback (default []).
 * - Respuesta ya plana (array) → tal cual (compat mocks dev).
 * - undefined (aún cargando) → undefined SIN tocar el fallback,
 *   para no confundir "cargando" con "vacío".
 */
export function unwrapEnvelope<T>(
  wire: unknown,
  key: string,
  fallback: T[] = [],
): T[] | undefined {
  if (wire === undefined) return undefined;
  if (Array.isArray(wire)) return wire as T[];
  if (wire !== null && typeof wire === "object") {
    const env = wire as Record<string, unknown>;
    const inner = env[key];
    if (Array.isArray(inner)) return inner as T[];
    if (env.status === "error") return fallback;
    // Objeto sin la clave esperada y sin error explícito: el
    // contrato se rompió — degradar a vacío, jamás crash.
    return fallback;
  }
  return fallback;
}

/**
 * Desenvuelve un sobre de objeto único (member preferences):
 * {status, message, preferences: {...}} → el objeto.
 */
export function unwrapObject<T>(
  wire: unknown,
  key: string,
): T | undefined {
  if (wire === undefined) return undefined;
  if (wire !== null && typeof wire === "object") {
    const env = wire as Record<string, unknown>;
    const inner = env[key];
    if (inner !== null && typeof inner === "object") return inner as T;
    if (env.status === "error") return undefined;
    // El objeto puede venir plano (mocks dev) — pasarlo tal cual.
    if (!("status" in env)) return wire as T;
    return undefined;
  }
  return undefined;
}

/**
 * Desenvuelve un objeto Pydantic PLANO con status dentro (G56 · fix 11,
 * endurecido G57 · fix 11b).
 *
 * summary/analytics responden con el model_dump() completo — el
 * objeto lleva `status:"success"` como campo propio. El defecto
 * cazado en G56: cuando el backend cae al `except`, responde el
 * sobre mínimo {"status":"error","message":...} SIN los arrays
 * (category_performance, venue_utilization, …) — objeto truthy
 * que el cast ciego `as CulturalAnalytics` dejaba pasar, y
 * rule1_diversity reventaba en `cats.length` de undefined.
 *
 * La TERCERA capa (cazada en vivo en G57): el MOCK dev de
 * get_cultural_analytics envuelve TODO bajo una clave `data`
 * ({status, message, data: {category_performance, …}}) — un shape
 * que NINGÚN unwrap anterior desenvolvía, así que el crash
 * persistía en modo dev-mock aunque el backend real estuviera
 * bien. Este unwrap ahora deglute las dos formas:
 *
 * - Objeto success plano (backend) → tal cual.
 * - Sobre con `data` anidado (mock dev) → la capa interna.
 * - Sobre de error → undefined (el hook muestra "cargando").
 * - Sin status → tal cual (mocks planos de compatibilidad).
 *
 * Además valida el contrato mínimo ANTES de devolver: si el
 * objeto resultante no tiene la clave `probe` (ej.
 * 'category_performance' para analytics), el wire es basura —
 * undefined, jamás un objeto a medias que reviente aguas abajo.
 */
export function unwrapPydantic<T extends { status?: unknown }>(
  wire: unknown,
  probe?: keyof T,
): T | undefined {
  if (wire === undefined) return undefined;
  if (wire !== null && typeof wire === "object") {
    const env = wire as Record<string, unknown>;
    if (env.status === "error") return undefined;

    // G57: el mock dev envuelve el Pydantic bajo `data`
    if (
      env.data !== null &&
      typeof env.data === "object" &&
      !Array.isArray(env.data)
    ) {
      const inner = env.data as Record<string, unknown>;
      if (inner.status === "error") return undefined;
      if (probe !== undefined && inner[probe as string] === undefined) {
        return undefined;
      }
      return inner as T;
    }

    // Contrato mínimo: el Pydantic plano debe traer la clave sonda
    if (probe !== undefined && env[probe as string] === undefined) {
      return undefined;
    }
    return wire as T;
  }
  return undefined;
}

/** Tipo del sobre crudo que devuelve useMCPQuery para cultural. */
export type CulturalWire = unknown;
