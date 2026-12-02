// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/components/ReciboMerkle.tsx
// Fase 2.2 — Q-FE-02 · EL RECIBO EXPANDIBLE (ADR-0025) — el elemento
// único del paso: cada número de la pantalla viaja sellado y su
// inclusión Merkle se EXPANDE en el click (details/summary nativo =
// a11y por defecto): época · camino hoja→raíz · raíz de época · el
// evento JSON. Los botones copian recibo+evento para que el tercero
// corra `verificar_recibo.py` offline — la pantalla no pide
// confianza: entrega el artefacto para verificarla.
// ═══════════════════════════════════════════════════════════════

import { useState } from "react";

import { Button } from "@/shared/components/ui/Button";

import { eventoCopiable, reciboCopiable } from "../lib/pruebas";
import type { VeredictoFamiliaUI } from "../types";
import "./ReciboMerkle.css";

interface Props {
  veredicto: VeredictoFamiliaUI;
}

async function copiar(texto: string): Promise<boolean> {
  try {
    await navigator.clipboard.writeText(texto);
    return true;
  } catch {
    return false; // clipboard puede no estar disponible (http local)
  }
}

export function ReciboMerkle({ veredicto }: Props) {
  const [copiado, setCopiado] = useState<string | null>(null);
  const r = veredicto.recibo;

  if (!r) {
    return (
      <p className="recibo-merkle recibo-merkle--abierto">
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
    <details className="recibo-merkle">
      <summary className="recibo-merkle__summary">
        Recibo de inclusión — época {r.epoch} · seq {r.seq} ·{" "}
        {r.merkle_path.length} paso(s) hoja→raíz
      </summary>
      <div className="recibo-merkle__cuerpo">
        <dl className="recibo-merkle__campos">
          <div className="recibo-merkle__campo">
            <dt>event_hash</dt>
            <dd title={r.event_hash}>{r.event_hash.slice(0, 24)}…</dd>
          </div>
          <div className="recibo-merkle__campo">
            <dt>epoch_root</dt>
            <dd title={r.epoch_root}>{r.epoch_root.slice(0, 24)}…</dd>
          </div>
          {r.merkle_path.map((p, i) => (
            <div className="recibo-merkle__campo" key={`${p.hash}-${i}`}>
              <dt>camino[{i}]</dt>
              <dd>
                lado {p.lado} · {p.hash.slice(0, 24)}…
              </dd>
            </div>
          ))}
        </dl>
        <div className="recibo-merkle__acciones">
          <Button
            variant="ghost"
            size="sm"
            onClick={() => {
              void marcar("recibo", reciboCopiable(veredicto));
            }}
          >
            {copiado === "recibo" ? "✓ Copiado" : "Copiar recibo"}
          </Button>
          <Button
            variant="ghost"
            size="sm"
            onClick={() => {
              void marcar("evento", eventoCopiable(veredicto));
            }}
          >
            {copiado === "evento" ? "✓ Copiado" : "Copiar evento JSON"}
          </Button>
          <span className="recibo-merkle__nota">
            verificar_recibo.py recibo.json --evento evento.json
          </span>
        </div>
      </div>
    </details>
  );
}
