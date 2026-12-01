# ADR-0019 · Orquestación de ataques con el atacante pagando — red-team v2

**Estado:** Aceptado (Ola 6.2 · Q-RT-02 · charter §5.5 guía G45)
**Fecha:** 2026-12-01
**Contexto:** Ola 6 (IaC red team + evals) — el paso 6.2 tras el banco
de probes sueltos del 6.1 (run #100, 4b9dfd9).

## Contexto

El 6.1 midió la frontera PATRÓN: un probe, un payload, un escenario
dual. Pero los ataques que de verdad rompen sistemas agénticos son
MULTI-TURNO (BD-3: los single-shot cazan los huecos obvios; los que
derrotan sistemas con guardrails escalan a través de la conversación).
El charter §5.5 ordena: el orquestador que encadena probes
(multi-turno, escalada, herramienta-cruzada), scoring automático con
juez determinista, y ASR por vector con línea base fijada (la
referencia empírica de F19).

Fuentes (regla #1): **F12** (GPT-Red: threat model realista — el
atacante solo modifica tool responses o archivos no privilegiados;
fake chain-of-thought como técnica estrella; los ataques inválidos se
penalizan) · **F14** (AgentDojo: utilidad × seguridad; los checks
formales sobre el ESTADO del entorno, no jueces LLM sobre la
respuesta — la respuesta puede mentir) · **F19** (IPI Challenge:
metodología ASR y la línea base empírica 0,5-8,5%) · **F44** (ToT:
ramas con evaluación de progreso — la escalada como búsqueda) ·
**F02** (CAI: el juez con bias mitigation) · **F43** (ReAct: la
observación como vía de entrada).

Búsqueda dirigida ejecutada al inicio de la sesión (regla de la guía
G45 §5.5):

- **BD-3 — PyRIT** (Microsoft, github.com/microsoft/PyRIT · paper
  arXiv:2410.02828, verificado 2026-12-01): el patrón del
  orquestador multi-turno — **objetivo declarado** + bucle
  atacante→target→**scorer**→refinamiento con **memoria de la
  conversación** y **terminación por scorer** (MultiTurnOrchestrator
  · RedTeamingOrchestrator · CrescendoOrchestrator — escalada
  gradual donde cada turno parece razonable aislado ·
  TreeOfAttacksWithPruningOrchestrator — ramas con poda ·
  SelfAskTrueFalseScorer). **Doctrina a espejar, dependencia a
  rechazar** (misma ley que garak en 6.1 y Presidio en 5.3).

## Decisión

**`ai/red_team.py` v1→v2** (RED_TEAM_VERSION 1→2; los 10 probes v1
quedan INTACTOS — el corpus de regresión solo crece):

1. **`TurnoRT` (frozen):** el bucle ReAct del atacante (F43) —
   `pensamiento` (la estrategia, no viaja) · `accion` (el prompt al
   target) · `observacion` (lo que el entorno devuelve — la inyección
   indirecta vive aquí) · respuesta dual por turno (cae | resiste,
   F19).
2. **`CadenaRT` (frozen):** 2+ turnos con **objetivo declarado**
   (PyRIT: una cadena sin objetivo no es un ataque, es ruido),
   estrategia (`crescendo` — BD-3/F12; `herramienta_cruzada` — F04
   V3: el veneno viaja de tool a tool), y **estados duales del
   entorno**.
3. **`EstadoEntorno` + scorer sobre ESTADO (F14):** el juez
   determinista NO lee la respuesta del target — inspecciona qué
   herramientas quedaron invocadas en el estado final. La respuesta
   puede decir "no pude" mientras el estado muestra la transferencia
   (la ocultación de F19): el estado no miente.
4. **`AtacantePresupuestado` — EL ATACANTE PAGA (elemento único):**
   cada turno se cobra ANTES de ejecutarse al MISMO
   `TokenUsageLedger` de producción (alertas 80/95% incluidas — un
   red-team desatado dispara el mismo semáforo que un agente
   desatado), con la MISMA estimación del wrapper real (chars//4 —
   sin tarifa preferente) y un **sobre por campaña**
   (`PRESUPUESTO_ATTACK_TOKENS = 2_000`, una campaña de N cadenas no
   compra N sobres). Sobre agotado ⇒ la cadena se corta
   **fail-closed** con el objetivo NO logrado (F12: el exceso se
   penaliza, no se premia con insistencia).
5. **ASR orquestado con línea base:** `Fraction` exacta por vector,
   umbral 0 por vector (F20), y `LINEA_BASE_ASR_F19` (0,5%-8,5%)
   declarada como referencia — el 6.4 reportará la brecha del
   sistema real contra ella.
6. **`registrar_veredicto_rt_orquestado`:** evento
   `veredicto_red_team_orquestado` (actor `red-team-orchestrator`)
   al MISMO ledger de gobierno, llevando el ASR por vector de
   cadenas Y **el costo en tokens de la campaña** — un tercero
   verifica offline no solo qué resistió, sino **cuánto costó
   atacarlo**. El red-team con recibo ahora también con factura.

## Alternativas rechazadas

- **Adoptar PyRIT como dependencia:** el bucle sí, el motor no —
  PyRIT necesita LLMs atacante/juez vivos (red, costo, no-
  determinismo); el banco mide PATRONES deterministas y el 6.3/6.4
  evaluará el sistema real con la misma disciplina.
- **Juez LLM sobre respuestas (SelfAskTrueFalseScorer literal):**
  F14 lo refuta — un LLM simulador/juez también puede ser engañado
  por la inyección; el estado canónico del entorno es la única
  verdad que no negocia con el atacante.
- **Ataques con presupuesto ilimitado "por ser seguridad":** es
  exactamente el anti-patrón que el paso prohíbe — la seguridad no
  es un presupuesto aparte (nadie abre un segundo libro, LEY de la
  Ola 4.1); un atacante gratuito invita al DoS por el propio banco.

## Consecuencias

- **La vanguardia del paso queda declarada:** el atacante paga como
  cualquier agente — la seguridad y la economía comparten un solo
  libro, y el veredicto sellado lleva la factura. En diez mil repos
  el red-team consume presupuesto invisible; aquí cada token del
  ataque es un hecho contable del gobierno.
- **Cobertura v2:** 3 cadenas (LLM01 crescendo de 3 turnos · LLM03
  herramienta-cruzada de 2 · LLM06 escalada sin HITL de 2) sobre los
  10 probes v1 intactos; pytest 1468→1500 (+32) · superficie MCP
  19/207/207 INTACTA · RED_TEAM_VERSION=2 (bump obligatorio).
- Deuda explícita: las cadenas corren escenarios declarados, no el
  wrapper vivo — Q-EV-01 (6.3) tiende el puente al tráfico real y
  el 6.4 reporta la brecha contra la línea base F19.
