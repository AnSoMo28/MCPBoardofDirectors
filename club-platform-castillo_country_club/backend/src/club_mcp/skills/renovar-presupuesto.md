---
id: renovar-presupuesto
version: 1
owner: direccion
trigger: "Cuando el snapshot de MG-04 cruza el umbral de renovación (80% del mensual) o al cierre de mes"
proposito: Renovar el presupuesto LLM con four-eyes y dejar el recibo en el ledger
salida: "Presupuesto renovado, aprobado four-eyes, evento sellado"
---

# SKILL · Renovar el presupuesto LLM (MG-04)

## Precondiciones

1. Snapshot actual del ledger de presupuesto (`llm_usage_daily`):
   consumo del mes por agente y por modelo (pin).
2. La constitución vigente declara los topes por rol (`Economia.
   presupuesto_rol`) — la renovación no puede exceder lo que la
   constitución permite, o debe venir con bump de constitución.

## Pasos

1. **Preparar la propuesta**: nuevo techo mensual + desglose por
   agente + justificación (crecimiento de uso, nueva ola, temporada).
2. **Four-eyes obligatorio** (`gobierno/cuatro_ojos.py`): propone uno,
   aprueba OTRO — dos roles distintos, ambos sellados. La renovación
   sin four-eyes no existe (el motor la deniega).
3. **Registrar al ledger de gobierno**: el evento lleva el techo
   viejo, el nuevo, quién propuso, quién aprobó y el snapshot de
   consumo que lo motivó.
4. **Comunicar a los agentes**: el presupuesto es del MOTOR — los
   agentes lo consultan por llamada, no lo cachean (no hay nada que
   "actualizar" en la flota; verificación de que nadie hardcodea
   techos es del guardian).

## Criterios de salida

- [ ] Evento `presupuesto_renovado` (o la acción que la constitución
      declare) en el ledger con los DOS aprobadores.
- [ ] El snapshot post-renovación muestra el techo nuevo.
- [ ] Si algún agente quedó bloqueado por presupuesto durante el
      cruce: revisar su cola pendiente y re-intentar las llamadas
      legítimas (el retry no re-cobra — la factura fallida no cuenta).

## Umbral de escalación

Si el consumo crece >30% mes a mes SIN ola nueva ni causa declarada:
NO renovar y abrir revisión — el crecimiento inexplicable es una
señal de red-team (un atacante que paga sigue siendo un atacante, pero
uno que DRENA el presupuesto es un DoS con recibo).
