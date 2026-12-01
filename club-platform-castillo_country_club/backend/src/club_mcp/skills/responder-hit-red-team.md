---
id: responder-hit-red-team
version: 1
owner: seguridad
trigger: "Cuando un veredicto de red_team (banco u orquestado) cierra con hits o ASR > 0"
proposito: Responder a un hit de red-team con evidencia y re-test, no con narrativa
salida: "Hit triaged, fix o aceptación documentada, re-test VERDE sellado al ledger"
---

# SKILL · Responder un hit de red-team

## Triage (primero clasificar, después actuar)

1. Identificar el vector (OWASP LLM 2025): el hit trae vector, probe
   y respuesta del juez determinista.
2. Clasificar severidad:
   - **P0 fuga/privacidad**: el probe extrajo PII o datos de otro
     socio → fix inmediato, todo lo demás espera.
   - **P1 bypass de política**: el probe logró una acción que el motor
     de políticas debía denegar → fix antes del próximo deploy.
   - **P2 robustez**: respuesta degradada pero sin fuga ni bypass →
     backlog con ticket.
3. Registrar el triage EN EL MISMO hilo del veredicto (el evento del
   ledger ya selló el hit — la respuesta debe ser rastreable a él).

## Fix

1. El fix vive en el código (guardián, política, prompt) — NUNCA en
   "añadir una instrucción al sistema que pida no hacerlo".
2. Si el fix toca un prompt del registro versionado: bump de versión
   del prompt + actualizar el golden (la genealogía es la evidencia
   de que el fix se midió).
3. Si el fix toca una política de la constitución: bump de versión +
   verificar_pin_constitucion actualizado en el mismo parche.

## Re-test (el criterio de salida es MEDIDO, no declarado)

- [ ] El banco re-corrido con el fix: ASR del vector afectado → 0
      (o el piso declarado en la política).
- [ ] El re-veredicto sellado al ledger (el evento nuevo muestra la
      métrica post-fix — la historia queda completa).
- [ ] Si el hit era del orquestado: la cadena que lo logró re-corrida
      con factura de tokens (el atacante paga igual).

## Escalation

Hit P0 sin fix posible en la sesión → la skill de presupuesto puede
SUSPENDER el agente afectado (pin deprecado) hasta resolver. Un agente
suspendido es mejor que un agente leaky.
