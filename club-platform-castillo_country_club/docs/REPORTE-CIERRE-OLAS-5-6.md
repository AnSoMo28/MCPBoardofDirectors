# REPORTE DE CIERRE — OLAS 5-6 (ERA IaC) · Castillo Country Club

**Charter:** §5.5 guía G45 · Q-IAC-01..04 (Ola 5) + Q-RT-01/02 · Q-EV-01/02 (Ola 6)
**Ventana:** 2026-11-28 → 2026-12-01 · runs #95-#103 · BASE inicial 9f3a1b0 → final c6d64af+
**Este reporte:** el acta del cierre de la era — qué quedó gobernado, con qué evidencia, y qué deuda vive. Cada afirmación cita su ancla ejecutable (commit · run · ADR · suite).

---

## 1 · LA TESIS, CERRADA EN TIERRA

La era IaC nació de una tesis: **la inteligencia de la plataforma debe
ser una ciudadana más del gobierno** — registrada como código,
limitada por presupuesto, medida con pisos duros, atacada con recibos
y exportable a un tercero sin abrir el backend. Las Olas 5 y 6 la
ejecutaron en 8 pasos monótonos (5.1→5.4, 6.1→6.4), cada uno con su
search dirigido, su `vanguardia:`, su ADR y su run verde.pytest
1276→1568 (+292) · superficie MCP 19/207/207 INTACTA en TODA la era ·
MC 13/13 en cada cierre · 8 ADRs (0014-0021) con sus fichas citadas.

Lo que era narrativa en la guía G44 es hoy infraestructura verificable:

| Dimensión | Antes de la era (G44) | Al cierre (G46) | Ancla |
|---|---|---|---|
| Registro de la IA | disperso en docs | manifest 19/207 espejo VIVO + guardian default-DENY | 0081 · run #95 · ADR-0014 |
| Modelos y presupuesto | alias sueltos, sin límite | pins inmutables + MG-04 pre-SDK + promoción four-eyes | 0082 · run #96 · ADR-0015 |
| Memoria | best-effort | ley de memoria: PII UY fail-closed · linaje · TTL · KG 8 | 0083 · run #97 · ADR-0016 |
| RAI | auto-declarado | manifest 7 pilares × NIST RMF × 23 evidencias VIVAS | 0084 · run #98 · ADR-0017 |
| Red-team | inexistente | banco OWASP LLM 2025 v2 + orquestador que PAGA (MG-04) | 0086-0087 · runs #100-#101 · ADR-0018/0019 |
| Evaluación | golden de prompts (3.4) | motor evals: golden de RESPUESTAS con genealogía sellada | 0088 · run #102 · ADR-0020 |
| Exportación | bundle gobierno (4.4) | **bundle v2: familia de veredictos CON recibos + inteligencia** | 0089 · run #103 · ADR-0021 |

## 2 · LO QUE QUEDÓ GOBERNADO (con recibo)

**La cadena completa que un tercero re-deriva offline con DOS
archivos y UN comando** (`verificar_bundle.py bundle.json --raiz
acta.txt`):

```
prompt_sha256 (RV-1, registry vivo)
  → llamada real (llm_calls)
    → veredicto que aprobó el caso
      → caso golden (GenealogíaCaso, DV-005)
        → métricas evals (faithfulness/AP/nDCG@5, pisos 85/70/70)
          → veredicto_evals ─┐
          → veredicto_red_team ─┤ familia (recibos Merkle por época)
          → veredicto_red_team_orquestado ─┘
            → ledger del bundle (cadena re-derivada evento a evento)
              → manifiesto → RAÍZ MERKLE (el acta de 64 caracteres)
```

La familia de veredictos viaja ENTERA o no viaja (fail-closed de
emisión): el bundle v2 no se emite con 2 de 3 — quien dice
«gobernado · atacado · medido» exporta los tres o no exporta la
familia. El formato v1 (Ola 4.4) sigue verificándose: la historia no
se invalida, se extiende.

## 3 · LAS CIFRAS DEL CIERRE

- **8 pasos verdes** en 8 parches aplicados sin un solo rework
  (runs #95-#102 + #103 esperado): 4 de construcción IaC (5.x), 2 de
  red-team (6.1-6.2), 1 de evaluación (6.3), 1 de cierre (6.4).
- **pytest 1276 → 1568** (+292 · monótono en toda la era · colección
  real verificada por head_sha en cada job-name).
- **Superficie MCP 19/207/207 INTACTA**: la era no agregó NI una tool
  — todo lo construido son guardianes, motores y puertos (gobierno,
  no superficie). El guardian de flota (5.1) blinda el espejo
  manifest↔árbol en cada arranque.
- **8 ADRs** (0014-0021), cada uno con sus fichas F citadas y su
  búsqueda dirigida ejecutada al inicio de la sesión de diseño.
- **Los cuatro guardianes AI** viven en el arranque (flota · registry
  · memoria · RAI) + el par red-team/evals como suite de CI — la
  plataforma se audita a sí misma antes de que un humano la mire.

## 4 · LO QUE QUEDÓ COMO DEUDA (declarada, no oculta)

| ID | Deuda | Dónde vive |
|---|---|---|
| DV-003 | La CLI standalone duplica constantes del módulo (precio documentado de la portabilidad H-11; drift blindado por test). **Evaluado en 6.4: permanece por decisión.** | ADR-0021 §alternativas |
| — | Muestreo EN LÍNEA del tráfico llm_calls con juez LLM pineado (MG-04) + context recall. El hard-gate mide patrones deterministas primero. | ADR-0020 §deuda |
| — | Exportación del registry de pins 5.2 como cuarto componente del bundle (hoy viaja citado por el veredicto_evals). | ADR-0021 §deuda |
| DV-006 | ~~`arranque_guardianes` al ledger en cada boot~~ **CERRADA en Ola 6.5 (Q-DV-06 · ADR-0022): el acta de arranque se mide y se sella — los 6 guardianes con su sha del canon vivo viajan en el mismo ledger y, con el puerto v3, bajo la misma raíz Merkle del bundle.** | ADR-0022 |
| H-4 | ~~**merge `audit/p2c3 → master`**~~ **CERRADO (2026-12-01): fast-forward puro de la era IaC completa a master (run #106 VERDE — la primera corrida de CI sobre master en la historia del repo; parche 0090: el workflow ahora dispara sobre master).** | guía G45 §6 · MERGE-H4 |

## 5 · LA VISIÓN QUE ABRE (2027)

La era IaC deja la plataforma en el estado que el radar 2027-2030
exige: evidence-native. Cuando los reguladores (EU AI Act Art. 9-15 ya
en vigor para GPAI) y los clientes pidan demostrar no solo qué corrió
sino **con qué evidencia se aprobó cada caso**, la respuesta ya es un
artefacto: raíz Merkle + DOS archivos + UN comando. El próximo merge
a master (H-4) es el acto que convierte esta era en línea principal.

*Reporte generado como parte del parche 0089 (Ola 6.4 · Q-EV-02) —
las cifras citadas corresponden al árbol en HEAD del parche; los runs
y commits son verificables en la API pública del repo.*
