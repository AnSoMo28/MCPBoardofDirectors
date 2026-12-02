// ═══════════════════════════════════════════════════════════════
// src/features/trust/components/SkillsAtestadas.tsx
// Fase 2.1 — Q-FE-01 · Las skills del club, atestadas (ADR-0024)
//
// «¿Qué sabía hacer el sistema cuando arrancó?» — la respuesta de
// 6.6 en pantalla: N procedimientos operativos con índice-ley y sha.
// Si el índice tiene fallos (skill mutada/ausente/huérfana), se
// nombran — el panel no esconde la línea de falla del conocimiento.
// ═══════════════════════════════════════════════════════════════

import { shaCorto } from "../lib/panel";
import type { SkillsConfianza } from "../types";
import "./SkillsAtestadas.css";

interface Props {
  skills: SkillsConfianza;
}

export function SkillsAtestadas({ skills }: Props) {
  return (
    <section
      className="trust-seccion"
      aria-labelledby="skills-atestadas-titulo"
      data-testid="skills-atestadas"
    >
      <h3 id="skills-atestadas-titulo" className="trust-seccion__titulo">
        Conocimiento operativo atestado
      </h3>
      <p className="trust-skills__resumen">
        {skills.verificadas} procedimientos operativos verificados contra el
        índice-ley (v{skills.version}) — el sha del índice sella qué sabía
        hacer el sistema al arranque.
      </p>
      {skills.permitido ? (
        <p className="trust-skills__estado trust-skills__estado--verde">
          Índice VERDE — cada skill calza con su hash declarado
        </p>
      ) : (
        <ul className="trust-skills__fallos" role="list">
          {skills.fallos.map((f) => (
            <li key={`${f.skill}-${f.campo}`} className="trust-skills__fallo">
              {f.skill} · {f.campo}: {f.detalle}
            </li>
          ))}
        </ul>
      )}
      <code className="trust-skills__sha" title={skills.indice_sha256}>
        índice {shaCorto(skills.indice_sha256)}
      </code>
    </section>
  );
}
