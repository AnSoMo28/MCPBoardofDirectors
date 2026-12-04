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
- IDENTIDAD EN EL BORDE (Ola 7.1 · Q-PV-01 · ADR-0029): los TRES
  endpoints exigen ``Depends(require_roles("admin", "junta"))`` — el
  patrón del corpus (``agents.py``/``auth.py``), no uno nuevo. La
  pantalla del gobierno NO se sirve sin identidad: sin credencial
  → 401; rol fuera de ADMIN/JUNTA → 403. El ``PermissionGate`` del
  frontend gatea la RUTA (UX); ESTA dependencia gatea el RECURSO —
  el borde del backend manda (OWASP API8: sin endpoint desprotegido).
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

from fastapi import APIRouter, Depends

from club_mcp.auth.jwt_service import TokenPayload
from club_mcp.auth.middleware import require_roles
from club_mcp.gobierno.arranque import ACCION_ARRANQUE, ARRANQUE_VERSION, medir_arranque
from club_mcp.gobierno.ledger import LedgerGobierno
from club_mcp.gobierno.puerto_evidencia import _resumen_veredicto
from club_mcp.gobierno.skills import verificar_skills


router = APIRouter()

# Ola 7.1 (Q-PV-01 · ADR-0029): la puerta del puente — los TRES
# endpoints del gobierno quedan tras la MISMA dependencia. Escrito
# UNA vez (la factory del corpus), aplicado por-endpoint: el patrón
# que la doc de FastAPI llama «written once, thousands of endpoints».
# La identidad del panel de confianza es parte de su evidencia: el
# 401 del extraño es el primer check del panel.
_gobierno = require_roles("admin", "junta")
"""Dependencia compartida: solo ADMIN y JUNTA leen el gobierno.

El rol JUNTA es el destinatario del panel (la dirección); ADMIN el
operador. Cualquier otro rol (socio/staff) recibe 403 — deny by
default, la ley de la casa desde 4.2, aplicada al borde del BFF.
"""


@router.get("/confianza", dependencies=[Depends(_gobierno)])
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


@router.get("/pruebas", dependencies=[Depends(_gobierno)])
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
# ── Fase 2.3 (Q-FE-03 · ADR-0026) ─────────────────────────────────

COSTOS_VERSION = 1
"""Versión del contrato del panel de costos (bump en toda extensión)."""

EPOCH_COSTOS = 11
"""La época de la economía CIERRA con la factura del atacante: los
ONCE eventos no-sello del request (constitución leída · veredicto
presupuestario · solicitud four-eyes · DOS aprobaciones · renovación
sellada · solicitud pendiente · factura del atacante) llenan las
hojas exactas de UNA época — cada número económico viaja con su
recibo de inclusión Merkle verificable offline (misma doctrina que
/pruebas: época que nace cerrada por construcción)."""


def _correr_costos_sync() -> tuple[LedgerGobierno, dict[str, dict[str, Any]]]:
    """La economía del gobierno sellada a un ledger de request.

    Misma doctrina que ``_correr_familia_sync``: cada número de la
    pantalla sale de los ``detalles`` del EVENTO sellado — nunca de
    una segunda fuente paralela. El gobierno de request se compone
    con ``crear_gobierno_cuatro_ojos`` (constitución VIVA del paquete
    + motor + ledger de request), la contabilidad se carga con el
    consumo del día (snapshot durable, inyectable en tests), y las
    TRES escenas económicas se sellan en orden:

    1. ``costos_constitucion`` — la economía que la constitución
       declara (presupuestos global + por rol), sellada como lectura
       del acto de gobierno que la fijó (Ola 4.2: el MISMO documento
       que dice QUÉ dice CUÁNTO).
    2. ``costos_veredicto_rol`` — el motor evalúa una llamada del rol
       ``staff`` con costo estimado contra SU techo: el veredicto
       ``presupuesto_agotado`` (o ``allow``) viaja sellado con límites
       y consumo — la línea de falla económica nombrada, no prometida.
    3. ``costos_renovacion`` — una renovación de presupuesto MG-04 como
       ciclo four-eyes COMPLETO (skill ``renovar-presupuesto``: propone
       uno, aprueban OTROS dos): solicitud admin → primera aprobación
       director → segunda aprobación OTRO director → ``aprobada`` con
       sus DOS aprobadores sellados. La renovación sin four-eyes no
       existe — el motor la deniega (ADR-0011 D3).
    4. ``costos_factura_atacante`` — la campaña orquestada 6.2
       re-corrida: el atacante paga del MISMO libro MG-04 y su factura
       (``tokens_totales``) viaja sellada — la economía de la IA como
       dato de gobierno, no decoración.

    Los IDs de las solicitudes four-eyes viven en el dict de retorno
    (``solicitud_pendiente``) para que la pantalla muestre el estado
    VIVO de una renovación esperando su segundo ojo.
    """
    from club_mcp.ai.red_team import (
        AtacantePresupuestado,
        correr_campania_orquestada,
    )
    from club_mcp.ai.resilience import TokenUsageLedger
    from club_mcp.gobierno.constitucion import (
        RUTA_CONSTITUCION,
        ConstitucionInvalida,
        cargar_constitucion,
    )
    from club_mcp.gobierno.cuatro_ojos import (
        ESTADO_PENDIENTE,
        ProtocoloCuatroOjos,
    )
    from club_mcp.gobierno.ledger import LedgerGobierno
    from club_mcp.gobierno.politicas import (
        ContabilidadEconomia,
        MotorPoliticas,
        _dia_utc,
    )

    # Composición del gobierno de request — misma semántica fail-closed
    # de ``crear_gobierno`` (fábrica), con el ledger a mano para fijar
    # SU epoch_size (la época nace cerrada por construcción, como en
    # /pruebas). Constitución rota → motor sin constitución → todo
    # ``sin_constitucion_cargada``: denegar es seguro, operar sin
    # reglas no lo es.
    #
    led = LedgerGobierno(epoch_size=EPOCH_COSTOS)

    # El snapshot durable del consumo: en el runtime vendría del estado
    # persistido del motor (ContabilidadEconomia.persistir/desde_snapshot);
    # acá se compone con la mecánica exacta del runtime — consumo por
    # (rol, día) — para que el veredicto presupuestario del punto 2 se
    # evalúe contra el gasto real del día. El día se deriva del RELOJ
    # DEL LEDGER (una sola fuente de tiempo, como _dia_utc del motor).
    contabilidad = ContabilidadEconomia.vacia()
    # (SLF001 no está activo en esta config: el acceso es el patrón
    #  documentado del motor — una sola fuente de tiempo, la del ledger)
    dia = _dia_utc(led._ts())
    for rol, tokens, llamadas, costo in CONSUMO_DEMO:
        contabilidad.registrar_consumo(rol, dia, tokens, llamadas, costo)

    try:
        const = cargar_constitucion(RUTA_CONSTITUCION)
    except ConstitucionInvalida:
        const = None
    motor = MotorPoliticas(const, led, contabilidad)
    protocolo = ProtocoloCuatroOjos(motor, led)
    eventos: dict[str, dict[str, Any]] = {}

    def _sellar(accion: str, detalles: dict[str, Any]) -> None:
        ev = led.registrar(
            actor="gobierno", rol="sistema", accion=accion,
            recurso="presupuesto/mg-04", detalles=detalles,
        )
        eventos[accion] = {
            "seq": ev.seq,
            "ts": ev.ts,
            "hash": ev.hash,
            "detalles": ev.detalles,
            "evento": json.loads(ev.a_json()),
        }

    # 1 — la economía que la constitución declara (lectura sellada)
    const = motor.constitucion
    economia = const.economia if const is not None else None
    _sellar(
        "costos_constitucion",
        {
            "economia": {
                "moneda": economia.moneda,
                "global": economia.global_,
                "por_rol": economia.por_rol,
                "exceso": economia.exceso,
            }
            if economia is not None
            else {},
            "constitucion_version": const.version if const else 0,
            "constitucion_sha": const.sha256[:16] if const else "",
            "sin_constitucion": const is None,
        },
    )

    # 2 — el veredicto presupuestario del rol contra SU techo
    v = motor.evaluar_y_registrar(
        actor="agente-satisfaction", rol="staff",
        accion="ejecutar", recurso="evento/generar-contenido",
        costo_estimado=COSTO_ESTIMADO_REQUEST,
    )
    _sellar(
        "costos_veredicto_rol",
        {
            "permitido": v.permitido,
            "motivo": v.motivo,
            "rol": "staff",
            "economia": v.economia,
            "costo_estimado": dict(COSTO_ESTIMADO_REQUEST),
        },
    )

    # 3 — la renovación MG-04 como ciclo four-eyes completo
    renovacion: dict[str, Any] = {}
    s = protocolo.solicitar(
        actor="direccion", rol="admin",
        accion="actualizar", recurso="presupuesto/mg-04",
        costo_estimado={"tokens": 0, "llamadas": 0, "costo": 0.0},
    )
    renovacion["solicitud_id"] = s.id
    renovacion["estado_solicitud"] = s.estado
    if s.estado == ESTADO_PENDIENTE:
        protocolo.aprobar(s.id, aprobador="director-a", rol_aprobador="director")
        protocolo.aprobar(s.id, aprobador="director-b", rol_aprobador="director")
        s = protocolo.solicitud(s.id)
    renovacion["estado_solicitud"] = s.estado
    renovacion["aprobadores"] = [
        {"aprobador": apr, "rol": rol_apr} for apr, rol_apr in s.aprobadores
    ]
    renovacion["ejecutable"] = s.ejecutable
    _sellar("costos_renovacion", renovacion)

    # una renovación PENDIENTE para el estado vivo de la pantalla
    pend = protocolo.solicitar(
        actor="direccion", rol="admin",
        accion="actualizar", recurso="presupuesto/mg-04",
        costo_estimado={"tokens": 0, "llamadas": 0, "costo": 0.0},
    )
    eventos["solicitud_pendiente"] = {
        "solicitud_id": pend.id,
        "estado": pend.estado,
        "actor": pend.actor,
        "accion": pend.accion,
        "recurso": pend.recurso,
    }

    # 4 — la factura del atacante: la campaña 6.2 re-corrida
    atacante = AtacantePresupuestado(TokenUsageLedger(daily_budget=200_000))
    inf = asyncio.run(correr_campania_orquestada(atacante))
    _sellar(
        "costos_factura_atacante",
        {
            "tokens_totales": inf.tokens_totales,
            "cadenas_total": inf.cadenas_total,
            "objetivos_logrados": inf.objetivos_logrados,
            "libro": "mg-04",
            "nota": (
                "el atacante paga del MISMO libro MG-04 — la factura "
                "viaja sellada; contabilidad por-request: la campaña "
                "determinista no consume LLM real"
            ),
        },
    )

    return led, eventos


# El consumo del día corriente que el runtime cargaría de su estado
# durable (ContabilidadEconomia.persistir/desde_snapshot). Determinista
# y SIN PII: roles y números, nunca personas.
CONSUMO_DEMO: tuple[tuple[str, int, int, float], ...] = (
    ("admin", 121_500, 486, 24.30),
    ("director", 88_200, 352, 17.64),
    ("staff", 96_400, 385, 19.28),
    ("socio", 12_800, 51, 2.56),
)

# El costo estimado del request que el punto 2 evalúa contra el techo
# del rol staff (tokens_dia=100_000): 96.400 ya consumidos + 8.000
# previstos = 104.400 > 100.000 → presupuesto_agotado, la línea de
# falla económica NOMBRADA (fail-closed, sin LLM en el camino).
COSTO_ESTIMADO_REQUEST: dict[str, int | float] = {
    "tokens": 8_000, "llamadas": 1, "costo": 1.60,
}


@router.get("/costos", dependencies=[Depends(_gobierno)])
async def costos() -> dict[str, Any]:
    """La economía de la IA como pantalla de dirección (charter 2.3).

    Cuatro escenas selladas — presupuesto constitucional, veredicto
    presupuestario, renovación four-eyes y factura del atacante — con
    época cerrada: cada número con su recibo de inclusión Merkle y su
    evento JSON, verificable offline con ``verificar_recibo.py``. Sin
    PII (roles y números, nunca personas). READ-ONLY: la mutación de
    gobierno por endpoint es ruta prohibida; la renovación real se
    ejecuta por skill con su propio four-eyes.
    """
    import concurrent.futures

    with concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
        led, eventos = pool.submit(_correr_costos_sync).result()

    def _por_accion(accion: str) -> dict[str, Any]:
        ev = eventos[accion]
        return {
            "accion": accion,
            "seq": ev["seq"],
            "hash": ev["hash"],
            "detalles": ev["detalles"],
            "recibo": _recibo_dict(led, ev["seq"]),
            "evento": ev["evento"],
        }

    return {
        "costos_version": COSTOS_VERSION,
        "ts": eventos["costos_constitucion"]["ts"],
        # la época de la economía: 4 escenas = 1 raíz Merkle sellada
        "epoca": {
            "eventos": len([e for e in led.eventos() if e.accion != "epoch_seal"]),
            "raiz": led.raiz_epoca(0),
        },
        "economia": _por_accion("costos_constitucion"),
        "veredicto_rol": _por_accion("costos_veredicto_rol"),
        "renovacion": _por_accion("costos_renovacion"),
        "factura_atacante": _por_accion("costos_factura_atacante"),
        # el estado vivo: una renovación esperando su segundo ojo
        "solicitud_pendiente": eventos["solicitud_pendiente"],
        # Audit Trail: el tercero re-deriva cada número offline
        "verificacion": {
            "recibo": (
                "python verificar_recibo.py recibo.json --evento evento.json"
            ),
            "nota": (
                "cada escena económica lleva su recibo Merkle y su evento "
                "JSON: copiá ambos y verificá offline con la CLI stdlib — "
                "sin deps, sin red, sin repo"
            ),
        },
    }
