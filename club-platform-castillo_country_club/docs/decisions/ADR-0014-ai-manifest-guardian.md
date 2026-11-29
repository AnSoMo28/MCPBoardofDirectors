# ADR-0014 · Registro de agentes como artefacto ejecutable de gobierno (`ai/manifest.py` + `ai/guardian.py`)

- **Estado:** propuesto (Ola 5.1 · Q-IAC-01 · charter G44 §5.5)
- **Fecha:** 2026-11-29
- **Contexto:** Ola 4 dejó en tierra ledger doble sellado, motor de políticas default-DENY con economía, four-eyes y puerto de evidencia. La tesis IaC de las Olas 5-6 aplica la misma ley a la inteligencia: cada agente registrado, restringido, medido y demostrable.
- **Decisión:** ver abajo.
- **Fuentes (fichas del corpus S44, regla #1):** F01 · F08 · F09 · F28 · F30 · F35 · F43.

## Contexto

El sistema tiene 19 agentes MCP con 207 tools bajo RBAC, pero la "identidad" de un agente vive dispersa: la lista está en `_AGENT_MODULES` (bootstrap.py), los metadatos en cada clase (docstring, `agent_name`, `description`), los permisos en `auth/rbac`, los prompts versionados en `ai/prompt_registry.py` y nada amarra todo eso en un artefacto declarativo versionado. Un auditor externo no puede responder hoy: ¿qué agente usa qué modelo con qué prompts y qué presupuesto, sin leer el código?

Además, la adición de un agente es hoy un acto invisible al gobierno: el ledger de Ola 4 registra acciones privilegiadas del runtime, no la composición de la flota. El charter 5.1 exige cerrar ambos: **el registro declarativo de los 19 agentes como artefacto versionado y el guardian que lo aplica en runtime con default-DENY.**

## Decisión

1. **`ai/manifest.py` — el registro declarativo de la flota.** Un módulo Python (no JSON externo, no TS) con la especificación VIVA de los 19 agentes: nombre canónico, clase, módulo, descripción, dueño, tools declaradas (nombre → nivel de aprobación), modelo/presupuesto cuando consume LLM (6 de 19), prompts consumidos (nombre → versión → sha256 de `prompt_registry`), y `SHA256_MANIFEST` — el sellado del manifest completo como artefacto (canon JSON determinista, misma función que `documento_canon` de la constitución). La fuente de verdad sigue siendo el código; el manifest es su espejo EJECUTABLE y verificable.

2. **Línea de falla individual (el corazón de LEY 12).** El guardian verifica el manifest contra los agentes reales **por agente y por campo**: si alguien edita la entrada de UN agente sin bump de versión del manifest, la validación falla NOMBRANDO ese agente y ese campo — no un "checksum no calza" difuso. El manifest lleva `version: int` y el par (versión, sha256) se recalcula en cada validación; editar cualquier campo sin bump = veredicto DENY con el diff exacto.

3. **`ai/guardian.py` — el punto de aplicación default-DENY.** `verificar_flota(agents, ledger=None)` es la única puerta: instancia la verificación por agente contra el manifest, y para todo agente runtime que NO esté en el manifest el veredicto es DENY (`agente_no_registrado`) — un agente que no está en el manifest NO existe para el gobierno. Cada veredicto (VERDE o DENY) se sella al `LedgerGobierno` existente como evento `veredicto_flota` con `constitucion_sha` de la constitución viva y el `manifest_sha256` — **la flota deja de ser un hecho del código y pasa a ser un hecho del gobierno** (misma API de `politicas.py`: acción → evento → hash). Sin manifest cargado: fail-closed, DENY para todo (la misma ley del motor 4.2: sin constitución, DENY).

4. **Clasificación workflows-vs-agents (F35).** El censo declara, por agente, si consume LLM (`tipo: "agente_llm"`) o es workflow puro de datos (`tipo: "workflow_datos"`). Los 13 workflows no declaran modelo ni prompts (no mienten con campos vacíos); los 6 agentes LLM declaran modelo, prompts y presupuesto con nombres reales del árbol. La taxonomía es la de la ficha Anthropic: los flujos documentales del club son mayoritariamente workflows con gates, y solo los de exploración/inteligencia son agentes de verdad — el manifest lo dice sin anestesia.

5. **Integración sin tocar superficie MCP.** El guardian NO envuelve tools ni añade ninguna: la superficie queda 19/207/207 intacta (invariante de era). La integración es en el punto de composición: `bootstrap.py` llama a `verificar_flota()` después de instanciar la flota y antes de `AgentRegistry`. Un veredicto DENY del guardian NO tumba el arranque en modo dev (warning + evento al ledger), pero el gate de CI (paso 7) hace fallar el pipeline si la flota no valida — la misma doctrina del consistency job: el CI es el copiloto que no firma.

6. **Gate de CI: `tests/unit/ai/test_manifest_flota.py`.** Suite de contrato del manifest+guardian: censo exacto 19, un vector por agente (19 vectores: nombre, clase, módulo, tools, tipo, modelo/presupuesto/prompts si LLM), falla individual nombrada (editar campo → DENY nombrando agente+campo), agente runtime fantasma → DENY, agente del manifest ausente en runtime → fallo nombrado, sellado al ledger con verificación de cadena, fail-closed sin manifest, y determinismo total (misma entrada → mismo sha256, sin reloj ni red).

7. **Dónde viven:** `backend/src/club_mcp/ai/manifest.py` y `backend/src/club_mcp/ai/guardian.py` (módulo `ai/` existente — el del flujo reactivo RV-1, no un registro paralelo nuevo). El ADR rechaza extender `frontend/architecture.manifest.ts`: es el manifest del FRONTEND (componentes/capas UI); la identidad de la flota es asunto del backend que la ejecuta — dos manifest con dueños y ciclos de vida distintos.

## Por qué este diseño (y no otro)

- **Por qué Python declarativo y no JSON:** la constitución (4.2) es JSON porque un tercero la edita y el motor la consume; el manifest de flota lo produce y consume el MISMO paquete — declararlo en Python le da tipos concretos (sombrero ARQUITECTURA: "contratos sin tipos concretos" VETA), import estático en tests sin I/O, y cero rutas de drift. El sha256 del canon JSON lo vuelve portable igual que la constitución cuando 6.4 lo exporte al bundle.
- **Por qué el guardian no envuelve tools:** envolver tools añadiría superficie o latencia al camino crítico; el gateway del gobierno ya existe (motor de políticas 4.2 en acciones privilegiadas). El guardian verifica IDENTIDAD (composición de la flota), el motor verifica ACCIÓN (permiso+economía) — separación de preocupaciones que reutiliza toda la maquinaria de Ola 4 en vez de duplicarla.
- **Por qué el veredicto se sella al ledger existente:** "nadie abre un segundo libro" (invariante de era). El evento `veredicto_flota` reusa `EventoGobierno`/`append` sin tocar la cadena, y hereda gratis recibo Merkle + export al bundle.
- **Por qué falla individual nombrada:** la lección del consistency 13/13 (MC): un gate que dice "algo cambió" obliga al arqueólogo; un gate que dice "el campo `tools` de `finance` cambió de 9 a 10 sin bump" obliga al dueño. La línea de falla individual es la constitución ejecutable (4.2) aplicada al registro: editar sin bump rompe CI, y el CI dice DÓNDE.

## Fuentes citadas (regla #1 — corpus S44)

- **F01 (ADAS, Hu/Lu/Clune ICLR 2025):** agents-as-code con linaje — el agente descrito en código con metadata y métricas es el artefacto registrable que este manifest goberna; el archive con desempeño por iteración es el patrón de registry con evidencia. Limitación aceptada de la ficha: el control del código generado requiere gates ANTES de deploy — exactamente el guardian default-DENY de esta decisión.
- **F08 (MAS Mechanisms survey, 2501.06322):** el agente formalizado a = {m, o, e, x, y} — el manifest declara m (modelo/memoria), o (dominio/owner) y los canales (tools) por agente; canales mal diseñados → single-agent gana: el registro explicita los canales para que el diseño sea auditable.
- **F09 (Vertical Agents, 2501.00881):** el "agente con guardrail classifiers" del RAG Orchestrated es literalmente el patrón ai-guardian — nodo que evalúa el riesgo del orquestador antes de salir; referencia que valida el diseño ya construido y ahora formalizado.
- **F28 (Pi harness, badlogic):** "un harness que puedes reescribir le gana a uno que llega terminado" — el manifest ES la reescritura controlada: la flota como especificación que el dueño posee, no una caja negra del framework. Extensiones in-process = guardians in-process sin servicio aparte.
- **F30 (OSS AI Company):** la aritmética 0,9⁵ ≈ 59% — cada handoff no verificado multiplica el error; "la frontera agente→agente ES frontera de API". El manifest exige el contrato por agente (goal/tools/definition-of-done = la entrada del censo) y el guardian es el verifier en la frontera de composición.
- **F35 (Anthropic, Building Effective Agents):** workflows vs agents — LA primera pregunta del censo (13 workflows de datos, 6 agentes LLM); "lo más simple que funcione" como política declarada; el guardrail como llamada separada (patrón parallelization-sectioning) aplicado en el punto de composición.
- **F43 (ReAct, 2210.10406):** el bucle pensar→actuar→observar es el contrato de los 6 agentes LLM; el manifest declara los prompts (con sha256) porque la traza de razonamiento es parte de la identidad auditable del agente — "el agente CONSULTA en vez de recordar".

## Consecuencias

- **Positivas:** la flota pasa a ser artefacto versionado con sellado sha256; agregar/quitar/editar un agente sin bump rompe CI nombrando el diff; todo cambio de flota queda como evento del gobierno (recibo Merkle gratis); el censo workflows/agents de F35 queda formalizado; 6.4 exporta el manifest al bundle de evidencia ya diseñado.
- **Negativas aceptadas:** el manifest es espejo verificado del código, no fuente generadora — si alguien añade un agente DEBE registrarlo (eso es exactamente el default-DENY trabajando); mantenimiento de un archivo más (coste menor: la suite de 19 vectores dice exactamente qué fila editar).
- **Riesgos y mitigación:** drift manifest↔código — mitigado por la validación por campo con nombre + gate de CI; arranque dev bloqueado — mitigado por warning+evento en dev y fail en CI (la misma doctrina del consistency job).

## Invariantes que este paso sostiene (charter §5.5)

pytest monótono 1276+N · superficie MCP 19/207/207 intacta · determinismo total sin red ni reloj real (reloj inyectado como el ledger) · default-DENY heredado del motor 4.2 · sin PII en el manifest ni en eventos (nombres canónicos y hashes, nada de datos de socios) · todo evento al ledger existente · push solo tras MC 13/13 + auditoría H-10.

---

*vanguardia: el manifest ejecutable con línea de falla individual por agente y veredicto de flota sellado al ledger de gobierno — el registro de agentes no es un archivo: es un evento del gobierno (la constitución ejecutable de Ola 4 aplicada al registro de inteligencia).*
