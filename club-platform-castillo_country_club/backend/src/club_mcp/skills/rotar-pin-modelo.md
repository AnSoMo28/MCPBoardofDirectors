---
id: rotar-pin-modelo
version: 1
owner: plataforma-ia
trigger: "Cuando un modelo del registry queda deprecated, degrada en evals, o cambia el proveedor"
proposito: Rotar un pin de modelo sin romper la trazabilidad de la flota LLM
salida: "Pin nuevo gobernado en el registry, manifest sincronizado, evals re-medidos"
---

# SKILL · Rotar un pin de modelo

## Regla de oro

Un pin NUNCA se edita in-place: se AGREGA el nuevo y se DEPRECATA el
viejo. El registry es la historia de qué modelo corrió cuándo — editar
un pin vivo es falsificar esa historia.

## Pasos

1. **Agregar el pin nuevo** en `ai/model_registry.py` con: id, proveedor,
   version exacta, stage `vivo`, fecha de alta y presupuesto (MG-04
   aplica desde el minuto uno — un pin sin presupuesto no nace).
2. **Re-apuntar el manifest**: el agente LLM que rota cambia su campo
   `modelo` al pin nuevo (bump de MANIFEST_VERSION si el schema lo
   exige — la suite test_manifest_flota lo exige).
3. **Deprecatar el pin viejo**: stage `deprecated` con fecha y motivo
   (NUNCA borrarlo — los veredictos históricos lo citan).
4. **Verificar el guardian**: `verificar_registry()` sin fallos — un
   agente apuntando a un pin muerto es DENY nombrado.
5. **Re-medir**: los pisos de evals (85/70/70) corren contra el pin
   NUEVO antes de cerrar la rotación. Un modelo que no alcanza los
   pisos no rota — se devuelve al proveedor.

## Criterios de salida

- [ ] `verificar_registry()` VERDE (CI lo bloquea si no).
- [ ] Manifest↔registry JOIN consistente (la flota LLM amarrada).
- [ ] Evals del agente rotado ≥ pisos con el pin nuevo, veredicto
      sellado al ledger.
- [ ] El acta de arranque post-rotación muestra el sha del registry
      nuevo (guardian `modelos` — el arranque atestigua la rotación).

## Qué NO hacer

- No rotar "porque salió uno mejor" sin evals: la rotación es un
  evento MEDIDO, no una novedad.
- No dejar dos pins `vivo` para el mismo agente: el JOIN debe ser
  unívoco o el guardian lo nombra.
