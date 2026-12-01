# ADR-0022 · El arranque auditable: el acta de los guardianes sellada al ledger

- **Estado**: Aceptado (Ola 6.5 · Q-DV-06)
- **Fecha**: 2026-12-01
- **Cierra**: DV-006 (REPORTE-CIERRE-OLAS-5-6 §4 · ADR-0017 §6)
- **Contexto**: post-era IaC — masters v9.40, run #103/#106 VERDES, era en master

## Contexto

La era IaC dejó la plataforma con evidencia exportable de punta a punta:
prompts pineados → llamadas con recibo → veredictos de familia → bundle v2
bajo raíz Merkle (ADR-0021). Pero toda esa cadena atestigua lo que el
sistema **hizo**. La pregunta del auditor que ninguna evidencia respondía
era la del arranque: *«¿la política default-DENY activa cuando se emitió ese
veredicto era la sellada?»*

Los cuatro guardianes de la era (flota 5.1, registry 5.2, memoria 5.3, RAI
5.4) ya corrían en `build_runtime()` — pero su veredicto vivía en logs
efímeros: nada amarraba «qué estaba cargado en t=0» al ledger que amarra
todo lo demás. DV-006 quedó declarada en el reporte de cierre como
«decisión del propietario, no deuda» — este ADR es esa decisión, tomada.

Paralelamente, la discusión de harness (DeepSeek/Anthropic/OpenAI, G48)
identificó el gap real: el conocimiento procedural vivía en la guía y en
conversaciones — legible, pero no gobernado ni atestable. La secuencia
acordada: sellar t=0 primero (DV-006), skills gobernadas inmediatamente
después (Q-SK-01, ADR-0023) — montándose sobre el acta que este ADR crea.

## Decisión

**El arranque se mide y se sella.** Un módulo nuevo
(`club_mcp/gobierno/arranque.py`) ejecuta los guardianes de la era en
ORDEN FIJO (flota · modelos · memoria · RAI · constitución · skills) y
escribe el acta `arranque_guardianes` al ledger de gobierno: cada
guardian con su estado observado (`verde`/`deny`/`error`/`ausente`),
versión y **sha del canon vivo** — los mismos hashes que los módulos ya
publican, re-verificables offline por el tercero.

1. **El acta es un evento del ledger** — no un archivo lateral: hereda
   cadena lineal, épocas Merkle y recibos de inclusión. El canon del acta
   (`ActaArranque.canon_acta()`) se sella como `acta_sha256` en los
   detalles del evento; `acta_de_evento()` lo re-deriva y compara — un
   evento mutado no puede falsear su acta (tamper-evidence de punta a
   punta).

2. **Verdad observada, no promesa**: un guardian en DENY entra al acta
   como DENY; un guardian ni evaluable (import roto) entra como `error`
   con su motivo; la era de skills ausente entra como `ausente` (nada se
   prometió). El arranque NUNCA lanza por el gobierno (doctrina fabrica
   intacta) — el acta describe lo que corrió, CI es el que bloquea.

3. **Puerto v3 (`PUERTO_VERSION=3`)**: el bundle exporta el acta como
   componente `arranque` bajo la MISMA raíz Merkle, con
   auto-detección honesta heredada: el formato lo decide lo que el ledger
   CONTIENE (sin familia → v1/v2 como siempre; familia + acta → v3). La
   cadena exportable queda completa: **arranque → gobierno → familia →
   raíz**. Retrocompatible: v1/v2 siguen verificándose, las raíces
   publicadas siguen calzando.

4. **CLI standalone** (`verificar_arranque.py`, stdlib puro): el tercero
   verifica el acta desde el ledger exportado o el bundle v3 — sin repo,
   sin deps, sin red. Espejo de constantes documentado (DV-003 resuelto
   por decisión: el drift lo blinda el test, no el build).

5. **Bootstrap sella** (el cierre real de DV-006): `build_runtime()`
   llama a `sellar_arranque` — el arranque del runtime deja acta, no solo
   logs. Best-effort con la doctrina de siempre: si el sellado falla,
   warning (el arranque no muere), pero el 99% de los casos queda
   atestado.

## Alternativas rechazadas

- **Un archivo de boot separado del ledger** (estilo measured-boot
  clásico): sin amarrarse a la cadena existente, el acta sería un
  artefacto más que confiar — el ledger ya resuelve inmutabilidad,
  épocas y recibos. Rechazado por redundante y más débil.
- **Log estructurado persistente (OTel)**: observable, no verificable —
  un log se edita sin traza. Y ya existe la capa de telemetría; esto es
  evidencia, no observabilidad.
- **Fall-closed del arranque completo** (abort si guardian DENY): rompe
  la doctrina fabrica («el arranque nunca muere por el gobierno») y el
  modo dev sin dependencias. El gate correcto sigue siendo CI — el acta
  ROJA es evidencia del mal estado, no motivo de crash.
- **Sellar solo los 4 guardianes existentes** (sin skills): habría
  obligado a otro bump de `ARRANQUE_VERSION` en 6.6. El sexto guardian
  nace `ausente` hoy y `verde` con Q-SK-01 — un solo formato de acta
  para las dos olas.

## Consecuencias

- **La cadena de evidencia cierra el bucle**: lo que el sistema ES en
  t=0 (flota/pines/políticas/constitución/skills) y lo que HACE
  (veredictos/snapshots) viajan en el MISMO libro y bajo la MISMA raíz.
- **`pytest` 1568 → 1576** (suite nueva 16: orden/determinismo, verdad
  observada, tamper del acta, fail-closed de integridad, integración
  puerto v3 + CLI, cableado bootstrap). Superficie MCP intacta
  19/207/207 — era de gobierno, no de flota.
- **Masters v9.41 · G47**; el sello del snapshot declara
  `puerto_version: 3` y `arranque_sha256`.
- **Costo**: +1 evento por arranque del runtime (ledger de proceso en
  0091; la persistencia del ledger de gobierno es la deuda DV-002
  heredada, sin cambio).
- **Próximo paso encadenado**: Q-SK-01 (ADR-0023) convierte el guardian
  `skills:ausente` en `verde` — las skills operativas nacen ATADAS al
  acta de arranque desde su primer día.
