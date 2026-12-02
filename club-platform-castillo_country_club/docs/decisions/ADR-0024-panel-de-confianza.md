# ADR-0024 · El panel de confianza: el gobierno de IA con cara visible, el badge con recibo

- **Estado**: Aceptado (Fase 2.1 · Q-FE-01)
- **Fecha**: 2026-12-01
- **Contexto**: post-era IaC en master @ 1e1c396 (runs #100-#109) · guía
  G48 §5.6 charter Fase 2
- **Búsqueda dirigida**: BD-5 (Smashing Magazine 05/2026 «Practical
  Interface Patterns For AI Transparency» + status pages de referencia)

## Contexto

La era IaC cerró con la cadena de evidencia completa: arranque → gobierno →
familia → raíz Merkle, verificable offline con tres CLIs stdlib. Pero esa
cadena solo existe para quien abre una terminal. La pregunta que abrió esta
fase es la de la junta y el auditor que no usan terminales: *«¿cómo VEO que
el sistema es lo que dice ser?»*

La BD-5 (patrones de transparencia 2026) entregó cuatro herramientas que
este diseño consume: **Dynamic Checklist** (estados por paso, no
booleanos), **Audit Trail persistente** (el recibo sobrevive a la sesión),
**trust calibration** (tono mecánico para alto riesgo) y **Design for
Partial Success** (el fallo parcial nombrado, nunca binario). Ningún
dashboard del mercado combina esos patrones con evidencia CRIPTOGRÁFICA
detrás — ahí está el elemento único.

## Decisión

**La confianza se muestra con recibo, no se declara.** Una feature nueva
`trust/` y un endpoint bridge exponen los artefactos reales del gobierno:

1. **El endpoint `/api/gobierno/confianza`** (`api/routes/gobierno.py`,
   READ-ONLY): sirve lo MISMO que el acta sellada — `medir_arranque()` es
   la única fuente (el frontend no puede desincronizarse del acta porque
   no existe segunda fuente). Dynamic Checklist completa: los 6 guardianes
   con estado individual, versión y sha del canon vivo; el bloque de
   skills atestadas (índice-ley con su sha); y los TRES comandos de
   verificación offline del tercero embebidos en la respuesta (audit
   trail). Sin PII (passthrough del acta, que nace sin PII).

2. **La feature `trust/`** (pantalla insignia): el **TrustBadge** — la
   afirmación que la pantalla puede sostener («sistema verificado al
   arranque — 6/6 guardianes» o «arranque con hallazgos — 5/6», según el
   acta REAL: partial success, jamás «todo OK» decorativo) con el sello
   del acta (acción del ledger + ts) copiable; **ActaGuardianes** — la
   checklist de los 6 con su sha en `title`; **SkillsAtestadas** — «¿qué
   sabía hacer?» con el sha del índice; **VerificacionTercero** — los
   comandos CLI para re-derivar cada número offline.

3. **Estados diseñados, no spinners** (BD-5): el loading dice «midiendo
   el gobierno contra el árbol vivo» (estado informativo) y el error
   nombra al backend («el backend de gobierno no responde») con retry —
   disentangle the tool.

4. **Cableado mínimo y honesto**: ruta `admin/confianza` (ADMIN/JUNTA —
   la pantalla que la junta muestra al auditor), lazy + PermissionGate +
   ErrorBoundary como todo el corpus. El endpoint es bridge BFF, NO tool
   MCP: superficie 19/207/207 intacta (invariante de la Fase 2).

## Alternativas rechazadas

- **Badge decorativo tipo «AI healthy ✓»**: exactamente lo que el sombrero
  FRONTEND (G48 §2.1) veta — estado visual sin recibo. Un dashboard que
  afirma sin verificar es marketing, no confianza.
- **Consumir el bundle v3 directamente desde el frontend**: el bundle es
  un artefacto de EXPORTACIÓN para tercero; el runtime del panel necesita
  el estado CORRIENTE (medición viva). El fetch directo queda declarado
  como DV-007 para cuando la pantalla madure.
- **Cache del acta**: un cache puede mentir (mostrar un arranque viejo
  tras un restart); la medición corre contra el árbol en cada request —
  el costo es acotado (los guardianes son verificaciones estáticas) y la
  verdad es el producto.
- **SSE en vivo (DV-004)**: el arranque es un evento t=0, no un stream;
  el SSE llega con la pantalla de pruebas (2.2) donde SÍ hay eventos.

## Consecuencias

- **La junta tiene la pantalla del auditor**: tres preguntas — ¿qué
  corría? · ¿qué sabía hacer? · ¿cómo lo verifico? — respondidas en un
  scroll, cada número con su hash y el comando que lo re-deriva.
- **pytest 1591 → 1599** (suite nueva 8: una-sola-fuente, checklist
  dinámica, skills=veredicto, audit-trail embebido, read-only+405, sin
  PII por campo). **vitest 470 → 478** (lógica pura del panel: título
  honesto por partial-success, sello del acta, hallazgos nombrados,
  tokens SIEMPRE var(--color-*), sha corto).
- **Superficie MCP intacta 19/207/207**; ESLint de la feature 0 errores
  (el feature es lint-limpia). NOTA de corrección v9.45: aquí se afirmó
  que «los 42 react-refresh del router son preexistentes» — eran 41
  preexistentes + 1 introducido por ESTE ADR (el const lazy de
  TrustPage); verificación por stash de la era 1e1c396 lo confirmó.
  El 0095 saldó la deuda: router excluido de react-refresh
  (infraestructura, no componentes) → eslint 1584→1542.
- **Masters v9.43 · G48 mantiene generación** (el bump G49 llega al
  cierre de la Fase 2, como toda la era); job-name CI pytest 1599.
- **Camino abierto**: la pantalla de pruebas (2.2) extiende este panel
  con la familia de veredictos — mismo patrón, mismo endpoint, más
  secciones. El panel es la base de la cara visible completa.
