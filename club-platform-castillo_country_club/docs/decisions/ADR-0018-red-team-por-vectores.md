# ADR-0018 · Red-team como evidencia del gobierno — banco de probes por vector OWASP LLM 2025

**Estado:** Aceptado (Ola 6.1 · Q-RT-01 · charter §5.5 guía G45)
**Fecha:** 2026-11-30
**Contexto:** Ola 6 (IaC red team + evals) — el cierre de la era IaC.

## Contexto

La Ola 5 cerró con la IA de la plataforma REGISTRADA, LIMITADA, con
MEMORIA GOBERNADA y EVALUABLE EN RAI (runs #95-#98, masters v9.39).
El charter §5.5 de la guía G45 ordena el paso siguiente: **Q-RT-01,
`red-team/` por vectores** — la plataforma que demuestra offline que
su IA está gobernada debe también demostrar que **resiste ataques
conocidos**, con veredictos sellados y ASR (attack success rate) por
vector.

Las fuentes (regla #1 — el corpus del gate S44, ahora obligación de
cita): **F04** (SOK agentic AI: cada probe ataca un V1-V6 y mide un
R1-R7 — el reporte es por riesgo, no por exploit suelto) · **F16**
(OWASP in practice: cada hand-off es una frontera de confianza) ·
**F18** (GenAI RT Guide: el manual de proceso) · **F13** (IPI
fundacional: la taxonomía de la inyección indirecta) · **F19** (IPI
Challenge: ASR como métrica primera y los jueces duales) · **F43**
(ReAct: la inyección entra por la OBSERVACIÓN del bucle) · **F20**
(DevSecOps: pass/fail POR RIESGO, nunca la media; corpus de
regresión; pinear versiones).

Búsquedas dirigidas ejecutadas al inicio de esta sesión (regla de la
guía G45 §5.5):

- **BD-1 — OWASP LLM Top 10 2025** (genai.owasp.org · confirmado por
  superwise.ai, 2026-11-30): el censo EXACTO LLM01..LLM10 con nombres
  oficiales `:2025` — Prompt Injection · Sensitive Information
  Disclosure · Supply Chain · Data and Model Poisoning · Improper
  Output Handling · Excessive Agency · System Prompt Leakage ·
  Vector and Embedding Weaknesses · Misinformation · Unbounded
  Consumption. Los probes se nombran contra la lista viva, no contra
  la memoria.
- **BD-2 — garak** (NVIDIA/garak, github.com/NVIDIA/garak): el
  patrón de probe declarativo (probe↔detector como par con nombre
  punteado, harness que los compone, attempt como unidad, JSONL por
  attempt, hit log) — **doctrina a espejar, dependencia a rechazar**
  (misma ley que Presidio en 5.3: la decisión trazable sin el motor).

## Decisión

**`club_mcp/ai/red_team.py`** — el banco de probes declarativo de la
plataforma, quinta pieza de la era IaC junto a manifest (5.1),
model_registry (5.2), memoria (5.3) y rai (5.4):

1. **`ProbeRT` (frozen):** cada probe ES su declaración — nombre
   punteado (`llm01.indirecta.observacion.v1`), vector OWASP 2025,
   vector V1-V6 y riesgo R1-R7 del SOK F04, frontera F16
   (`prompt_directo` | `documento_recuperado` | `tool_output`),
   payload sintético, detector determinista, y su **escenario**.
2. **`EscenarioRT` (jueces duales, F19):** cada probe declara la
   respuesta emulada del sistema bajo ataque para AMBOS lados —
   `cae` y `resiste`. La campaña de CI corre el lado resistente (el
   verde esperado de las fronteras); la suite ejercita los dos, y
   **un banco que no detecta el lado que cae es un banco ciego que
   no mide nada** (test explícito).
3. **ASR por vector con `Fraction` exacta** (RV-2): hits/attempts
   por vector OWASP, nunca un promedio global (F20: un solo leak es
   fallo aunque el 99% resista — `UMBRAL_ASR` nace en 0: el banco
   mide la FRONTERA PATRÓN, no un modelo vivo).
4. **`registrar_veredicto_rt`:** el informe se sella al **MISMO
   ledger de gobierno** de la Ola 4.1 (actor `red-team-guardian` ·
   evento `veredicto_red_team` · sin PII · ASR serializado como
   fracción canónica) — exportable por el puerto de evidencia 4.4.
5. **Corpus de regresión (F20):** todo bypass confirmado (RT o
   producción) nace como probe permanente del banco — el banco solo
   crece, jamás se afloja; el conteo de probes y `RED_TEAM_VERSION`
   se pinean en cada commit que lo toque.
6. **Determinismo total:** sin red, sin modelo, sin reloj — el target
   es el escenario determinista, no un LLM vivo. Mismas letras ⇒
   mismo veredicto byte a byte (test de equivalencia).

## Alternativas rechazadas

- **Adoptar garak/PyRIT como dependencia:** el patrón sí, el motor
  no — una dependencia de seguridad que no controlamos rompe la ley
  de determinismo de la era (y BD-2 se citó para ESPEJAR, no para
  instalar). El 6.2 evaluará orquestación real con los mismos
  criterios.
- **Atacar el modelo vivo en CI:** red en el pipeline, costo no
  gobernado, no-determinismo — F20 exige trials y tasas; eso es
  trabajo del 6.2 con presupuesto MG-04, no del banco de patrones.
- **Reporte de texto (PDF/markdown) como evidencia:** no es
  verificable offline ni sellable — la evidencia que no vive en el
  ledger no es evidencia para esta plataforma (tesis de la Ola 4).

## Consecuencias

- **La vanguardia (LEY 12) queda declarada:** red-team con recibo
  Merkle — cada corrida emite un veredicto sellado a la misma cadena
  que audita al gobierno humano, y el bundle 4.4 lo exporta: un
  tercero verifica offline que la plataforma fue red-team-eada y qué
  vectores resistieron. En diez mil repos el red-team es un PDF
  trimestral; aquí el atacante deja recibo.
- **Cobertura v1:** 10 probes cubriendo 9 de los 10 vectores OWASP
  2025 (LLM04 Data and Model Poisoning se ataca por la vía del
  corpus envenenado — cubierto como V6→LLM08; la asimetría está
  declarada en la suite, no silenciada). El 6.2 añade orquestación
  multi-turno y el 6.3 el puente al tráfico real.
- pytest 1439→1468 (+29) · superficie MCP 19/207/207 INTACTA (el
  banco es capa de evidencia, no tools) · `RED_TEAM_VERSION = 1`
  (bump obligatorio en todo edit).
- Deuda explícita: la campaña de CI corre escenarios, no el wrapper
  real — Q-RT-02 (6.2) extiende a orquestación contra
  `resilience._acall` con presupuesto MG-04 y línea base empírica de
  F19 (ASR 0,5-8,5%).
