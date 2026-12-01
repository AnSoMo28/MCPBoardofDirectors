---
id: atender-solicitud-tercero
version: 1
owner: direccion
trigger: "Cuando el tercero (auditor/seguro/regulador) envía preguntas después de recibir el bundle"
proposito: Responder consultas de auditoría con evidencia verificable, no con promesas
salida: "Cada pregunta respondida con artefacto verificable o con la declaración honesta de su ausencia"
---

# SKILL · Atender la solicitud del tercero

## Regla de oro

Cada respuesta es una de tres cosas — y nada más:
1. **Un artefacto** (bundle, recibo, acta) que el tercero YA puede
   verificar offline.
2. **Un comando** que el tercero corre y ve lo mismo que nosotros.
3. **Una declaración honesta de límite**: "eso el sistema no lo
   registra / está como deuda declarada en ADR-XXXX".

La cuarta opción — narrativa sin artefacto — NO es una respuesta.

## Mapeo de preguntas frecuentes → artefacto

| El tercero pregunta | Se entrega |
|---|---|
| «¿Qué IA opera y con qué herramientas?» | Bundle: componente inteligencia (flota 19/207 + RAI, shas vivos) |
| «¿Qué corría cuando se emitió ese veredicto?» | Bundle: acta de arranque (6 guardianes con sha en t=0) |
| «¿Demostrad que fue atacado y resistió?» | Bundle: familia de veredictos con recibos Merkle |
| «¿Quién aprobó esa acción sensible?» | Ledger: evento four-eyes con los DOS aprobadores |
| «¿Cómo sé que nada fue editado después?» | La raíz Merkle publicada fuera de banda + `verificar_bundle` |
| «¿Qué hacían los prompts exactos?» | Golden con genealogía sellada (el dataset ES subgrafo del ledger) |

## Pasos

1. Clasificar cada pregunta en la tabla anterior (o su ausencia).
2. Preparar la entrega: los artefactos YA verificables no se
   re-generan — se citan con su raíz.
3. Para lo que NO hay artefacto: citar el ADR donde la deuda vive
   (declarándola es como este repo construye confianza).
4. Registrar la interacción: fecha, preguntas, artefactos entregados
   — la próxima auditoría parte de esta base.

## Límites que NO se negocian

- No compartir PII de socios (la regla fail-closed del ledger aplica
  a las RESPUESTAS también: mejor "no puedo" que una fuga).
- No prometer evidencia futura ("lo vamos a implementar") como si
  existiera — la promesa se declara como roadmap, no como estado.
- No re-derivar hashes "para ayudar al tercero": el punto es que
  verifique SOLO — si necesita ayuda con el comando, se le enseña el
  comando, no el resultado.
