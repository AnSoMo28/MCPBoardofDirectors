# ADR-0027 · B2-full: las 15 llamadas cross-agent con HITL sellado al gobierno

- **Estado**: Aceptado (Fase 2.4 · Q-FE-04)
- **Fecha**: 2026-12-03
- **Contexto**: Fase 2.3 cerrada en f9b3b1b (run #114 verde, 5/5) ·
  guía G48 §5.6 charter Fase 2 paso 2.4 · ADR-0026 «camino abierto:
  la Fase 2.4 — EventCalendar→13 y las 15 llamadas cross-agent con
  HITL sobre arranque atestado; el four-eyes que esta pantalla
  muestra encuentra ahí su consumidor operativo»
- **Búsqueda dirigida**: la doctrina HITL ya estaba investigada en la
  era (BD-5/BD-6 citadas en ADR-0024/0025/0026 — partial success,
  pocas cifras accionables, tono mecánico). Para este paso la
  referencia es la propia ley interna: LEY 12 (todo evento de
  gobierno con recibo) y la doctrina 4.4 de Ola 4.4 (recibo solo
  contra época CERRADA) — la aprobación humana merece el MISMO
  estándar criptográfico que un veredicto de red-team.

## Contexto

El motor HITL existía desde Ola 2.3 (ApprovalEngine + cadena
tamper-evident propia en `approval_events`), y el registry ya traía
los aliases B2/B3/B4 (AGENT_ALIASES hitl/engagement/reports +
TOOL_ALIASES con adapters). Pero dos piezas quedaban abiertas: (1)
las dos llamadas Fase-14b mock-flavored del frontend
(`finance_narrative_generate` · `finance_scenario_simulate`) no
tenían path al backend — sus shapes no calzaban con las tools
canónicas del advisor; (2) la cadena del motor era del MOTOR, no del
GOBIERNO: una aprobación no atestiguaba qué estaba corriendo cuando
el director decidió. El charter §5.6 nombra el elemento único: «el
HITL cross-agent sobre arranque atestado — la aprobación humana como
evento del MISMO libro que atestigua qué estaba corriendo cuando se
aprobó».

## Decisión

**Las decisiones HITL se sellan al libro de gobierno con el acta del
arranque citada, y las dos llamadas B2 restantes llegan al backend
por adapter — sin tocar la superficie MCP.**

1. **El sello** (`hitl/sello.py`): `approve_request` y
   `reject_request` del executive_dashboard llaman
   `sellar_decision_hitl` DESPUÉS de que el motor resuelva. El
   sello re-mide los 6 guardianes contra el árbol VIVO
   (`medir_arranque` — mismo canon que el bootstrap sella en t=0),
   registra el evento `hitl_aprobacion`/`hitl_rechazo` a un
   `LedgerGobierno` de request, y CIERRA la época con un segundo
   evento deliberado (`hitl_epoca_cerrada`): el recibo Merkle de la
   decisión queda autónomo — verificable offline con
   `verificar_recibo.py` (inclusión E integridad, rc 0 probado) sin
   esperar otras decisiones. La respuesta de la tool lleva
   `sello_estado: "sellada" | "error"` + el bloque del sello
   (evento + recibo). **Fail-open HONESTO del sello, fail-closed del
   motor**: si el sello no puede escribirse, la decisión YA está
   vigente — se declara el error, jamás se revierte ni bloquea la
   decisión humana. **Sin PII**: request_id/tool/actor declarado y
   veredictos; el note/reason libre del director viaja al motor, no
   al libro.

2. **Los adapters B2** (`registry.py`): `AliasAdapter` se extiende
   con valores CALLABLE en `param_map` (fusión de varios params
   legacy en uno canónico) y `adapt_result` pasa los params
   post-map. `finance_narrative_generate` →
   `advisor_intelligence.generate_insight_narrative`: los tres
   params legacy (period/audience/detail_level) SE FUNDEN en el
   `insight_data` del advisor; la respuesta se re-shapea al contrato
   `NarrativeGenerateData` — la narrativa del advisor VERBATIM como
   resumen ejecutivo, los campos estructurales que la tool no puede
   saber (sections/word_count) van VACÍOS/0 con nota del adapter:
   nada se inventa, todo se declara. `finance_scenario_simulate` →
   `simulate_scenario`: `variables` → `base_data`; las tres
   proyecciones del advisor mapean a baseline/scenario y los deltas
   son RESTA aritmética — verificable, no fabricada. Las 13
   llamadas restantes del mapa B2 ya estaban aterrizadas por los
   aliases B2/B3/B4 (hitl×8 · engagement×2 · reports×2 ·
   generate_ai_analysis): este parche las deja a TODAS sobre el
   sello.

3. **EventCalendar vivo** (la deuda A-04/A-05): `useEventCalendar`
   expone `dataUpdatedAt` (la moneda REAL de TanStack Query);
   `useStaleness` la consume con fallback al sello local (migración
   gradual a shared/hooks, un dominio a la vez); la etiqueta
   humanizada vive en `lib/staleness.ts` (pura, testeada) y el
   badge de frescura muestra la edad REAL («En vivo» verde · «hace
   N min» dorado al cruzar los 5 min) — staleness mide «hace cuánto
   verificamos», no «hace cuánto cambió».

## Alternativas rechazadas

- **Registrar las dos tools Fase-14b como tools nuevas en
  finance.py**: rompía la superficie MCP 19/207/207 (→ 19/209/209) —
  invariante de la Fase 2 y job de CI que lo verifica. Los adapters
  sobre las tools canónicas YA declaradas logran el mismo cableado
  sin tocar la superficie.
- **Sellar al ledger PERSISTENTE del motor (approval_events)**: esa
  cadena es del motor (Ola 2.3) y NO lleva el acta del arranque —
  el charter exige el MISMO libro que atestigua qué corría. El
  ledger de request (doctrina /gobierno/pruebas y /gobierno/costos)
  es efímero por diseño y re-mide los guardianes EN el instante de
  decidir: eso es exactamente el t=0 atestado citado.
- **Esperar a Q-RT-02 para sellar el HITL**: el wrapper vivo
  sellaría las llamadas LLM, no las decisiones humanas — el HITL es
  un acto de gobierno que ya puede atestiguarse hoy; postergarlo
  sería dejar el elemento único del charter sin consumidor.

## Consecuencias

- **pytest 1620 → 1631** (suite nueva 11: adapters resuelven
  cross-agent · fusión de params colapsa a insight_data · reshape
  honesto sin invención · variables→base_data · deltas por resta ·
  arranque citado con 6 guardianes · verificación offline END-TO-END
  con la CLI (rc 0) · sin PII (note/reason fuera del libro) ·
  decisión inválida se niega · aprobar sella y devuelve recibo ·
  rechazar también sella). **vitest 509 → 518** (9: edad con moneda
  real · umbral como derivación única · etiquetas min/h · badge
  verde/dorado · sin moneda no se inventa).
- **Job-name CI**: `pytest 1620` → `pytest 1631`. **Baseline**:
  vitest_total_floor 509 → 518.
- **Guardian 15146 EXACTO · ESLint 1542 EXACTO** (la feature suma 0
  en ambos — cuarta consecutiva). VI ALL CLEAR · verify-build-css
  PASS (220075B). Ruff 1129 ≤ 1282 y mypy 686 ≤ 733 (los mismos
  preexistentes; mis líneas suman 0). Superficie MCP INTACTA
  19/207/207 (adapters sobre tools declaradas, cero tools nuevas).
- **Masters v9.48 · G48 mantiene generación** (bump G49 al cierre
  de Fase 2 con Q-FE-05).
- **Camino abierto**: la Fase 2.5 (Q-FE-05) — guardian 26→45+ con
  los checks TS consumiendo los artefactos del gobierno (BD-7 WCAG
  2.2 AA + print) — y el panel de approvals puede ahora mostrar el
  recibo del sello por decisión (el consumo visual del elemento
  único, cuando la pantalla lo pida).
