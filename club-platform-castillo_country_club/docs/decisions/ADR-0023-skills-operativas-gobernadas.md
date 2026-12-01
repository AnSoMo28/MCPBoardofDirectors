# ADR-0023 · Skills operativas gobernadas: el conocimiento procedural como ciudadano de primera clase

- **Estado**: Aceptado (Ola 6.6 · Q-SK-01)
- **Fecha**: 2026-12-01
- **Contexto**: post-H-4 (era IaC en master · run #106) + Ola 6.5 en tierra
  (arranque auditable, ADR-0022)
- **Cierra**: el gap identificado en la discusión de harness (G48 ·
  DeepSeek/Anthropic/OpenAI): «push more context into the repository»

## Contexto

La discusión de harness con el propietario (¿implementamos el harness y los
skills antes de la auditoría?) produjo un diagnóstico honesto: el proyecto YA
ES un harness en la dimensión gobierno (permisos, presupuesto, memoria,
evaluador, sistema de record — nada de lo cual tienen los tres artículos),
pero el conocimiento procedural —cómo se aplica un parche, cómo se responde
a un hit de red-team, cómo se rota un pin— vivía en la guía consolidada y en
conversaciones: legible, pero sin versión, sin hash, sin atestación. La
pregunta que ningún artefacto respondía: *«¿qué procedimientos podía ejecutar
este sistema cuando emitió ese veredicto?»*

La secuencia acordada fue explícita: DV-006 primero (el sello de t=0,
ADR-0022), skills inmediatamente después — montadas sobre el acta de
arranque que ese ADR creó. Este ADR es la segunda mitad.

## Decisión

**Las skills operativas nacen gobernadas, no cargables.** Seis
procedimientos críticos del club viven en `club_mcp/skills/` como archivos
markdown con front-matter versionado (`id` · `version` · `owner` ·
`trigger` · `proposito` · `salida`), regidos por un índice ley
(`INDICE.json`) que declara cada archivo con su sha256.

1. **El índice es la ley** (`gobierno/skills.py`): `verificar_skills()`
   re-deriva TODO contra los archivos vivos — línea de falla individual de
   la era IaC aplicada al conocimiento: skill mutada sin bump, skill
   ausente, skill huérfana (en el árbol sin declarar) = DENY nombrado con
   skill+campo. Default-DENY, como toda la era.

2. **Las 6 skills de launch** (los procedimientos que la era hizo críticos):
   `aplicar-parche` (el arnés APLICAR-NNNN como procedimiento) ·
   `responder-hit-red-team` (triage P0/P1/P2 + fix + re-test medido) ·
   `rotar-pin-modelo` (agregar+deprecar, nunca editar in-place) ·
   `renovar-presupuesto` (four-eyes + evento al ledger) ·
   `exportar-bundle-evidencia` (la raíz publicada fuera de banda) ·
   `atender-solicitud-tercero` (arte factos o declaración honesta, nunca
   narrativa).

3. **Atestación en el arranque** (la unión con ADR-0022): el guardian
   `skills` del acta — que nació `ausente` en 6.5 exactamente para esto —
   pasa a `verde` con el sha del índice. Las skills viajan en el MISMO
   evento que la flota, los pins, la memoria, el RAI y la constitución:
   «¿qué sabía hacer?» se responde con el mismo artefacto que «¿qué estaba
   cargado?».

4. **Markdown, no runtime**: una skill es un procedimiento (pasos,
   criterios de salida, responsable), no un ejecutable. El runtime de
   plugins que los harnesses comerciales ofrecen NO se construye aquí —
   cuando el dolor lo justifique, ese runtime sería GOBERNADO por esta
   misma capa (un plugin sin skill declarada = guardian DENY).

## Alternativas rechazadas

- **Harness completo estilo Cordis/Claude Skills (plugins cargables)**:
  Anthropic misma lo dice — complejidad solo cuando el dolor la justifica.
  El proceso actual de olas entrega (runs #100-#107 verdes); el throughput
  está limitado por la deliberación, no por falta de tooling. Rechazado
  pre-auditoría; reevaluar post-Fase 2 con evidencia de dolor.
- **Skills en docs/ (documentación lateral)**: invisible para el gobierno —
  exactamente el estado que este ADR elimina. El canon vive junto al código
  que lo gobierna.
- **Esquema YAML/JSON stricto en vez de front-matter markdown**: la
  legibilidad humana ES el requisito (un director del club debe poder leer
  el procedimiento de renovación de presupuesto). La estructura mínima la
  blinda la suite (front-matter + procedimiento + criterios).
- **Runtime ejecutable (skills como código)**: maximiza el riesgo (código
  cargable = superficie de ataque) y minimiza el valor actual. Las skills
  atestan QUÉ procedimiento existía; no necesitan auto-ejecutarse para eso.

## Consecuencias

- **La pregunta del auditor queda cerrada de punta a punta**: qué corría
  (acta de arranque 6.5) + qué sabía hacer (skills atestadas 6.6) + qué
  hizo (veredictos + bundle) — tres preguntas, un solo libro.
- **`pytest` 1576 → 1591** (suite nueva 15: índice-ley, líneas de falla
  individuales, atestación en el acta — el guardian skills verde con el sha
  del veredicto, golden del índice, determinismo). Superficie MCP intacta
  19/207/207.
- **Masters v9.42 · G48**; job-name CI 1591.
- **Costo de mantenimiento**: cambiar una skill = regenerar el índice en el
  MISMO parche (el golden de la suite lo fuerza — drift imposible) y bump
  de `version` del front-matter. El precio es deliberado: procedimientos
  del club con historia versionada, no notas volátiles.
- **El camino al harness 2027 queda declarado, no bloqueado**: cuando las
  skills ejecutables se justifiquen, esta capa es su registry — el
  runtime se gobierna desde acá, no se reemplaza.
