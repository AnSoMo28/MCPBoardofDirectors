// ═══════════════════════════════════════════════════════════════
// src/features/trust/costos/components/ReciboMerkleCostos.tsx
// Fase 2.3 — Q-FE-03 · EL RECIBO EXPANDIBLE de la economía (ADR-0026)
//
// Mismo elemento único de la familia de pruebas, ahora para cada
// escena económica: la inclusión Merkle se EXPANDE en el click
// (details/summary nativo = a11y por defecto) — época · camino
// hoja→raíz · raíz · el evento JSON. Los botones copian recibo+
// evento para que el tercero corra `verificar_recibo.py` offline.
// ═══════════════════════════════════════════════════════════════

import { useState } from "react";

import { Button } from "@/shared/components/ui/Button";

import { eventoCopiable, reciboCopiable } from "../lib/costos";
import type { EscenaCostos } from "../types";
import "./ReciboMerkleCostos.css";

interface Props {
  escena: EscenaCostos;
}

async function copiar(texto: string): Promise<boolean> {
  try {
    await navigator.clipboard.writeText(texto);
    return true;
  } catch {
    return false; // clipboard puede no estar disponible (http local)
  }
}

export function ReciboMerkleCostos({ escena }: Props) {
  const [copiado, setCopiado] = useState<string | null>(null);
  const r = escena.recibo;

  if (!r) {
    return (
      <p className="recibo-costos recibo-costos--abierto">
        Época aún abierta: el evento viaja sellado en la cadena lineal
        del ledger; el recibo de inclusión llega con el próximo sello
        (doctrina 4.4 — se declara, no se inventa).
      </p>
    );
  }

  const marcar = async (que: string, texto: string) => {
    const ok = await copiar(texto);
    setCopiado(ok ? que : null);
    if (ok) setTimeout(() => setCopiado(null), 2000);
  };

  return (
    <details className="recibo-costos">
      <summary className="recibo-costos__summary">
        Recibo de inclusión — época {r.epoch} · seq {r.seq} ·{" "}
        {r.merkle_path.length} paso(s) hoja→raíz
      </summary>
      <div className="recibo-costos__cuerpo">
        <dl className="recibo-costos__campos">
          <div className="recibo-costos__campo">
            <dt>event_hash</dt>
            <dd title={r.event_hash}>{r.event_hash.slice(0, 24)}…</dd>
          </div>
          <div className="recibo-costos__campo">
            <dt>epoch_root</dt>
            <dd title={r.epoch_root}>{r.epoch_root.slice(0, 24)}…</dd>
          </div>
          {r.merkle_path.map((p, i) => (
            <div className="recibo-costos__campo" key={`${p.hash}-${i}`}>
              <dt>camino[{i}]</dt>
              <dd>
                lado {p.lado} · {p.hash.slice(0, 24)}…
              </dd>
            </div>
          ))}
        </dl>
        <div className="recibo-costos__acciones">
          <Button
            variant="ghost"
            size="sm"
            onClick={() => {
              void marcar("recibo", reciboCopiable(r));
            }}
          >
            {copiado === "recibo" ? "✓ Copiado" : "Copiar recibo"}
          </Button>
          <Button
            variant="ghost"
            size="sm"
            onClick={() => {
              void marcar("evento", eventoCopiable(escena));
            }}
          >
            {copiado === "evento" ? "✓ Copiado" : "Copiar evento JSON"}
          </Button>
          <span className="recibo-costos__nota">
            verificar_recibo.py recibo.json --evento evento.json
          </span>
        </div>
      </div>
    </details>
  );
}
