# ADR-0028 · El guardian que lee el MISMO gobierno — checks TS consumen los artefactos

- **Estado**: Aceptado (Fase 2.5 · Q-FE-05)
- **Fecha**: 2026-12-03
- **Contexto**: Fase 2.4 cerrada en c16d251 (run #115 verde, 5/5, pytest
  1631) · guía G48 §5.6 paso 2.5 · §8 S59 «Port del harness al TS
  consumiendo artefactos + WCAG 2.2 AA auditado + actas imprimibles.
  BD-7 · ADR-0028 · bump G49»
- **Búsqueda dirigida BD-7** (ejecutada al INICIO de la sesión de diseño,
  como manda el charter §5.6 — 4 tandas, identidad de fuentes verificada
  antes de ficharlas, H-12):
  - **W3C · WCAG 2.2 Recommendation** — https://www.w3.org/TR/WCAG22 —
    la fuente primaria: los criterios nuevos de 2.2 aplicados a
    dashboards densos.
  - **W3C WAI · Understanding SC 2.4.11 Focus Not Obsscured (Minimum)**
    — https://www.w3.org/WAI/WCAG22/Understanding/focus-not-obscured-minimum.html —
    el criterio NUEVO en AA 2.2: nada (sticky headers incluidos) puede
    tapar el elemento con foco; su traducción a papel es G-PRINT-03
    (el sticky tampoco puede tapar el acta impresa).
  - **WAI-ARIA Authoring Practices · data grid pattern** —
    https://www.w3c/aria-practices/ (revisado vía revisión de examples
    y guías de grids accesibles: rv-grid.com/guide/wcag, Handsontable
    accessibility docs) — `role="grid"` SOLO para tablas con edición
    inline/navegación por celda: nuestras tablas densas son de LECTURA
    → `<table>` real con `<caption>` + `scope`, sin ARIA redundante.
  - **MDN · Printing** — https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Media_queries/Printing —
    print stylesheets: `@page`, ocultar navegación, `break-inside`.
  - **Smashing Magazine · Print Stylesheets** —
    https://www.smashingmagazine.com/2018/05/print-stylesheets-in-2018/ —
    el canon de print: NO «versiones imprimibles» separadas, sino el
    MISMO documento con media query (la doctrina que PrintView.css
    ya practicaba desde la Fase 24).

## Contexto

El guardian del frontend (architecture-guardian.ts v4.1.3) auditaba la
ARQUITECTURA del frontend (imports, tokens, keyframes, tipos) — 33
checks, todos sobre las FUENTES. El charter §5.6 paso 2.5 nombra el
elemento único: «el guardian que lee el MISMO gobierno que el backend
— los checks TS consumen los artefactos (acta, índice, raíz), no sus
propios mocks». Las tres pantallas insignia de la Fase 2 (confianza ·
pruebas · costos) practicaban a11y de casa (caption+scope, meter
nativo, aria-live en badges) pero NADA lo blindaba: un componente
nuevo podía romper el protocolo sin que ningún gate lo notara. Y la
junta imprime el panel: sin `@media print`, el acta salía cortada,
con navegación muerta y los recibos Merkle CERRADOS (la evidencia no
viaja).

## Decisión

**Doce checks nuevos en el guardian (33→45), todos bajo el owner
`guardian:gobierno`, con tres families — y las tres pantallas
insignia quedan auditadas + imprimibles en el mismo parche.**

1. **G-A11Y-01..06 (BD-7 — el protocolo a11y de las pantallas de
   gobierno)**: tabla densa sin `<caption>` · `<th>` sin `scope` ·
   badge de estado con contenido dinámico sin live region (con la
   semántica correcta: los interiores de un contenedor live YA están
   anunciados — el check cuenta el anidamiento real, no flaggea dos
   veces) · `<img>` sin `alt` (decorativo = `alt=""` explícito) ·
   `aria-label` duplicado en la misma pantalla · botón icono sin
   nombre accesible. La decisión de BD-7 que los shapea: nuestras
   tablas son de LECTURA → `<table>` semántico con caption+scope, NO
   `role="grid"` (reservado a edición inline por ARIA APG).

2. **G-PRINT-01..03 (el acta imprimible)**: pantalla insignia sin
   `@media print` · print block sin regla `details[open]` (los
   recibos expandibles se imprimirían CERRADOS — el acta pierde su
   evidencia; tree-aware: solo aplica si la pantalla usa `<details>`)
   · `position: sticky` sin liberación en print (SC 2.4.11 llevado a
   papel: nada puede tapar el acta). Los tres Page.css ganan su
   bloque print sobre el patrón de la casa (PrintView.css): `@page
   A4`, navegación oculta, `break-inside: avoid` por sección, y la
   regla que EXPANDE los recibos Merkle al imprimir (summary oculto,
   contenido visible — en papel no hay click).

3. **G-GOV-01..03 (el guardian lee el MISMO gobierno)**: el contrato
   del endpoint se importa de `features/trust/types.ts` — jamás se
   re-declara inline (una sola fuente: el acta serializada) · la
   unión `EstadoGuardian` no se re-declara localmente · y el check
   TREE-LEVEL: cada skill `.md` bajo `backend/src/club_mcp/skills/`
   debe estar en `INDICE.json` con su sha256 CORRECTO — computado
   desde TS con `node:crypto` sobre los mismos archivos que el
   guardian Python (el índice ES la ley, Ola 6.6: ni huérfana ni
   faltante ni drift). Este es el check que cruza la frontera
   frontend/backend: el guardian TS verifica un artefacto del
   GOBIERNO, no solo el árbol TS.

**Ajustes colaterales medidos**: la allowlist X-13 gana `#111`/`#222`
como print-safe (B-73: tipografía de papel legible — el patrón que
PrintView.css usaba desde la Fase 24; ahora reconocido en 59 usos del
árbol) → el ratchet guardian BAJA 15146 → **15087** (re-baseline
mismo-PR con la anotación completa). TOOL_VERSION 4.1.3 → 4.2.0.

## Alternativas rechazadas

- **Portar TODO el harness Python a TS** (literal del charter): el
  harness Python (arranque/familia/bundle) CORRE en el backend job y
  SELLA al ledger — duplicarlo en TS sería el registro paralelo que
  el sombrero ARQUITECTURA veta (dos verdades, drift garantizado). Lo
  que se porta es lo que el FRONTEND consume: el contrato del
  endpoint (G-GOV-01/02) y el índice-ley de skills (G-GOV-03, que
  además es cross-boundary). El veredicto criptográfico completo
  sigue siendo UNA fuente: la CLI stdlib del tercero.
- **axe-core o Lighthouse CI para a11y**: miden el DOM RENDERIZADO —
  más potentes que regex, pero suman dependencia y runtime browser al
  gate. La decisión de la casa: checks de FUENTE deterministas (la
  doctrina del guardian desde v1), con los seis G-A11Y blindando el
  protocolo que BD-7 definió. El audit con herramienta de DOM queda
  como propuesta del radar para cuando el panel crezca.
- **Una página /imprimir separada**: el canon de print (MDN/Smashing)
  es el MISMO documento con media query — y el sombrero FRONTEND veta
  cualquier duplicación del acta.


## La lección del host Windows (v2, mismo parche — pre-push)

El arnés de aplicación abortó en la máquina del propietario (Windows,
MINGW64) con el fact-check del sha del índice en rojo — y el abort fue
el sistema funcionando: sin commit, sin push, árbol intacto. La raíz,
reproducida en sandbox con un clon `core.autocrlf=true` (el default de
Git-for-Windows): **Python `read_text()` normaliza newlines al leer
(universal newlines); Node `readFileSync` NO.** El árbol de trabajo de
un host Windows materializa los `.md` con CRLF mientras `INDICE.json`
sella contenido LF — el sha sobre el texto crudo difería del guardian
Python SOLO en ese host (el guardian TS habría roto también el
CI-LOCAL local con 6 errores fantasma). El fix es el espejo exacto:
`sha256Texto()` normaliza `\r\n → \n` antes de hashear — la MISMA
semántica de I/O que la fuente de verdad Python, con golden de
paridad CRLF/LF en la suite. El diagnóstico cazó además dos defectos
colaterales que el CI de Linux nunca vería: `display: revert` NO
des-oculta un `<details>` cerrado (cae al origen UA que oculta; y
Chrome 131+ oculta vía `::details-content` con `content-visibility`)
— reemplazado por el patrón robusto `summary` oculto + hijos
`display: block` + `content-visibility: visible`; y las regex
`/Page\.css$/` sin `/i` jamás matcheaban `PruebasPage.css`/
`CostosPage.css` (CamelCase) — G-PRINT-02 quedó vacuo hasta v4.2.1.
H-14 (el arnés verifica con stdlib lo que no necesita el proyecto
instalado) gana una segunda lectura: **el arnés también debe presumir
el árbol del HOST, no solo el del sandbox.**

## Consecuencias

- **Guardian 33→45 checks** bajo owner `guardian:gobierno`, ámbito
  `features/trust/` (la feature insignia nace limpia; la deuda
  preexistente del resto del árbol NO se mueve — quinta consecutiva
  suma-0). **Suite nueva 17 tests** (vitest 518 → 539 (17 + 4 regresiones del fix v2)): cada detector
  con su caso positivo Y sus falsos positivos cazados como regresión
  (el sello `aria-hidden`, los interiores de `<output aria-live>`
  multilínea, los interiores de `<ul aria-live>`, Page.css sin
  details).
- **Los 15 issues cazados por los checks nuevos quedan ARREGLADOS en
  el mismo parche** (los checks se estrenan en verde): 3 live regions
  reales (acta de guardianes como `<ul aria-live>`, estado de la
  renovación `role="status"`, estado del veredicto `aria-live`) ·
  TrustPage.css print block nuevo · PruebasPage/CostosPage con
  details-open.
- **Baseline guardian 15146 → 15087** (re-baseline mismo-PR con
  anotación). **vitest floor 518 → 539**. Job-name pytest sin cambio
  (el parche no toca backend/src).
- **Masters v9.49 · G48 mantiene generación** — el bump G49 (la guía
  heredada ÍNTEGRA con la Fase 2 cerrada, H-13) viaja en el propio
  parche como archivo de guía nueva: la era de la Fase 2 completa
  queda sellada con su memoria institucional.
- **Camino abierto**: la Fase 2 CIERRA — el panel de confianza está
  construido (2.1), probado (2.2), costeado (2.3), con HITL sellado
  (2.4) y ahora AUDITADO por su propio guardian e imprimible para la
  junta (2.5). Propuestas del radar (§1.4): (a) audit de DOM con
  axe-core como job NO-bloqueante cuando el panel crezca más allá de
  trust/; (b) el consumo frontend del bundle v3 offline (DV-007) —
  fetch directo del artefacto exportado en vez del BFF, cuando la
  pantalla insignia madure.
