# ADR-0026 · La pantalla de costos: la economía de la IA como pantalla de dirección

- **Estado**: Aceptado (Fase 2.3 · Q-FE-03)
- **Fecha**: 2026-12-03
- **Contexto**: Fase 2.2 cerrada en ef2b6f8 (run #113 verde) · guía
  G48 §5.6 charter Fase 2 paso 2.3 · ADR-0025 «camino abierto: la
  pantalla de costos extiende el patrón — MG-04 en vivo con el
  four-eyes de renovaciones»
- **Búsqueda dirigida**: BD-6 (dashboard de seguridad/métricas 2026,
  citada íntegra en ADR-0025 — pocas cifras, cada una accionable,
  mostrar la decisión del lector primero). Para costos se aplica la
  MISMA doctrina que ADR-0025 llevó a las pruebas: el patrón de
  dashboard financiero 2026 (Vercel/Linear billing 2026) muestra
  consumo contra techo con umbrales visibles y la acción a tomar —
  nunca un número suelto sin su fuente. El elemento único sigue sin
  existir en el mercado: ningún dashboard pone un RECIBO
  CRIPTOGRÁFICO detrás de cada cifra económica.

## Contexto

La Fase 2 respondió «¿qué corría?» (confianza) y «¿qué resistió?»
(pruebas). Quedaba la pregunta de la dirección: *«¿cuánto cuesta la
IA y quién autoriza el gasto?»* La constitución ejecutable (Ola 4.2)
declaró la economía como primitiva de primera clase — presupuestos
por rol, exceso deny, la renovación como acto four-eyes — y el
registry (Ola 5.2) amarró MG-04 al presupuesto por request. Pero la
economía solo existía en la constitución, el motor y el ledger: la
junta no la VE. El charter §5.6 paso 2.3 lo nombra: «la economía de
la IA como pantalla de dirección — presupuesto, factura del atacante
y aprobaciones en un solo lugar, cada número con evento del ledger».

## Decisión

**La pantalla de costos muestra la economía del gobierno compuesta,
evaluada y sellada por request — cuatro escenas bajo UNA raíz Merkle,
cada número con su recibo verificable offline.**

1. **El endpoint `/api/gobierno/costos`** (`api/routes/gobierno.py`,
   READ-ONLY, bridge BFF): compone el gobierno de request (misma
   semántica fail-closed de la fábrica: constitución viva del paquete
   + motor + ledger con `epoch_size=11`) y sella CUATRO escenas
   económicas que CIERRAN la época juntos:
   - `costos_constitucion` — la economía que la constitución declara
     (moneda creditos · techos global y por rol · exceso deny),
     sellada como lectura del acto de gobierno que la fijó: el MISMO
     documento que dice QUÉ dice CUÁNTO.
   - `costos_veredicto_rol` — el motor evalúa un request del rol
     staff contra SU techo con el consumo del día cargado
     (96.400 + 8.000 > 100.000): el DENY `presupuesto_agotado`
     viaja sellado con límites y consumo — la línea de falla
     económica NOMBRADA (fail-closed, sin LLM en el camino de
     decisión).
   - `costos_renovacion` — la renovación MG-04 como ciclo four-eyes
     COMPLETO (skill `renovar-presupuesto`: propone uno, aprueban
     OTROS dos): solicitud admin → primera aprobación director →
     segunda aprobación OTRO director → `aprobada` con sus DOS
     aprobadores sellados. Más una solicitud PENDIENTE viva: el
     estado que la junta ve (espera su primer ojo, ventana 24h).
   - `costos_factura_atacante` — la campaña orquestada 6.2
     re-corrida: el atacante paga del MISMO libro MG-04 y su factura
     (`tokens_totales`, 238) viaja sellada.
   Cada escena viaja con su recibo de inclusión Merkle + evento JSON
   (CLI-ready); los números salen de los `detalles` del EVENTO
   sellado (una sola fuente). La contabilidad es por-request: el
   gobierno de request no toca el presupuesto MG-04 de producción.

2. **La feature `trust/costos/`** (6 pares TSX+CSS co-localizados,
   nacidos co-localizados — la lección del 0093, aplicada también en
   el 0096): el **CostosBadge** (la afirmación honesta: «economía
   sellada — 4/4 escenas con recibo bajo una raíz» o la cuenta
   parcial, BD-5); el **MedidorPresupuesto** con `<meter>` nativo
   (a11y por defecto): una fila por rol declarado, consumo del día
   contra techo constitucional, umbrales 80/95 como UNA derivación
   (ok/alerta/critico — el color nunca es decoración) y el veredicto
   presupuestario sellado con su reflexión (F46); la
   **TablaRenovaciones** four-eyes (la máquina completa: DOS
   aprobadores nombrados en orden, y la renovación pendiente viva);
   la **FacturaAtacante** (pocas cifras, cada una accionable — BD-6:
   tokens pagados, cadenas, objetivos, libro); el
   **ReciboMerkleCostos** expandible (details/summary) con botones
   que copian recibo+evento para
   `python verificar_recibo.py recibo.json --evento evento.json`
   offline (inclusión E integridad, stdlib pura); la
   **VerificacionTerceroCostos** con el comando del tercero.

3. **Cableado**: ruta `admin/costos` (ADMIN/JUNTA), lazy + named
   export + `.then(default:)` + PermissionGate INLINE (check 5 del
   VI, patrón 0095/0096). Link cruzado desde la pantalla de pruebas
   — el triángulo de la Fase 2 queda completo: confianza → pruebas →
   costos. El endpoint es bridge BFF, NO tool MCP: superficie
   19/207/207 intacta.

## Alternativas rechazadas

- **SSE/streaming del tráfico MG-04 (DV-004, declarado para este paso
  por ADR-0025)**: examinado de nuevo contra la realidad del sistema
  — el libro MG-04 de producción se consume POR REQUEST (llamada
  lógica `_acall`); no existe hoy un EMISOR de eventos económicos en
  vivo (las campañas del panel son deterministas, el consumo real
  llega con Q-RT-02 contra el wrapper vivo o el runtime de skills
  reabierto por ADR-0023). Streamear las cuatro escenas selladas al
  final del request es exactamente el «teatro de streaming» que
  ADR-0025 rechazó. **DV-004 queda abierto hasta que exista el
  emisor real** — la honestidad declarada, no la función decorativa.
- **Servir el consumo del `llm_usage_daily` persistido (Ola 3.2)**:
  esa tabla es el libro de PRODUCCIÓN (llamadas reales del runtime);
  mezclarla con el gobierno de request crearía dos fuentes para el
  mismo número — la doctrina de una-sola-fuente lo veta. El puente
  producción→pantalla llega cuando Q-RT-02 ponga el wrapper vivo
  detrás del endpoint (y ese path pagará el libro de producción).
- **La renovación como endpoint mutante (POST)**: READ-ONLY es regla
  del router completo — la mutación de gobierno por endpoint es ruta
  prohibida (sombrero SEGURIDAD). La renovación real se ejecuta por
  skill con su propio four-eyes; la pantalla MUESTRA el ciclo
  sellado, no lo ejecuta.

## Consecuencias

- **pytest 1610 → 1620** (suite contrato nueva 10: economía completa
  declarada · veredicto presupuestario con línea de falla · factura
  del mismo libro · época cerrada por las 4 escenas · verificación
  offline END-TO-END con la CLI standalone (rc 0) por escena · recibo
  mutado NO verifica · four-eyes con DOS aprobadores distintos ·
  pendiente viva · verificación embebida · read-only 405 · contrato
  versionado). **vitest 490 → 509** (19: título honesto · subtitulo
  con raíz y moneda · filas del medidor ordenadas por fracción ·
  umbrales como derivación única · estados four-eyes legibles ·
  reflexión del veredicto · motivo mecánico · recibo CLI-ready ·
  utilidades).
- **Job-name CI**: `pytest 1610` → `pytest 1620` (invariante
  job-name == colección real). **Baseline**: vitest_total_floor
  490 → 509.
- **Guardian 15146 EXACTO · ESLint 1542 EXACTO** (feature nace
  limpia en ambos — tercera pantalla consecutiva). VI ALL CLEAR ·
  verify-build-css PASS (220075B). Superficie MCP intacta
  19/207/207.
- **Masters v9.47 · G48 mantiene generación** (bump G49 al cierre de
  Fase 2 con Q-FE-05, como toda la era).
- **Camino abierto**: la Fase 2.4 (Q-FE-04) — EventCalendar→13 y las
  15 llamadas cross-agent con HITL sobre arranque atestado; el
  four-eyes que esta pantalla muestra encuentra ahí su consumidor
  operativo (la cola de approvals ya viva en el frontend).
