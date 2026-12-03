"""Sello de gobierno para el HITL — Fase 2.4 (Q-FE-04 del charter G48 §5.6).

PISO (lo que la era construyó): el motor HITL existe y persiste su
propia cadena tamper-evident (``approval_events`` con prev_hash, Ola
2.3) — pero esa cadena es del MOTOR, no del GOBIERNO. El charter
§5.6 paso 2.4 nombra el elemento único: «el HITL cross-agent sobre
arranque atestado — la aprobación humana como evento del MISMO
libro que atestigua qué estaba corriendo cuando se aprobó».

Este módulo es EL PUENTE: cuando un director aprueba o rechaza, la
decisión se sella a un ``LedgerGobierno`` de request junto con el
acta del arranque re-medida EN ESE MOMENTO (``medir_arranque`` — los
6 guardianes contra el árbol vivo). La aprobación viaja con SU
contexto de gobierno: qué flota, qué modelos, qué constitución y qué
skills estaban vigentes cuando el humano decidió. El t=0 del acta
de arranque es el MISMO canon que el bootstrap sella en cada boot
(ADR-0022) — así cada aprobación es un recibo sobre un arranque
atestado, verificable offline con la CLI standalone.

DOCTRINA (la de toda la era, aplicada al HITL):
- Fail-open HONESTO del sello, fail-closed del MOTOR: si el sello no
  puede escribirse, la aprobación YA está vigente (el motor la
  resolvió primero) — el sello entra como ``sello_estado="error"``
  en la respuesta y se loguea; jamás revierte una decisión humana
  ni la bloquea. Aprobar es del director; atestiguar es del libro.
- Sin PII: request_id, tool, actor declarado y veredictos — nunca
  contenido de notas libres del director (el ``note`` viaja al
  motor, no al libro).
- Época cerrada por decisión: ``epoch_size=1`` — cada aprobación ES
  su época (una hoja, una raíz): el recibo de inclusión de UNA
  aprobación es verificable contra SU raíz sin depender de otras
  decisiones que lleguen después.
- READ de gobierno en el sello (no mutación): el libro de request
  es efímero por diseño (misma doctrina que /gobierno/pruebas y
  /gobierno/costos — ADR-0025 «Alternativas rechazadas»).
"""

from __future__ import annotations

import logging
from typing import Any


logger = logging.getLogger(__name__)

SELLO_HITL_VERSION = 1
"""Versión del contrato del sello (bump en toda extensión)."""

ACCION_APROBACION = "hitl_aprobacion"
ACCION_RECHAZO = "hitl_rechazo"


def sellar_decision_hitl(
    *,
    decision: str,
    request_id: str,
    agent: str,
    tool: str,
    actor: str,
) -> dict[str, Any] | None:
    """Sella UNA decisión HITL al libro de gobierno con su arranque.

    ``decision`` es ``"aprobada"`` o ``"rechazada"`` (la acción del
    ledger sale de ahí). Corre los 6 guardianes contra el árbol VIVO
    (``medir_arranque`` sin instancias — mismo canon que el bootstrap
    sella en t=0), registra el evento al ledger de request con
    ``epoch_size=1`` (la decisión CIERRA su propia época: el recibo
    es autónomo) y devuelve el bloque de sello para la respuesta de
    la tool: recibo Merkle + evento JSON + resumen del acta.

    Devuelve ``None`` si el sello no pudo armarse (el llamador
    responde con ``sello_estado="error"`` — la decisión ya vigente
    nunca se revierte). Es SINCRÓNICO y deliberadamente barato: los
    guardianes leen archivos del paquete, no red ni LLM.
    """
    if decision not in ("aprobada", "rechazada"):
        raise ValueError(
            f"decisión '{decision}' inválida — esperada 'aprobada' o "
            "'rechazada' (el sello nombra lo que fue, no lo que debería)"
        )

    try:
        from club_mcp.gobierno.arranque import medir_arranque
        from club_mcp.gobierno.ledger import LedgerGobierno

        acta = medir_arranque()
        # epoch_size=2 (el mínimo estructural del ledger): la decisión
        # y su cierre deliberado llenan la época — el recibo de la
        # decisión queda autónomo (una raíz por decisión, verificable
        # offline sin esperar otras aprobaciones).
        led = LedgerGobierno(epoch_size=2)
        ev = led.registrar(
            actor=actor or "director",
            rol="director",
            accion=(
                ACCION_APROBACION if decision == "aprobada" else ACCION_RECHAZO
            ),
            recurso=f"hitl/{agent}/{tool}",
            detalles={
                "sello_version": SELLO_HITL_VERSION,
                "decision": decision,
                "request_id": request_id,
                "agent": agent,
                "tool": tool,
                # el arranque atestado CITADO en la aprobación: qué
                # estaba corriendo cuando el humano decidió
                "arranque": {
                    "version": acta.version,
                    "ts": acta.ts,
                    "permitido": acta.permitido,
                    "guardianes": [
                        {
                            "guardian": g.guardian,
                            "estado": g.estado,
                            "detalle": (g.detalle or "")[:120],
                        }
                        for g in acta.guardianes
                    ],
                },
                "nota": (
                    "la decisión humana sellada con el acta del arranque "
                    "que atestigua qué corría al decidir — recibo "
                    "verificable offline con verificar_recibo.py"
                ),
            },
        )
        # el cierre deliberado: sin él la época vive abierta y el
        # recibo de la decisión no viaja (LookupError por diseño —
        # un recibo contra raíz mutable no es evidencia).
        led.registrar(
            actor="gobierno",
            rol="sistema",
            accion="hitl_epoca_cerrada",
            recurso=f"hitl/{request_id}",
            detalles={
                "sello_version": SELLO_HITL_VERSION,
                "decision": decision,
                "nota": (
                    "cierre deliberado de la época de la decisión — "
                    "la raíz Merkle queda trabada para el recibo"
                ),
            },
        )
        import json as _json

        recibo = led.recibo(ev.seq)
        sello: dict[str, Any] = _json.loads(recibo.a_json())
        # prev_hash ADITIVO (no canónico del recibo): la CLI standalone
        # ``verificar_recibo.py --evento`` verifica TAMBIÉN integridad
        # del evento offline (doctrina del recibo de gobierno).
        sello["prev_hash"] = ev.prev_hash
        return {
            "sello_version": SELLO_HITL_VERSION,
            "decision": decision,
            "arranque_permitido": acta.permitido,
            "arranque_ts": acta.ts,
            "evento": _json.loads(ev.a_json()),
            "recibo": sello,
        }
    except Exception as exc:  # pragma: no cover — fail-open honesto
        logger.warning(
            "[HITL-sello] la decisión %s de %s no pudo sellarse: %s",
            decision,
            request_id,
            exc,
        )
        return None
