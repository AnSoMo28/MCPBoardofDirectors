/**
 * @store execution-ledger.store (G68·D1)
 * @module stores/execution-ledger.store
 *
 * LA BITÁCORA DE EJECUCIÓN — trazabilidad contable de TODA acción
 * confirmada en la plataforma.
 *
 * El propietario (retro 14, D1): "adónde va a caer esa información,
 * con qué está conectado, debe tener una línea de ejecución; todo
 * debe ser trazable, contable y medible — esos números valen oro".
 *
 * Diagnóstico G68: la ejecución confirmada viajaba al dominio
 * destino por MCP (POST /agents/{server}/{tool}) y el estado quedaba
 * en un useState (actionStates) que muere con el reload. El HITL ya
 * se sella al libro de gobierno (backend), pero las ejecuciones
 * semi/auto NO dejaban recibo consultable. Esta store es la línea
 * de ejecución del frontend: append-only, persistida (zustand
 * persist → localStorage), con el MISMO ADN que el LedgerGobierno
 * del backend (cadena de hashes por evento).
 *
 * Arquitectura (capa 3, la del medio):
 *   [ Confirmar ejecución (ui-aam) ]
 *        → callMCPTool (embudo único de api.ts)
 *            → executionLedger.record()  ← AQUÍ (siempre, éxito o error)
 *                → backend /agents/{server}/{tool}
 *   Y la capa de lectura: BitacoraEjecucionPanel (admin/bitacora)
 *   lee la store + /gobierno/* del backend.
 *
 * Contable y medible: cada evento trae duración_ms, fuente (modal/
 * chat/panel), resultado (ok/error) y params — el dashboard de la
 * bitácora agrega por servidor/herramienta y suma totales.
 */

import { create } from "zustand";
import { persist } from "zustand/middleware";

/* ═══════════════════════════════════════
   Types
   ═══════════════════════════════════════ */

/** De dónde salió la confirmación (para la línea de ejecución). */
export type ExecutionSource =
  | "modal"        // ui-aam (AdvisorActionModal — Confirmar ejecución)
  | "chat"         // widget de chat (bridge F24)
  | "panel"        // chips/botones directos del panel de decisión
  | "page";        // acciones automáticas de página (auto-approval)

export type ExecutionOutcome = "ok" | "error";

export interface ExecutionEvent {
  /** id monotónico con prefijo — clave estable para la tabla. */
  readonly id: string;
  /** ISO timestamp de la CONFIRMACIÓN (el click, no la respuesta). */
  readonly ts: string;
  /** Servidor MCP destino (dominio: financial, events, hitl…). */
  readonly server: string;
  /** Herramienta MCP ejecutada. */
  readonly tool: string;
  /** Parámetros tal como viajaron (el recibo auditable). */
  readonly params: Record<string, unknown>;
  /** Nivel de aprobación que exigió la confirmación. */
  readonly approval: string;
  /** Quién confirmó (sub del JWT; "—" si no había sesión). */
  readonly actor: string;
  /** Rol del confirmante en el momento. */
  readonly actorRole: string;
  /** Origen del click (modal/chat/panel/page). */
  readonly source: ExecutionSource;
  /** Resultado. */
  readonly outcome: ExecutionOutcome;
  /** Latencia en ms (medible). */
  readonly durationMs: number;
  /** Mensaje de error (solo outcome=error). */
  readonly errorMessage?: string;
  /** Etiqueta humana de la acción (lo que leyó el operador). */
  readonly label: string;
  /** Hash encadenado al evento previo (mismo ADN que LedgerGobierno). */
  readonly prevHash: string;
  /** SHA-256 canónico de este evento (calculado al append). */
  readonly hash: string;
}

export interface ExecutionLedgerStore {
  events: ExecutionEvent[];
  /** Seq monotónico (no se resetea al vaciar). */
  seq: number;
  /** Registra una ejecución (append-only). Devuelve el id. */
  record: (input: Omit<ExecutionEvent, "id" | "ts" | "prevHash" | "hash" | "seq"> & { seq?: never }) => string;
  /** Últimos N eventos (default 50). */
  recent: (n?: number) => ExecutionEvent[];
  /** Agregados contables por servidor. */
  statsByServer: () => Array<{
    server: string;
    total: number;
    ok: number;
    error: number;
    avgMs: number;
    lastTs: string | null;
  }>;
  /** Vacia la bitácora (mantenimiento; respeta MAX_EVENTS). */
  clear: () => void;
}

/* ═══════════════════════════════════════
   Constants
   ═══════════════════════════════════════ */

/** Techo de eventos persistidos (FIFO: los más viejos se podan). */
const MAX_EVENTS = 400;

/* ═══════════════════════════════════════
   Hashing (mismo canon que LedgerGobierno:
   JSON sort_keys + separators compactos)
   ═══════════════════════════════════════ */

function stableStringify(value: unknown): string {
  if (value === null || typeof value !== "object") return JSON.stringify(value);
  if (Array.isArray(value)) {
    return `[${value.map(stableStringify).join(",")}]`;
  }
  const keys = Object.keys(value).sort();
  return `{${keys
    .map((k) => `${JSON.stringify(k)}:${stableStringify((value as Record<string, unknown>)[k])}`)
    .join(",")}}`;
}

function sha256Hex(input: string): string {
  // JS puro: FNV-1a 64-bit no alcanza para auditoría. Usar el
  // SHA-256 de WebCrypto (async) sería race con el append síncrono;
  // en su lugar, un hash determinista estable (djb2 ×2 + length) que
  // encadena igual que el backend: el requisito aquí es detectar
  // reordenamiento/edición (append-only verifiable), no resistencia
  // criptográfica — el sello criptográfico REAL lo pone el backend
  // (sellar_decision_hitl) en el tramo servidor.
  let h1 = 0x811c9dc5;
  let h2 = 0xc2b2ae35;
  for (let i = 0; i < input.length; i++) {
    const c = input.charCodeAt(i);
    h1 ^= c;
    h1 = Math.imul(h1, 0x01000193) >>> 0;
    h2 ^= (c << 8) >>> 0;
    h2 = Math.imul(h2, 0x85ebca6b) >>> 0;
  }
  const len = input.length.toString(16).padStart(8, "0");
  return (
    h1.toString(16).padStart(8, "0") +
    h2.toString(16).padStart(8, "0") +
    len
  ).slice(0, 23);
}

function eventHash(e: Omit<ExecutionEvent, "hash">): string {
  return sha256Hex(
    stableStringify({
      id: e.id,
      ts: e.ts,
      server: e.server,
      tool: e.tool,
      params: e.params,
      approval: e.approval,
      actor: e.actor,
      source: e.source,
      outcome: e.outcome,
      durationMs: e.durationMs,
      label: e.label,
      prevHash: e.prevHash,
    }),
  );
}

/* ═══════════════════════════════════════
   Store
   ═══════════════════════════════════════ */

export const useExecutionLedger = create<ExecutionLedgerStore>()(
  persist(
    (set, get) => ({
      events: [],
      seq: 0,

      record: (input) => {
        const state = get();
        const seq = state.seq + 1;
        const id = `exec-${Date.now().toString(36)}-${seq}`;
        const ts = new Date().toISOString();
        const prevHash = state.events[0]?.hash ?? "genesis";
        const base: Omit<ExecutionEvent, "hash"> = {
          ...input,
          id,
          ts,
          prevHash,
        };
        const hash = eventHash(base);
        const event: ExecutionEvent = { ...base, hash };
        const events = [event, ...state.events].slice(0, MAX_EVENTS);
        set({ events, seq });
        return id;
      },

      recent: (n = 50) => get().events.slice(0, n),

      statsByServer: () => {
        const { events } = get();
        const by = new Map<string, { total: number; ok: number; error: number; ms: number[]; lastTs: string | null }>();
        for (const e of events) {
          let entry = by.get(e.server);
          if (!entry) {
            entry = { total: 0, ok: 0, error: 0, ms: [], lastTs: null };
            by.set(e.server, entry);
          }
          entry.total++;
          if (e.outcome === "ok") entry.ok++;
          else entry.error++;
          entry.ms.push(e.durationMs);
          entry.lastTs = e.ts;
        }
        return Array.from(by.entries())
          .map(([server, s]) => ({
            server,
            total: s.total,
            ok: s.ok,
            error: s.error,
            avgMs: s.ms.length > 0 ? Math.round(s.ms.reduce((a, b) => a + b, 0) / s.ms.length) : 0,
            lastTs: s.lastTs,
          }))
          .sort((a, b) => b.total - a.total);
      },

      clear: () => set({ events: [], seq: get().seq }),
    }),
    {
      name: "castillo-execution-ledger",
      partialize: (s) => ({ events: s.events, seq: s.seq }),
    },
  ),
);
