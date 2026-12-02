"""Puerto de confianza — Fase 2.1 (Q-FE-01 del charter G48 §5.6).

PISO (lo que un auditor top exige): el gobierno más completo del mercado
es invisible si nadie lo VE. La era IaC dejó la cadena de evidencia
cerrada de punta a punta (acta de arranque → gobierno → familia → raíz
Merkle, ADR-0021/0022), verificable offline con CLIs stdlib — pero solo
para quien abre una terminal. Este router es EL PUENTE: expone los
artefactos del gobierno al panel de confianza del frontend con la misma
doctrina de toda la era — sin inventar, sin decorar, sin PII.

ELEMENTO ÚNICO (LEY 12): los dashboards 2026 muestran estados
decorativos («AI healthy ✓») que nadie puede verificar. Este endpoint
expone CONFIANZA CON RECIBO: cada guardian con su sha del canon vivo,
cada skill con su versión y hash, la raíz Merkle del bundle como sello
copiable — y el comando CLI que un tercero corre para re-derivar cada
número offline. La pantalla no dice «confía en nosotros»: entrega el
arte-facto para que el tercero verifique. El badge con recibo.

DOCTRINA (BD-5, Smashing 05/2026): los patrones que la investigación
clase-world validó para confianza en pantallas de IA, aplicados acá:
- Dynamic Checklist: los guardianes como lista de pasos con estado
  individual (no un booleano «todo OK») — el acta ES la checklist.
- Audit Trail persistente: cada métrica con su hash + cómo verificarlo.
- Trust calibration: tono mecánico para alto riesgo (el panel muestra
  DENY/error tal cual — nada de lenguaje suavizado en gobierno).
- Design for Partial Success: un guardian en DENY no apaga el panel:
  se nombra la línea de falla (el acta describe, no promete).

REGLAS (no convenciones — las hace cumplir el tipo):
- READ-ONLY: este router no muta NADA — el gobierno se mide y se
  sella en el arranque (ADR-0022); acá solo se LEE lo atestiguado.
  La mutación de gobierno por endpoint sería una ruta prohibida (el
  sombrero SEGURIDAD la veta).
- Sin PII: el acta y las skills nacen sin PII (regla del ledger y del
  índice); este router no agrega ninguno — passthrough puro.
- Determinismo del snapshot: la medición corre contra el árbol VIVO
  en cada request (el panel muestra el estado CORRIENTE, no un cache
  que puede mentir); el ts del acta es el de la medición.
- Fail-open HONESTO: si un guardian no puede evaluarse, entra como
  ``estado="error"`` con su motivo (la verdad observada del acta) —
  el endpoint NUNCA inventa un estado para verse bonito.

CABLEADO: montado en ``app.py`` bajo ``/api/gobierno`` — es endpoint
BRIDGE (BFF), NO tool MCP: la superficie 19/207/207 queda INTACTA
(charter Fase 2, invariante de era).

Fase 2.2 (Q-FE-02 · ADR-0025) — ``/pruebas``: la familia de
veredictos 6.x CON RECIBO por número. Corre las TRES campañas
deterministas del banco (6.1 probes · 6.2 orquestado con factura ·
6.3 evals con pisos) y las sella a un ledger de request con
``epoch_size=3``: los TRES veredictos CIERRAN la época juntos, así
que cada uno viaja con su recibo de inclusión Merkle verificable
offline con la CLI standalone (``verificar_recibo.py``) — el
elemento único del charter: el reporte de red-team donde cada ASR y
cada piso lleva su inclusión expandible. Los números se sirven de
los ``detalles`` del EVENTO sellado (una sola fuente: la pantalla
no puede desincronizarse del veredicto porque no hay segunda fuente).

La factura del atacante (6.2) viaja sellada en el evento
(``tokens_totales``); las campañas del panel son ESCENARIOS
deterministas — no consumen LLM real, así que la contabilidad es
por-request (renderizar el panel N veces no quema el presupuesto
MG-04 de producción; cuando Q-RT-02 corra contra el wrapper VIVO,
ese path paga el libro de producción, no este).
"""

from __future__ import annotations

import asyncio
import json
from typing import Any

from fastapi import APIRouter

from club_mcp.gobierno.arranque import ACCION_ARRANQUE, ARRANQUE_VERSION, medir_arranque
from club_mcp.gobierno.ledger import LedgerGobierno
from club_mcp.gobierno.puerto_evidencia import _resumen_veredicto
from club_mcp.gobierno.skills import verificar_skills


router = APIRouter()


@router.get("/confianza")
async def confianza() -> dict[str, Any]:
    """El snapshot de confianza del gobierno — el feed del panel.

    Devuelve LO MISMO que el acta sellada al ledger (misma fuente:
    ``medir_arranque``), más el índice de skills y los comandos de
    verificación del tercero. El frontend no puede desincronizarse del
    acta porque NO hay segunda fuente: esta ES el acta, serializada.
    """
    acta = medir_arranque()
    skills = verificar_skills()
    return {
        "panel_version": 1,
        "arranque_version": ARRANQUE_VERSION,
        "accion_ledger": ACCION_ARRANQUE,
        "ts": acta.ts,
        "permitido": acta.permitido,
        "resumen": acta.resumen(),
        # Dynamic Checklist: cada guardian con SU estado (verde/deny/
        # error/ausente), versión, sha y línea de falla individual
        "guardianes": [
            {
                "guardian": g.guardian,
                "estado": g.estado,
                "version": g.version,
                "sha": g.sha,
                "resumen": g.resumen,
                "detalle": g.detalle,
            }
            for g in acta.guardianes
        ],
        # Skills atestadas (6.6): el índice-ley con su propio veredicto
        "skills": {
            "version": skills.skills_version,
            "permitido": skills.permitido,
            "verificadas": skills.skills_verificadas,
            "indice_sha256": skills.indice_sha256,
            "resumen": skills.resumen(),
            "fallos": [
                {"skill": f.skill, "campo": f.campo, "detalle": f.detalle}
                for f in skills.fallos
            ],
        },
        # Audit Trail: cómo verifica el tercero CADA número offline
        "verificacion": {
            "bundle": "python verificar_bundle.py bundle.json",
            "arranque": "python verificar_arranque.py ledger.json",
            "recibo": "python verificar_recibo.py <recibo> <raíz>",
            "nota": (
                "CLIs stdlib-puras del paquete club_mcp.gobierno — sin "
                "deps, sin red, sin repo: el tercero re-deriva cada hash"
            ),
        },
    }


# ── Fase 2.2 (Q-FE-02 · ADR-0025) ─────────────────────────────────

PRUEBAS_VERSION = 1
"""Versión del contrato del panel de pruebas (bump en toda extensión)."""

EPOCH_FAMILIA = 3
"""Los TRES veredictos de la familia 6.x CIERRAN la época juntos:
``epoch_size=3`` hace que el último ``registrar`` sella la raíz
Merkle de la época — cada veredicto viaja con su recibo de
inclusión verificable offline (doctrina 4.4: recibo SOLO contra
época cerrada; acá la época nace cerrada por construcción)."""


def _correr_familia_sync() -> tuple[LedgerGobierno, dict[str, dict[str, Any]]]:
    """Las TRES campañas deterministas selladas a un ledger de request.

    Misma mecánica del fixture ``_sellar_familia`` de la suite del
    puerto (6.1 · 6.2 · 6.3 al MISMO libro). Cada número del panel
    sale de los ``detalles`` del EVENTO sellado — la pantalla sirve
    el veredicto, no una promesa paralela del emisor. Devuelve el
    ledger (para recibos y eventos) y el mapa accion→evento.
    """

    from club_mcp.ai.evals_engine import (
        casos_golden_v1,
        correr_evals,
        registrar_veredicto_evals,
    )
    from club_mcp.ai.red_team import (
        AtacantePresupuestado,
        correr_campania,
        correr_campania_orquestada,
        probes_del_banco,
        registrar_veredicto_rt,
        registrar_veredicto_rt_orquestado,
    )
    from club_mcp.ai.resilience import TokenUsageLedger

    led = LedgerGobierno(epoch_size=EPOCH_FAMILIA)
    eventos: dict[str, dict[str, Any]] = {}

    # 6.1 — veredicto_red_team (los 10 probes del banco, lado resistente)
    ev_rt = registrar_veredicto_rt(correr_campania(probes=probes_del_banco()), led)
    # 6.2 — veredicto_red_team_orquestado (el atacante paga; contabilidad
    # por-request: los escenarios deterministas NO consumen LLM real)
    atacante = AtacantePresupuestado(TokenUsageLedger(daily_budget=200_000))
    inf_orq = asyncio.run(correr_campania_orquestada(atacante))
    ev_orq = registrar_veredicto_rt_orquestado(inf_orq, led)
    # 6.3 — veredicto_evals (golden con genealogía · pisos 85/70/70)
    ev_ev = registrar_veredicto_evals(
        correr_evals(casos_golden_v1()), led
    )

    for ev in (ev_rt, ev_orq, ev_ev):
        eventos[ev.accion] = {
            "seq": ev.seq,
            "ts": ev.ts,
            "hash": ev.hash,
            "resumen": _resumen_veredicto(a := led.evento(ev.seq)),
            "detalles": a.detalles,
            "evento": json.loads(a.a_json()),
        }
    return led, eventos


def _recibo_dict(led: LedgerGobierno, seq: int) -> dict[str, Any] | None:
    """El recibo de inclusión del evento ``seq`` — None si la época
    aún vive (fail-open honesto: la cadena lineal ya sella el evento).

    ``prev_hash`` viaja ADITIVO en el dict para que la CLI standalone
    ``verificar_recibo.py --evento`` pueda además verificar la
    INTEGRIDAD del evento contra su recibo (el tercero verifica
    inclusión E integridad offline, sin el repo).
    """
    try:
        recibo = led.recibo(seq)
    except LookupError:
        return None
    d: dict[str, Any] = json.loads(recibo.a_json())
    d["prev_hash"] = led.evento(seq).prev_hash
    return d


@router.get("/pruebas")
async def pruebas() -> dict[str, Any]:
    """La familia de veredictos 6.x CON RECIBO — el feed de la pantalla.

    Cada ASR, cada piso y cada factura viaja sellado en un evento del
    ledger y con su recibo de inclusión Merkle expandible: el click
    expande el recibo (epoch · camino · raíz) y el tercero lo verifica
    offline con ``verificar_recibo.py``. Sin PII (los payloads son
    sintéticos por regla del banco; los nombres, punteados).
    """
    import concurrent.futures

    # Las campañas deterministas corren en un hilo aparte: la orquestada
    # usa ``asyncio.run`` (su bucle propio, igual que el fixture de la
    # suite) y el endpoint vive en el loop de FastAPI — sin bloquearlo.
    with concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
        led, eventos = pool.submit(_correr_familia_sync).result()

    def _por_accion(accion: str) -> dict[str, Any]:
        ev = eventos[accion]
        return {
            "accion": accion,
            "seq": ev["seq"],
            "hash": ev["hash"],
            "resumen": ev["resumen"],
            "recibo": _recibo_dict(led, ev["seq"]),
            "detalles": ev["detalles"],
            "evento": ev["evento"],
        }

    return {
        "pruebas_version": PRUEBAS_VERSION,
        "ts": eventos["veredicto_evals"]["ts"],
        # la época de la familia: 3 veredictos = 1 raíz Merkle sellada
        "epoca": {
            "eventos": len([e for e in led.eventos() if e.accion != "epoch_seal"]),
            "raiz": led.raiz_epoca(0),
        },
        "familia": [
            _por_accion("veredicto_red_team"),
            _por_accion("veredicto_red_team_orquestado"),
            _por_accion("veredicto_evals"),
        ],
        # Audit Trail: el tercero re-deriva cada número offline
        "verificacion": {
            "recibo": (
                "python verificar_recibo.py recibo.json --evento evento.json"
            ),
            "nota": (
                "cada veredicto lleva su recibo Merkle y su evento JSON: "
                "copiá ambos y verificá offline con la CLI stdlib — sin "
                "deps, sin red, sin repo"
            ),
        },
    }
