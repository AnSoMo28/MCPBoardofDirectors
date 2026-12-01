---
id: exportar-bundle-evidencia
version: 1
owner: direccion
trigger: "Cuando un tercero (auditor, seguro, regulador, junta) pide evidencia del gobierno de IA"
proposito: Exportar el bundle de evidencia y entregarlo con la raíz publicada fuera de banda
salida: "Bundle v3 verificado + raíz Merkle publicada por el canal oficial del club"
---

# SKILL · Exportar el bundle de evidencia

## Qué ES el bundle (no improvisar la respuesta)

Un solo JSON canónico que contiene: acta de arranque (6.5) +
constitución + familia de veredictos (red_team, orquestado, evals) +
registro de inteligencia (flota + RAI) + ledger completo — TODO bajo
una raíz Merkle única. El tercero lo verifica OFFLINE con DOS
archivos y UN comando, sin repo, sin deps, sin red.

## Pasos

1. **Emitir**: `PuertoEvidencia(constitucion, ledger).emitir()` — el
   snapshot se SELLA al ledger (el cierre es un hecho del gobierno,
   el sello es el evento siguiente). Fail-closed: si algo no verifica,
   el puerto NO exporta (evidencia rota no viaja).
2. **Publicar la raíz FUERA DE BANDA**: acta de junta, póliza o el
   canal oficial del club — NUNCA dentro del mismo archivo que viaja
   al tercero (la raíz dentro del bundle es una afirmación; la
   publicada es el ancla).
3. **Entregar el bundle** por el canal acordado con el tercero.
4. **Indicar los comandos de verificación**:
   - `python verificar_bundle.py bundle.json` — el bundle completo.
   - `python verificar_arranque.py --bundle bundle.json` — el acta.
   - `python verificar_recibo.py <recibo> <raíz>` — un evento puntual.

## Criterios de salida

- [ ] `verificar_bundle` del propio bundle: ÍNTEGRO (formato v3 si la
      era lo tiene, con arranque + familia en el mensaje).
- [ ] La raíz publicada coincide con `raiz_de(bundle.json)`.
- [ ] Anotar en el acta de la entrega: fecha, tercero, raíz publicada
      y canal (la trazabilidad de LA ENTREGA también es evidencia).

## Reglas

- El bundle es INMUTABLE una vez emitido: no re-generar "una versión
  más limpia" — cualquier corrección es un snapshot NUEVO con raíz
  nueva y las dos actas cuentan la historia.
- Época abierta = recibo null (doctrina 4.4): se declara, no se
  inventa. Si el tercero exige recibo del último veredicto, sellar
  época primero.
- Sin PII: el bundle nace sin datos de socios (regla del ledger); si
  el tercero pide casos concretos, van REFERENCIADOS por id, nunca
  incrustados.
