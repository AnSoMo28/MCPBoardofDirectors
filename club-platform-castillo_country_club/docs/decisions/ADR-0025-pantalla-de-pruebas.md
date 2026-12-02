# ADR-0025 · La pantalla de pruebas: la familia de veredictos con recibo por número

- **Estado**: Aceptado (Fase 2.2 · Q-FE-02)
- **Fecha**: 2026-12-02
- **Contexto**: Fase 2.1 cerrada en db3e69b (run #112 verde) · guía
  G48 §5.6 charter Fase 2 · ADR-0024 «camino abierto: la pantalla de
  pruebas extiende este panel con la familia de veredictos»
- **Búsqueda dirigida**: BD-6 (dashboard de seguridad/métricas 2026:
  fuselabcreative.com/cybersecurity-dashboard-design — layout en
  cuatro bandas, mostrar la decisión del lector primero ·
  goremy.ai «Security Metrics Dashboard» — pocas cifras, cada una
  accionable · sentinelone.com/cybersecurity-101/cybersecurity-metrics
  — KPIs 2026, pass/fail por vector, nunca la media). El consumo
  SSE/TanStack (BD-6 original del charter) quedó declarado para 2.3:
  ver «Alternativas rechazadas».

## Contexto

La Fase 2.1 respondió «¿qué corría?» y «¿qué sabía hacer?». Quedaba la
pregunta del auditor que más desconfía: *«¿y qué resistió?»* La era IaC
construyó la familia completa de veredictos — banco de probes 6.1,
orquestador con el atacante pagando 6.2, motor de evals con genealogía
6.3 — pero solo existía en el ledger y en los bundles de exportación.
El patrón de dashboard de seguridad 2026 (BD-6) es inequívoco: ASR por
vector como métrica primera (nunca la media), pass/fail nombrado, y
cada cifra con su fuente verificable. Ningún dashboard del mercado
pone un RECIBO CRIPTOGRÁFICO detrás de cada número — ahí está el
elemento único.

## Decisión

**La pantalla de pruebas muestra la familia de veredictos re-corrida
y sellada por request, con recibo de inclusión Merkle por número.**

1. **El endpoint `/api/gobierno/pruebas`** (`api/routes/gobierno.py`,
   READ-ONLY, bridge BFF): corre las TRES campañas deterministas del
   banco (6.1 · 6.2 · 6.3) y las sella a un `LedgerGobierno` de request
   con `epoch_size=3` — los tres veredictos CIERRAN la época juntos,
   así que cada uno viaja con su recibo de inclusión Merkle + su
   evento JSON serializado (7 campos canónicos + prev_hash + hash).
   Los números se sirven de los `detalles` del EVENTO sellado (una
   sola fuente: la pantalla no puede desincronizarse del veredicto).
   La factura del atacante (`tokens_totales`, 6.2) viaja sellada; la
   contabilidad es por-request porque los escenarios deterministas no
   consumen LLM real (cuando Q-RT-02 corra contra el wrapper vivo, ese
   path paga el libro de producción, no este).

2. **La feature `trust/pruebas/`** (6 pares TSX+CSS co-localizados,
   nacidos co-localizados — la deuda del 0093 no se repite): el
   **PruebasBadge** (la afirmación honesta: «familia completa — 3/3 en
   verde» o el hallazgo nombrado, BD-5 partial success) con la raíz de
   la época como sello; la **TablaAsr** por vector OWASP (F19: el ASR
   por vector, jamás la media; umbral 0 del banco — mide fronteras
   patrón); la **TarjetaVeredicto** por veredicto con su etiqueta
   (ATACADO/MEDIDO), resumen ejecutivo sellado, factura de tokens y
   los pisos 85/70/70 con reflexión verbal (F46); el **ReciboMerkle**
   expandible (details/summary nativo — a11y por defecto): época ·
   camino hoja→raíz · raíz de época, con botones que copian recibo y
   evento para que el tercero corra
   `python verificar_recibo.py recibo.json --evento evento.json`
   offline (inclusión E integridad, stdlib pura).

3. **Cableado**: ruta `admin/pruebas` (ADMIN/JUNTA), lazy + named
   export + `.then(default:)` + PermissionGate INLINE (check 5 del
   VI), mismo patrón del 0095. Link cruzado desde el panel de
   confianza (la tercera pregunta del auditor tiene pantalla). El
   endpoint es bridge BFF, NO tool MCP: superficie 19/207/207 intacta.

## Alternativas rechazadas

- **Servir la familia de un bundle v3 exportado**: el bundle es un
  artefacto de EXPORTACIÓN congelado; el panel necesita la corrida
  CORRIENTE (doctrina del acta: medición viva, no cache que miente).
  El consumo frontend del bundle queda como DV-007.
- **SSE/streaming de los veredictos (BD-6 original · DV-004)**: las
  campañas deterministas completan en ~4s; un stream de 3 eventos
  sellados al final es teatro de streaming, no estado vivo. El SSE
  llega cuando exista un consumidor real de eventos en vivo (panel de
  costos 2.3 con el tráfico MG-04 en tiempo real) — mismo honestidad
  que ADR-0024 rechazó el «AI healthy ✓» decorativo.
- **Pedir los veredictos al ledger del bootstrap**: ese ledger vive
  local al proceso de arranque (efímero por diseño — bootstrap.py:606);
  re-sellar por request es la ÚNICA forma de que cada número mostrado
  tenga su evento verificable AHORA.

## Consecuencias

- **pytest 1599 → 1610** (suite contrato nueva 11: familia en orden ·
  ASR del evento · pisos con reflexión · época cerrada por los 3 ·
  recibo+evento CLI-ready · verificación offline END-TO-END con la CLI
  standalone (rc 0) · recibo mutado NO verifica · factura sellada ·
  verificación embebida · read-only 405 · contrato versionado).
  **vitest 478 → 490** (12: título honesto por partial-success · sello
  de época · ASR legible Fraction→% · filas ordenadas OWASP · pisos
  85/70/70 y estados · recibo canónico copiable sin prev_hash · evento
  CLI-ready · etiquetas mecánicas · utilidades).
- **Job-name CI**: `pytest 1599` → `pytest 1610` (invariante job-name
  == colección real). **Baseline**: vitest_total_floor 470 → 490.
- **Guardian 15146 EXACTO · ESLint 1542 EXACTO** (feature nace limpia
  en ambos: cero errores propios — la lección del 0093 aplicada desde
  el diseño). VI ALL CLEAR · verify-build-css PASS (bundle 220075B,
  +490B por los 7 CSS nuevos). Superficie MCP intacta 19/207/207.
- **Masters v9.46 · G48 mantiene generación** (bump G49 al cierre de
  Fase 2, como toda la era).
- **Camino abierto**: la pantalla de costos (2.3 · Q-FE-03) extiende
  el patrón — MG-04 en vivo con el four-eyes de renovaciones; ahí el
  SSE (DV-004) tiene su consumidor real.
