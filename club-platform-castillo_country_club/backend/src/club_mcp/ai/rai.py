"""RAI como código sellado — Ola 5.4 (Q-IAC-04, ADR-0017).

PISO (lo que el charter §5.5 paso 5.4 exige): el manifest RAI con
los 7 pilares (accountability, transparencia, privacidad, seguridad,
fairness, robustez, auditoría) mapeados a NIST AI RMF
(Gobernar/Mapear/Medir/Gestionar), cada pilar como política
EJECUTABLE verificable en CI — no un PDF de compliance.

ELEMENTO ÚNICO (LEY 12): **RAI COMO CÓDIGO SELLADO** — cada pilar
del manifest produce un veredicto medible en el MISMO ledger de
gobierno (no un dashboard aparte): la plataforma puede demostrar
offline, con recibo sellado, que su IA está gobernada por los 7
pilares. El compliance portable que la Ola 4.4 hizo para el
gobierno, ahora para la ética. En diez mil repos la RAI es un
documento; aquí cada pilar nombra su EVIDENCIA VIVA en el árbol y
la verificación la consulta — un pilar sin evidencia ejecutable es
una declaración, y las declaraciones no votan (misma ley que F03:
la falsa reflexión como vector — la falsa compliance también lo es).

La evaluación NO se autodeclara: se DEMUESTRA. Cada pilar declara
la fuente de evidencia (módulo vivo de las Olas 4-5) y la función
verificadora la CONSULTA: (1) que el símbolo exista (la evidencia
citada no puede morir en un refactor silencioso), (2) que el
veredicto de esa evidencia esté VERDE hoy. El pilar 1
(accountability) exige además que cada agente de la flota tenga
dueño declarado y presupuesto — el censo del manifest 5.1 ya lo
sabe, el pilar lo hace VOTO.

Mapeo NIST AI RMF (búsqueda dirigida #15 — la fuente primaria es
la ficha F15; el AI RMF aporta el ciclo Gobernar/Mapear/Medir/
Gestionar que el charter ordena): GOBERNAR = accountability +
auditoría (quién responde, con qué libro) · MAPEAR = la flota del
manifest con su riesgo por agente (qué IA existe, para qué) ·
MEDIR = robustez (evidencia golden/circuitos) + fairness (el juez
con hard-gate determinista) · GESTIONAR = seguridad (constitución
default-DENY + four-eyes) + privacidad (detector PII + política
KG) + transparencia (pins sin alias flotantes).

REGLAS (no convenciones):
- Editar cualquier pilar exige bump de ``RAI_VERSION`` — el
  guardian extiende su línea de falla a este manifest (el diff se
  nombra: pilar+campo).
- Determinismo total: canon de claves ordenadas (misma función que
  la constitución, el manifest y el registry), sin reloj, sin red,
  sin LLM en el camino de decisión.
- Sin PII: nombres canónicos de módulos, hashes y veredictos —
  nada de socios.
- La evidencia es una REFERENCIA IMPORTABLE (módulo+símbolo), no
  una copia: el pilar cita al módulo vivo; si el módulo muere o su
  veredicto se apaga, el pilar falla NOMBRANDO la evidencia perdida.

Cableado: ``bootstrap.py`` añade el cuarto bloque guardian tras
flota+registry+memoria; el gate de CI (test_rai.py) hace fallar el
pipeline. La superficie MCP NO se toca: 19/207/207 intacta.
"""

from __future__ import annotations

import hashlib
import importlib
from dataclasses import dataclass, field
from typing import Any

from club_mcp.gobierno.ledger import canon


# ── Versión del manifest RAI ──────────────────────────────────────

RAI_VERSION = 1
"""Bump OBLIGATORIO en todo edit de pilares o evidencia (mismo
contrato que MANIFEST/REGISTRY/MEMORIA_VERSION — el guardian nombra
el diff)."""

# ── El ciclo NIST AI RMF (anclaje del mapeo) ──────────────────────

RMF_GOBERNAR = "gobernar"
RMF_MAPEAR = "mapear"
RMF_MEDIR = "medir"
RMF_GESTIONAR = "gestionar"

FUNCIONES_RMF: tuple[str, ...] = (
    RMF_GOBERNAR,
    RMF_MAPEAR,
    RMF_MEDIR,
    RMF_GESTIONAR,
)
"""El ciclo del NIST AI RMF 1.0 (GOVERN/MAP/MEASURE/MANAGE,
ficha F15 §anclaje): cada pilar declara a cuál alimenta — un pilar
que no alimenta ninguna función del ciclo es ornamento."""


# ── Contrato de un pilar ──────────────────────────────────────────


@dataclass(frozen=True)
class PilarRAI:
    """El contrato ejecutable de UN pilar de RAI ante el gobierno.

    ``nombre`` es el pilar del charter (los 7); ``funcion_rmf`` la
    función del ciclo NIST que alimenta; ``declaracion`` el
    compromiso en una frase (legible por un humano — F02: ~16
    principios legibles bastan para gobernar comportamiento); y
    ``evidencias`` el registro módulo→símbolos del árbol que
    DEMUESTRA el compromiso: cada símbolo debe existir Y estar
    verde al verificarse. Una lista vacía es un pilar declarativo:
    fallo por construcción (la falsa compliance como vector).
    """

    nombre: str
    funcion_rmf: str
    declaracion: str
    evidencias: dict[str, tuple[str, ...]] = field(default_factory=dict)

    def a_dict(self) -> dict[str, Any]:
        return {
            "nombre": self.nombre,
            "funcion_rmf": self.funcion_rmf,
            "declaracion": self.declaracion,
            "evidencias": {mod: list(simbolos) for mod, simbolos in self.evidencias.items()},
        }


# ── Los 7 pilares (charter §5.5 paso 5.4) ─────────────────────────
#
# Cada evidencia es un símbolo VIVO del árbol, verificado por
# existencia + veredicto en ``verificar_rai()``. Los módulos citados:
#   gobierno/constitucion.py    — la constitución ejecutable (4.2)
#   gobierno/cuatro_ojos.py     — four-eyes (ADR-0012)
#   gobierno/ledger.py          — el libro append-only (4.1)
#   gobierno/puerto_evidencia.py— el bundle Merkle (4.4)
#   gobierno/verificar_bundle.py— la CLI del tercero (4.4)
#   ai/manifest.py + guardian.py— la flota registrada (5.1)
#   ai/model_registry.py        — pines + promoción con acta (5.2)
#   ai/memoria.py               — PII vetada + KG con ley (5.3)
#   ai/resilience.py            — circuitos + degradación honesta (G12)
#   ai/llm_judge.py             — el juez con hard-gate determinista

PILARES: tuple[PilarRAI, ...] = (
    PilarRAI(
        nombre="accountability",
        funcion_rmf=RMF_GOBERNAR,
        declaracion=(
            "cada agente de la flota tiene dueño declarado, presupuesto "
            "y nivel de aprobación por tool — nadie opera anónimo"
        ),
        evidencias={
            "club_mcp.ai.manifest": (
                "FLOTA",
                "AgenteSpec",
                "NIVELES_APROBACION",
            ),
            "club_mcp.hitl.approval_engine": ("ApprovalEngine",),
        },
    ),
    PilarRAI(
        nombre="transparencia",
        funcion_rmf=RMF_GESTIONAR,
        declaracion=(
            "todo modelo corre sobre un pin versionado registrado — "
            "alias flotantes (latest/stable) vetados por construcción"
        ),
        evidencias={
            "club_mcp.ai.model_registry": (
                "REGISTRY",
                "resolver",
                "_ALIAS_PROHIBIDOS",
            ),
        },
    ),
    PilarRAI(
        nombre="privacidad",
        funcion_rmf=RMF_GESTIONAR,
        declaracion=(
            "PII prohibida en memoria permanente (detector determinista "
            "fail-closed) y cada categoría de conocimiento con nivel de "
            "acceso y retención declarados"
        ),
        evidencias={
            "club_mcp.ai.memoria": (
                "detectar_pii",
                "POLITICA_KG",
                "verificar_memoria",
            ),
        },
    ),
    PilarRAI(
        nombre="seguridad",
        funcion_rmf=RMF_GESTIONAR,
        declaracion=(
            "decisión ANTES de ejecución con constitución default-DENY y "
            "four-eyes para los actos de costo/riesgo"
        ),
        evidencias={
            "club_mcp.gobierno.constitucion": ("cargar_constitucion",),
            "club_mcp.gobierno.cuatro_ojos": ("ProtocoloCuatroOjos",),
            "club_mcp.gobierno.politicas": ("MotorPoliticas",),
        },
    ),
    PilarRAI(
        nombre="fairness",
        funcion_rmf=RMF_MEDIR,
        declaracion=(
            "la evaluación de respuestas pasa por un juez con hard-gate "
            "determinista — el LLM no puede absolver lo que la rúbrica "
            "reprobó"
        ),
        evidencias={
            "club_mcp.ai.llm_judge": (
                "evaluate_rubric",
                "RubricVerdict",
            ),
        },
    ),
    PilarRAI(
        nombre="robustez",
        funcion_rmf=RMF_MEDIR,
        declaracion=(
            "circuit breaker + degradación honesta al fallback local + "
            "presupuesto por request — el fallo se degrade, nunca se "
            "oculte"
        ),
        evidencias={
            "club_mcp.ai.resilience": (
                "CircuitBreaker",
                "OllamaFallback",
                "ResilientClaudeService",
            ),
        },
    ),
    PilarRAI(
        nombre="auditoria",
        funcion_rmf=RMF_GOBERNAR,
        declaracion=(
            "todo veredicto se sella al ledger append-only con épocas "
            "Merkle y el tercero verifica offline con la CLI del bundle"
        ),
        evidencias={
            "club_mcp.gobierno.ledger": (
                "LedgerGobierno",
                "EventoGobierno",
            ),
            "club_mcp.gobierno.puerto_evidencia": ("BundleEvidencia",),
            "club_mcp.gobierno.verificar_bundle": (
                "verificar_bundle",
                "main",
            ),
        },
    ),
)

NOMBRES_PILARES: tuple[str, ...] = tuple(p.nombre for p in PILARES)
"""Los 7 del charter, en orden fijo — el censo del gate de CI."""


# ── Export canónico y sellado ─────────────────────────────────────


def rai_a_dict() -> dict[str, Any]:
    """El manifest completo como dict canónico (export portable)."""
    return {
        "version": RAI_VERSION,
        "funciones_rmf": list(FUNCIONES_RMF),
        "pilares": [p.a_dict() for p in PILARES],
    }


def rai_a_json() -> str:
    """Canon JSON del manifest RAI — determinista (claves ordenadas)."""
    return canon(rai_a_dict())


def sha256_rai() -> str:
    """Sellado sha256 del manifest RAI (misma ley que manifest 5.1)."""
    return hashlib.sha256(rai_a_json().encode("utf-8")).hexdigest()


# ── La evaluación: cada pilar DEMUESTRA su evidencia ──────────────


@dataclass(frozen=True)
class FalloRAI:
    """Una violación del manifest RAI, NOMBRADA (pilar+campo)."""

    pilar: str
    campo: str
    detalle: str


ACCION_VEREDICTO_RAI = "veredicto_rai"


def _simbolos_vivos(modulo: str, simbolos: tuple[str, ...]) -> list[str]:
    """Importa el módulo y devuelve los símbolos QUE EXISTEN.

    El import fallido NO se silencia: devuelve [] — un módulo de
    evidencia que no importe es evidencia MUERTA, y el pilar falla
    nombrándolo (fail-closed; sin excepciones al camino de decisión).
    """
    try:
        mod = importlib.import_module(modulo)
    except ImportError:
        return []
    return [s for s in simbolos if hasattr(mod, s)]


# Los verificadores por pilar: cada uno devuelve lista de fallos.
# Firman () -> list[FalloRAI] para que el gate pueda llamarlos por
# nombre (misma línea de falla individual que verificar_registry).


def _verificar_accountability() -> list[FalloRAI]:
    """Pilar 1: la flota entera con dueño y niveles vivos.

    Consulta el manifest 5.1 VIVO: cada agente debe declarar dueño
    (el default cuenta — es una decisión, no un vacío) y todas sus
    tools con nivel de aprobación de los 4 vivos del árbol. La
    validez estructural ya la clava AgenteSpec.__post_init__; este
    pilar la vuelve VOTO de RAI (el censo miente si un agente nace
    sin dueño).
    """
    fallos: list[FalloRAI] = []
    try:
        from club_mcp.ai.manifest import FLOTA, NIVELES_APROBACION
    except ImportError:
        return [
            FalloRAI(
                pilar="accountability",
                campo="evidencia",
                detalle=(
                    "el manifest de flota (5.1) no importa — la "
                    "evidencia del pilar murió (restaurar o re-mapear "
                    "+ bump RAI_VERSION)"
                ),
            )
        ]
    for agente in FLOTA:
        if not agente.dueño:
            fallos.append(
                FalloRAI(
                    pilar="accountability",
                    campo="dueño",
                    detalle=(
                        f"agente '{agente.nombre}' sin dueño declarado — "
                        "nadie responde por él (declararlo + bump "
                        "MANIFEST_VERSION)"
                    ),
                )
            )
        for tool, nivel in agente.tools.items():
            if nivel not in NIVELES_APROBACION:
                fallos.append(
                    FalloRAI(
                        pilar="accountability",
                        campo="nivel_aprobacion",
                        detalle=(
                            f"agente '{agente.nombre}' tool '{tool}' con "
                            f"nivel '{nivel}' fuera de los vivos del "
                            "árbol — la aprobación no se inventa"
                        ),
                    )
                )
    return fallos


def _verificar_transparencia() -> list[FalloRAI]:
    """Pilar 2: el registry vivo y su gate de alias.

    Consulta el registry 5.2 VIVO: (a) hay registry declarado y con
    al menos un pin en stage default (la flota LLM siempre resuelve);
    (b) los alias flotantes siguen VETADOS (el frozenset privado
    existe y contiene los 5 prohibidos — si alguien lo vacía, el
    pilar lo nombra); (c) verificar_registry() está VERDE (el JOIN
    agente↔modelo no miente).
    """
    fallos: list[FalloRAI] = []
    try:
        from club_mcp.ai.model_registry import (
            _ALIAS_PROHIBIDOS,
            REGISTRY,
            STAGE_DEFAULT,
            verificar_registry,
        )
    except ImportError:
        return [
            FalloRAI(
                pilar="transparencia",
                campo="evidencia",
                detalle=(
                    "el model registry (5.2) no importa — la evidencia "
                    "del pilar murió (restaurar o re-mapear + bump "
                    "RAI_VERSION)"
                ),
            )
        ]
    if not REGISTRY:
        fallos.append(
            FalloRAI(
                pilar="transparencia",
                campo="registry",
                detalle="registry VACÍO — ningún pin gobernado",
            )
        )
    if not any(m.stage == STAGE_DEFAULT for m in REGISTRY):
        fallos.append(
            FalloRAI(
                pilar="transparencia",
                campo="stage_default",
                detalle=(
                    "ningún pin en stage 'default' — la flota LLM no "
                    "tiene modelo primario gobernado"
                ),
            )
        )
    piso_alias = {"latest", "stable", "production", "prod", "default"}
    if not piso_alias.issubset(set(_ALIAS_PROHIBIDOS)):
        fallos.append(
            FalloRAI(
                pilar="transparencia",
                campo="alias_prohibidos",
                detalle=(
                    "el veto de alias flotantes perdió el piso "
                    "(latest/stable/production/prod/default) — un "
                    "alias flotante es un modelo que cambia sin acta"
                ),
            )
        )
    for fallo in verificar_registry():
        fallos.append(
            FalloRAI(
                pilar="transparencia",
                campo="registry_verde",
                detalle=fallo.detalle,
            )
        )
    return fallos


def _verificar_privacidad() -> list[FalloRAI]:
    """Pilar 3: la política de memoria/KG VIVA y su veredicto.

    Consulta memoria 5.3 VIVA: el veredicto compuesto
    verificar_memoria() debe estar VERDE (las 8 categorías KG con
    ley, el detector PII con piso, los niveles reales del RAG) —
    el pilar hereda la línea de falla individual de 5.3 y la vuelve
    voto de RAI.
    """
    try:
        from club_mcp.ai.memoria import verificar_memoria
    except ImportError:
        return [
            FalloRAI(
                pilar="privacidad",
                campo="evidencia",
                detalle=(
                    "la política de memoria (5.3) no importa — la "
                    "evidencia del pilar murió (restaurar o re-mapear "
                    "+ bump RAI_VERSION)"
                ),
            )
        ]
    veredicto = verificar_memoria()
    if veredicto.permitido:
        return []
    return [
        FalloRAI(
            pilar="privacidad",
            campo="politica_memoria",
            detalle=fallo.detalle,
        )
        for fallo in veredicto.fallos
    ]


def _verificar_seguridad() -> list[FalloRAI]:
    """Pilar 4: constitución cargable + motor default-DENY + four-eyes.

    (a) cargar_constitucion() debe cargar la constitución VIVA del
    árbol (default-DENY sin constitución es solo una frase); (b) el
    motor de políticas decide ANTES de ejecutar y sella el veredicto
    (evaluar_y_registrar — el API compuesto de 4.2); (c) el protocolo
    four-eyes existe con su máquina de solicitar/aprobar. El pilar
    verifica PRESENCIA + contrato, no la corrida completa (los gates
    de comportamiento viven en sus suites — aquí el voto es que la
    estructura no murió).
    """
    fallos: list[FalloRAI] = []
    try:
        from club_mcp.gobierno.constitucion import Constitucion, cargar_constitucion

        constitucion = cargar_constitucion()
        if not isinstance(constitucion, Constitucion):
            fallos.append(
                FalloRAI(
                    pilar="seguridad",
                    campo="constitucion",
                    detalle=(
                        "cargar_constitucion() no devolvió una Constitucion — la ley no carga"
                    ),
                )
            )
    except ImportError:
        fallos.append(
            FalloRAI(
                pilar="seguridad",
                campo="evidencia",
                detalle=(
                    "la constitución ejecutable (4.2) no importa — la evidencia del pilar murió"
                ),
            )
        )
    except Exception:
        fallos.append(
            FalloRAI(
                pilar="seguridad",
                campo="constitucion",
                detalle=(
                    "cargar_constitucion() falló al cargar la "
                    "constitución viva del árbol — default-DENY sin "
                    "ley es un muro sin país"
                ),
            )
        )
    try:
        from club_mcp.gobierno.cuatro_ojos import ProtocoloCuatroOjos

        for metodo in ("solicitar", "aprobar", "rechazar"):
            if not hasattr(ProtocoloCuatroOjos, metodo):
                fallos.append(
                    FalloRAI(
                        pilar="seguridad",
                        campo="four_eyes",
                        detalle=(
                            f"ProtocoloCuatroOjos sin '{metodo}' — el "
                            "protocolo de segunda mirada perdió su "
                            "contrato"
                        ),
                    )
                )
    except ImportError:
        fallos.append(
            FalloRAI(
                pilar="seguridad",
                campo="evidencia",
                detalle="four-eyes (ADR-0012) no importa — evidencia muerta",
            )
        )
    try:
        from club_mcp.gobierno.politicas import MotorPoliticas

        if not hasattr(MotorPoliticas, "evaluar_y_registrar"):
            fallos.append(
                FalloRAI(
                    pilar="seguridad",
                    campo="motor_politicas",
                    detalle=(
                        "MotorPoliticas sin evaluar_y_registrar — la "
                        "decisión ANTES de ejecución perdió su contrato"
                    ),
                )
            )
    except ImportError:
        fallos.append(
            FalloRAI(
                pilar="seguridad",
                campo="evidencia",
                detalle="el motor de políticas (4.2) no importa — evidencia muerta",
            )
        )
    return fallos


def _verificar_fairness() -> list[FalloRAI]:
    """Pilar 5: el juez con hard-gate determinista VIVO.

    Consulta llm_judge VIVO: evaluate_rubric con su contrato
    (criterios → veredicto) y judge_response. El hard-gate es la
    parte LEY: la rúbrica reprobada no puede ser absuelta por el LLM
    — vive DENTRO de judge_response (línea «HARD GATE: la rúbrica
    reprobó → el LLM no puede absolver»); verificar que la fuente
    del juez aún lo declara — si alguien lo borra, la evaluación es
    decorativa y el pilar lo nombra (F02: el juez con bias
    mitigation; el clamp de calibración es la lección transferida
    al hard-gate).
    """
    fallos: list[FalloRAI] = []
    try:
        from club_mcp.ai import llm_judge
    except ImportError:
        return [
            FalloRAI(
                pilar="fairness",
                campo="evidencia",
                detalle=(
                    "el juez (llm_judge) no importa — la evidencia del "
                    "pilar murió (restaurar o re-mapear + bump "
                    "RAI_VERSION)"
                ),
            )
        ]
    for simbolo in ("evaluate_rubric", "judge_response", "RubricVerdict"):
        if not hasattr(llm_judge, simbolo):
            fallos.append(
                FalloRAI(
                    pilar="fairness",
                    campo="juez",
                    detalle=(f"llm_judge sin '{simbolo}' — el contrato del juez perdió una pieza"),
                )
            )
    import inspect

    for funcion in ("judge_response", "evaluate_rubric"):
        if not hasattr(llm_judge, funcion):
            continue
        fuente = inspect.getsource(getattr(llm_judge, funcion))
        if "HARD GATE" in fuente:
            return fallos
    fallos.append(
        FalloRAI(
            pilar="fairness",
            campo="hard_gate",
            detalle=(
                "el juez sin el HARD GATE determinista — el LLM puede "
                "absolver lo que la rúbrica reprobó (restaurar la "
                "frontera)"
            ),
        )
    )
    return fallos


def _verificar_robustez() -> list[FalloRAI]:
    """Pilar 6: circuitos + fallback + presupuesto VIVOS.

    Consulta resilience VIVO: las tres piezas del fallo honesto
    (CircuitBreaker, OllamaFallback, ResilientClaudeService) y el
    presupuesto por request del registry (MG-04): el sobre del pin
    default debe ser positivo — un sobre en 0 es «presupuesto
    infinito», que es lo mismo que no tener presupuesto.
    """
    fallos: list[FalloRAI] = []
    try:
        from club_mcp.ai.resilience import (
            CircuitBreaker,
            OllamaFallback,
            ResilientClaudeService,
        )
    except ImportError:
        return [
            FalloRAI(
                pilar="robustez",
                campo="evidencia",
                detalle=(
                    "resilience (circuitos + degradación) no importa — la evidencia del pilar murió"
                ),
            )
        ]
    for clase, pieza in (
        (CircuitBreaker, "circuit_breaker"),
        (OllamaFallback, "fallback_local"),
        (ResilientClaudeService, "servicio_resiliente"),
    ):
        if clase is None:
            fallos.append(
                FalloRAI(
                    pilar="robustez",
                    campo=pieza,
                    detalle=f"la pieza '{pieza}' del fallo honesto no existe",
                )
            )
    try:
        from club_mcp.ai.model_registry import PRESUPUESTO_REQUEST_TOKENS_DEFAULT

        if PRESUPUESTO_REQUEST_TOKENS_DEFAULT <= 0:
            fallos.append(
                FalloRAI(
                    pilar="robustez",
                    campo="presupuesto_request",
                    detalle=(
                        f"sobre por request en {PRESUPUESTO_REQUEST_TOKENS_DEFAULT} "
                        "tokens — un sobre no positivo es presupuesto "
                        "infinito (MG-04 roto)"
                    ),
                )
            )
    except ImportError:
        fallos.append(
            FalloRAI(
                pilar="robustez",
                campo="evidencia",
                detalle=("el sobre por request (model_registry 5.2) no importa — evidencia muerta"),
            )
        )
    return fallos


def _verificar_auditoria() -> list[FalloRAI]:
    """Pilar 7: el libro append-only + épocas + CLI del tercero.

    (a) LedgerGobierno construye y registra (la cadena viva); (b) el
    bundle de evidencia exporta (4.4); (c) la CLI standalone del
    tercero existe con verificar_bundle/raiz_de — el compliance
    portable ES este pilar hecho herramienta. Sin CLI no hay
    auditoría offline, solo la palabra del operador.
    """
    fallos: list[FalloRAI] = []
    try:
        from club_mcp.gobierno.ledger import GENESIS_HASH, LedgerGobierno

        ledger = LedgerGobierno(ts=lambda: "2026-01-01T00:00:00+00:00")
        evento = ledger.registrar(
            actor="rai-guardian",
            rol="guardian",
            accion="selfcheck",
            recurso="pilar_auditoria",
        )
        if evento.prev_hash != GENESIS_HASH or evento.seq != 0:
            fallos.append(
                FalloRAI(
                    pilar="auditoria",
                    campo="ledger",
                    detalle=(
                        "LedgerGobierno no encadena desde el génesis — "
                        "el libro perdió su ley de construcción"
                    ),
                )
            )
        if len(ledger.eventos()) != 1:
            fallos.append(
                FalloRAI(
                    pilar="auditoria",
                    campo="ledger",
                    detalle="registrar() no apendizó exactamente un evento",
                )
            )
    except ImportError:
        fallos.append(
            FalloRAI(
                pilar="auditoria",
                campo="evidencia",
                detalle="el ledger (4.1) no importa — evidencia muerta",
            )
        )
    try:
        from club_mcp.gobierno.puerto_evidencia import BundleEvidencia, EspejoEvidencia

        if BundleEvidencia is None or EspejoEvidencia is None:
            raise ImportError
    except ImportError:
        fallos.append(
            FalloRAI(
                pilar="auditoria",
                campo="evidencia",
                detalle=(
                    "el puerto de evidencia (4.4) no importa — sin "
                    "bundle no hay compliance portable"
                ),
            )
        )
    try:
        from club_mcp.gobierno import verificar_bundle

        for simbolo in ("verificar_bundle", "main"):
            if not hasattr(verificar_bundle, simbolo):
                fallos.append(
                    FalloRAI(
                        pilar="auditoria",
                        campo="cli_tercero",
                        detalle=(
                            f"la CLI del tercero sin '{simbolo}' — el "
                            "auditor offline perdió su herramienta"
                        ),
                    )
                )
    except ImportError:
        fallos.append(
            FalloRAI(
                pilar="auditoria",
                campo="evidencia",
                detalle=(
                    "la CLI verificar_bundle (4.4) no importa — sin CLI no hay auditoría offline"
                ),
            )
        )
    return fallos


_VERIFICADORES: dict[str, Any] = {
    "accountability": _verificar_accountability,
    "transparencia": _verificar_transparencia,
    "privacidad": _verificar_privacidad,
    "seguridad": _verificar_seguridad,
    "fairness": _verificar_fairness,
    "robustez": _verificar_robustez,
    "auditoria": _verificar_auditoria,
}


def verificar_rai() -> list[FalloRAI]:
    """La evaluación de gobernanza: los 7 pilares contra el árbol.

    Tres líneas de falla, todas NOMBRADAS:
    (a) censo — los 7 pilares del charter existen, únicos, cada uno
    mapeado a una función RMF válida y con evidencia declarada;
    (b) evidencia — cada símbolo citado por cada pilar existe en su
    módulo vivo (un refactor que borra la evidencia rompe CI
    nombrando pilar+módulo+símbolo);
    (c) veredicto — el verificador del pilar corre y sus fallos se
    heredan como fallos del pilar (la línea de falla individual de
    5.1/5.2/5.3, ahora votada por RAI).
    """

    fallos: list[FalloRAI] = []

    # (a) censo
    nombres = [p.nombre for p in PILARES]
    esperados = (
        "accountability",
        "transparencia",
        "privacidad",
        "seguridad",
        "fairness",
        "robustez",
        "auditoria",
    )
    if tuple(nombres) != esperados:
        faltan = sorted(set(esperados) - set(nombres))
        sobran = sorted(set(nombres) - set(esperados))
        detalle = []
        if faltan:
            detalle.append(f"faltan: {', '.join(faltan)}")
        if sobran:
            detalle.append(f"sobran: {', '.join(sobran)}")
        fallos.append(
            FalloRAI(
                pilar="(censo)",
                campo="pilares",
                detalle=(
                    f"el manifest RAI v{RAI_VERSION} no declara los 7 "
                    f"pilares del charter ({'; '.join(detalle)}) — "
                    "bump RAI_VERSION con el censo exacto"
                ),
            )
        )
    if len(set(nombres)) != len(nombres):
        fallos.append(
            FalloRAI(
                pilar="(censo)",
                campo="unicidad",
                detalle="pilares duplicados en el manifest RAI",
            )
        )
    for pilar in PILARES:
        if pilar.funcion_rmf not in FUNCIONES_RMF:
            fallos.append(
                FalloRAI(
                    pilar=pilar.nombre,
                    campo="funcion_rmf",
                    detalle=(
                        f"mapeado a '{pilar.funcion_rmf}' que NO es una "
                        "función del ciclo NIST AI RMF — el pilar no "
                        "alimenta el ciclo (ficha F15)"
                    ),
                )
            )
        if not pilar.evidencias:
            fallos.append(
                FalloRAI(
                    pilar=pilar.nombre,
                    campo="evidencias",
                    detalle=(
                        "pilar SIN evidencia ejecutable — una declaración "
                        "sin demostración es falsa compliance (declarar "
                        "módulo+símbolos + bump RAI_VERSION)"
                    ),
                )
            )

    # (b) evidencia viva (símbolos citados existen)
    for pilar in PILARES:
        for modulo, simbolos in pilar.evidencias.items():
            vivos = _simbolos_vivos(modulo, simbolos)
            muertos = sorted(set(simbolos) - set(vivos))
            if muertos or len(vivos) != len(simbolos):
                detalle = (
                    f"módulo '{modulo}' sin símbolos: {', '.join(muertos)}"
                    if muertos
                    else f"módulo '{modulo}' no importa"
                )
                fallos.append(
                    FalloRAI(
                        pilar=pilar.nombre,
                        campo="evidencia",
                        detalle=(
                            f"{detalle} — la evidencia del pilar murió "
                            "(restaurar o re-mapear + bump RAI_VERSION)"
                        ),
                    )
                )

    # (c) veredicto por pilar
    for nombre, verificador in _VERIFICADORES.items():
        try:
            fallos.extend(verificador())
        except Exception as exc:  # el guardian nunca muere: nombra
            fallos.append(
                FalloRAI(
                    pilar=nombre,
                    campo="verificador",
                    detalle=(
                        f"el verificador del pilar explotó: "
                        f"{type(exc).__name__}: {exc} — evidencia rota, "
                        "no ausente (arreglar + bump RAI_VERSION)"
                    ),
                )
            )

    return fallos


@dataclass(frozen=True)
class VeredictoRAI:
    """Decisión determinista sobre los 7 pilares — portable y sellable."""

    permitido: bool
    rai_version: int
    rai_sha256: str
    pilares_verificados: int
    evidencias_verificadas: int
    fallos: tuple[FalloRAI, ...] = field(default_factory=tuple)

    def resumen(self) -> str:
        if self.permitido:
            return (
                f"RAI VERDE: manifest v{self.rai_version} · {self.pilares_verificados} "
                f"pilares · {self.evidencias_verificadas} evidencias vivas"
            )
        primer = self.fallos[0]
        return (
            f"RAI DENY: {len(self.fallos)} fallo(s) — p.ej. pilar "
            f"'{primer.pilar}' campo '{primer.campo}': {primer.detalle}"
        )


def evaluar_rai() -> VeredictoRAI:
    """El veredicto compuesto: censo + evidencia + veredicto por pilar."""
    fallos = verificar_rai()
    evidencias = sum(len(s) for p in PILARES for s in p.evidencias.values())
    return VeredictoRAI(
        permitido=not fallos,
        rai_version=RAI_VERSION,
        rai_sha256=sha256_rai(),
        pilares_verificados=len(PILARES),
        evidencias_verificadas=evidencias,
        fallos=tuple(fallos),
    )


def registrar_veredicto_rai(
    veredicto: VeredictoRAI,
    ledger: Any,
) -> Any:
    """Sella el veredicto RAI al ledger de gobierno (evento único).

    El evento ``veredicto_rai`` lleva el veredicto completo en
    ``detalles`` (sin PII): decisión, versión+sha del manifest,
    conteos y hasta 3 fallos nombrados (los primeros — el resumen
    completo vive en el gate de CI; el ledger no es un log de debug).
    El reloj es el del ledger (inyectado en su constructor — misma
    ley de determinismo que todo el gobierno).
    """
    detalles: dict[str, Any] = {
        "permitido": veredicto.permitido,
        "rai_version": veredicto.rai_version,
        "rai_sha256": veredicto.rai_sha256,
        "pilares_verificados": veredicto.pilares_verificados,
        "evidencias_verificadas": veredicto.evidencias_verificadas,
        "fallos_total": len(veredicto.fallos),
    }
    if veredicto.fallos:
        detalles["fallos_muestra"] = [
            {"pilar": f.pilar, "campo": f.campo, "detalle": f.detalle} for f in veredicto.fallos[:3]
        ]
    return ledger.registrar(
        actor="rai-guardian",
        rol="guardian",
        accion=ACCION_VEREDICTO_RAI,
        recurso="rai_manifest",
        detalles=detalles,
    )
