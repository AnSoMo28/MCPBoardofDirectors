// ═══════════════════════════════════════════════════════════════
// src/features/trust/pruebas/components/TablaAsr.tsx
// Fase 2.2 — Q-FE-02 · La tabla ASR por vector (ADR-0025)
//
// F19/IPI: el ASR POR VECTOR es la métrica primera — nunca la media
// (F20). Fila por vector OWASP con su Fraction legible; el umbral
// del banco es 0 (mide fronteras-patrón): 0% = resistido. La tabla
// es <table> real: screen readers la recorren fila por fila.
// ═══════════════════════════════════════════════════════════════

import { filasAsr } from "../lib/pruebas";
import "./TablaAsr.css";

interface Props {
  asr: Record<string, string>;
  caption: string;
}

export function TablaAsr({ asr, caption }: Props) {
  const filas = filasAsr(asr);
  return (
    <table className="tabla-asr">
      <caption className="tabla-asr__caption">{caption}</caption>
      <thead>
        <tr>
          <th scope="col">Vector OWASP</th>
          <th scope="col">ASR</th>
          <th scope="col">Umbral</th>
        </tr>
      </thead>
      <tbody>
        {filas.map((f) => (
          <tr key={f.vector} className={f.asr === "0%" ? "tabla-asr__fila--resistido" : "tabla-asr__fila--hit"}>
            <th scope="row">{f.vector}</th>
            <td className="tabla-asr__asr">{f.asr}</td>
            <td className="tabla-asr__umbral">0%</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
