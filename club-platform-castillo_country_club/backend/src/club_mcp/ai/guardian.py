"""AI Guardian — verificación de flota contra el manifest — Ola 5.1 (Q-IAC-01).

PISO (lo que un auditor top exige): un registro declarativo SIN punto
de aplicación es decoración. Este guardian es la puerta default-DENY:
todo agente runtime que no está en ``ai.manifest`` NO existe para el
gobierno, y todo agente del manifest que no está en el runtime es un
censo que miente (el espejo tiene que reflejar LA flota, no una foto
vieja).

ELEMENTO ÚNICO (LEY 12): el veredicto de flota se VENDE al ledger de
gobierno como evento ``veredicto_flota`` — la flota deja de ser un
hecho del código y pasa a ser UN HECHO DEL GOBIERNO, con cadena
sha-256, época Merkle y (cuando 6.4 lo exporte) recibo verificable
offline por el tercero. Y la falla es INDIVIDUAL y NOMBRADA: no dice
"checksum no calza" — dice "el campo ``tools`` de ``finance`` pasó de
9 a 10 declaradas sin bump del manifest" (la constitución ejecutable
de 4.2, aplicada al registro de inteligencia).

Ley de diseño (la del juez ADR-0009 y del motor 4.2, ADR-0011): piso
determinista verificable offline primero; sin LLM en el camino crítico
de decisión; reloj inyectado; fallar cerrado. Sin manifest cargado:
DENY para toda la flota (fail-closed — la misma ley del motor 4.2:
sin constitución, DENY).

Puntos de aplicación (ADR-0014 §5):
- ``bootstrap`` llama a ``verificar_flota()`` tras instanciar la flota
  y antes del AgentRegistry: warning + evento en dev, el gate de CI
  (test_manifest_flota.py) hace fallar el pipeline si no valida.
- El guardian verifica IDENTIDAD (composición de la flota); el motor
  de políticas 4.2 verifica ACCIÓN (permiso + economía). Separación de
  preocupaciones que REUSA la maquinaria de Ola 4 sin duplicarla: el
  evento va al MISMO ledger (nadie abre un segundo libro), con el
  sha del manifest y de la constitución viva en ``detalles``.

Contraste con F30 ("un verifier en CADA handoff"): el guardian es el
verifier en la FRONTERA DE COMPOSICIÓN — valida la flota completa
antes de que CUALQUIER tool registre. Y de F09 ("guardrail
classifiers"): el nodo que evalúa al orquestador antes de salir, ahora
formalizado como evento sellable del gobierno.

Sin PII: nombres canónicos, conteos, hashes — nada de socios.
Determinismo: mismas entradas ⇒ mismo veredicto y mismo hash (el ts
del evento es inyectado; sin él, ``verificar_flota`` sin ledger no
toca reloj alguno).
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import TYPE_CHECKING, Any

from club_mcp.ai import manifest as manifest_mod
from club_mcp.ai.manifest import (
    TIPO_AGENTE_LLM,
    TIPO_WORKFLOW_DATOS,
    AgenteSpec,
)


if TYPE_CHECKING:
    from club_mcp.agents.base import BaseAgent
    from club_mcp.gobierno.ledger import EventoGobierno, LedgerGobierno


ACCION_VEREDICTO_FLOTA = "veredicto_flota"
ACCION_VEREDICTO_AGENTE = "veredicto_agente"


def _tools_de_clase(cls: type) -> dict[str, str]:
    """Censa las @MCPTool de una clase (mismo recorrido que BaseAgent.

    register_with_mcp: attrs públicos con ``_mcp_tool`` — nombre y
    nivel de aprobación. Sin instanciar: la metadata vive en la clase.
    """
    tools: dict[str, str] = {}
    for attr_name in dir(cls):
        if attr_name.startswith("_"):
            continue
        attr = getattr(cls, attr_name, None)
        if attr is None or not callable(attr):
            continue
        if not getattr(attr, "_mcp_tool", False):
            continue
        tools[str(attr._tool_name)] = str(attr._tool_approval.value)
    return tools


def _tipo_de_clase(cls: type) -> str:
    """Taxonomía F35 declarada por el árbol: un agente es ``agente_llm``
    si su clase (o módulo) consume el servicio LLM — se detecta por
    constructor/atributo ``claude_service``/``claude`` o import de
    ``club_mcp.ai`` en el módulo (hecho del código, no opinión)."""
    import inspect

    try:
        firma = inspect.signature(cls.__init__)
    except (TypeError, ValueError):
        firma = None
    params = set(firma.parameters) if firma else set()
    if params & {"claude_service", "claude"}:
        return TIPO_AGENTE_LLM
    modulo = inspect.getmodule(cls)
    fuente = getattr(modulo, "__file__", None)
    if fuente:
        try:
            src = Path(fuente).read_text(encoding="utf-8")
        except OSError:
            src = ""
        if "club_mcp.ai" in src and ("claude" in src or "render_prompt" in src):
            return TIPO_AGENTE_LLM
    return TIPO_WORKFLOW_DATOS


@dataclass(frozen=True)
class FalloFlota:
    """Una diferencia manifest↔runtime, NOMBRADA (línea de falla individual)."""

    agente: str
    campo: str
    detalle: str


@dataclass(frozen=True)
class VeredictoFlota:
    """Decisión determinista sobre la flota completa — portable y auditable.

    ``permitido`` es la decisión de gobierno: True solo si la flota
    runtime ES la flota del manifest, campo por campo. Todo fallo va
    nombrado; el hash del manifest evaluable queda embebido para el
    evento del ledger.
    """

    permitido: bool
    manifest_version: int
    manifest_sha256: str
    fallos: tuple[FalloFlota, ...]
    agentes_verificados: int
    tools_verificadas: int

    def resumen(self) -> str:
        if self.permitido:
            return (
                f"flota VERDE: {self.agentes_verificados} agentes · "
                f"{self.tools_verificadas} tools · manifest v{self.manifest_version}"
            )
        primer = self.fallos[0]
        return (
            f"flota DENY: {len(self.fallos)} fallo(s) — p.ej. agente "
            f"'{primer.agente}' campo '{primer.campo}': {primer.detalle}"
        )


def verificar_flota(
    agentes: list[BaseAgent] | None = None,
    clases: dict[str, type] | None = None,
) -> VeredictoFlota:
    """Verifica la flota runtime contra el manifest — default-DENY.

    Acepta instancias (``agentes``) o clases (``clases`` por nombre
    canónico) — el bootstrap tiene instancias, el gate de CI puede
    pasar clases. Sin ninguna de las dos: verifica el manifest contra
    el árbol importándolo (self-check del espejo).
    """
    if agentes is not None:
        # Key por agent_name (el nombre canónico del gobierno), NO por
        # clase — el manifest habla en nombres canónicos.
        runtime: dict[str, type] = {
            str(getattr(a, "agent_name", type(a).__name__)): type(a) for a in agentes
        }
    elif clases is not None:
        runtime = dict(clases)
    else:
        runtime = _flota_desde_arbol()

    fallos: list[FalloFlota] = []
    nombres_runtime = set(runtime)
    flota_declarada = manifest_mod.FLOTA
    nombres_manifest = {a.nombre for a in flota_declarada}
    agentes_ok = 0
    tools_ok = 0

    for spec in flota_declarada:
        if spec.nombre not in runtime:
            fallos.append(
                FalloFlota(
                    agente=spec.nombre,
                    campo="presencia",
                    detalle=(
                        f"declarado en manifest v{manifest_mod.MANIFEST_VERSION} pero "
                        "ausente en el runtime — el censo miente (espejo viejo)"
                    ),
                )
            )
            continue
        fallos_agente = _verificar_agente(spec, runtime[spec.nombre])
        if fallos_agente:
            fallos.extend(fallos_agente)
        else:
            agentes_ok += 1
            tools_ok += len(spec.tools)

    for nombre in sorted(nombres_runtime - nombres_manifest):
        fallos.append(
            FalloFlota(
                agente=nombre,
                campo="registro",
                detalle=(
                    "presente en el runtime pero NO registrado en el manifest "
                    f"v{manifest_mod.MANIFEST_VERSION} — default-DENY: un agente que no "
                    "está en el manifest no existe para el gobierno"
                ),
            )
        )

    return VeredictoFlota(
        permitido=not fallos,
        manifest_version=manifest_mod.MANIFEST_VERSION,
        manifest_sha256=manifest_mod.sha256_manifest(),
        fallos=tuple(fallos),
        agentes_verificados=agentes_ok,
        tools_verificadas=tools_ok,
    )


def _verificar_agente(spec: AgenteSpec, cls: type) -> list[FalloFlota]:
    """Línea de falla individual: campo por campo, nombrando el diff."""
    fallos: list[FalloFlota] = []

    if cls.__name__ != spec.clase:
        fallos.append(
            FalloFlota(
                agente=spec.nombre,
                campo="clase",
                detalle=f"manifest declara '{spec.clase}', runtime tiene '{cls.__name__}'",
            )
        )

    nombre_runtime = getattr(cls, "agent_name", None)
    if nombre_runtime != spec.nombre:
        fallos.append(
            FalloFlota(
                agente=spec.nombre,
                campo="nombre",
                detalle=(f"manifest declara '{spec.nombre}', runtime responde '{nombre_runtime}'"),
            )
        )

    tools_runtime = _tools_de_clase(cls)
    if tools_runtime != spec.tools:
        for t in sorted(set(tools_runtime) - set(spec.tools)):
            fallos.append(
                FalloFlota(
                    agente=spec.nombre,
                    campo="tools",
                    detalle=(
                        f"tool '{t}' existe en runtime pero NO está declarada "
                        "en el manifest — registrarla + bump MANIFEST_VERSION"
                    ),
                )
            )
        for t in sorted(set(spec.tools) - set(tools_runtime)):
            fallos.append(
                FalloFlota(
                    agente=spec.nombre,
                    campo="tools",
                    detalle=(
                        f"tool '{t}' declarada en manifest pero ausente en "
                        "runtime — el censo miente"
                    ),
                )
            )
        for t in sorted(set(tools_runtime) & set(spec.tools)):
            if tools_runtime[t] != spec.tools[t]:
                fallos.append(
                    FalloFlota(
                        agente=spec.nombre,
                        campo="tools",
                        detalle=(
                            f"tool '{t}': manifest declara aprobación "
                            f"'{spec.tools[t]}', runtime tiene "
                            f"'{tools_runtime[t]}' — bump obligatorio"
                        ),
                    )
                )

    tipo_runtime = _tipo_de_clase(cls)
    if tipo_runtime != spec.tipo:
        fallos.append(
            FalloFlota(
                agente=spec.nombre,
                campo="tipo",
                detalle=(
                    f"manifest declara '{spec.tipo}', el árbol dice "
                    f"'{tipo_runtime}' — recategorizar (F35: workflows vs "
                    "agents es la primera pregunta del censo)"
                ),
            )
        )

    return fallos


def _flota_desde_arbol() -> dict[str, type]:
    """Self-check: importa la flota real vía bootstrap._AGENT_MODULES."""
    import club_mcp.bootstrap as bootstrap_mod

    flota: dict[str, type] = {}
    for mod in bootstrap_mod._AGENT_MODULES:
        cls = bootstrap_mod._agent_class(mod)
        flota[str(getattr(cls, "agent_name", mod))] = cls
    return flota


def registrar_veredicto(
    veredicto: VeredictoFlota,
    ledger: LedgerGobierno,
    constitucion_sha: str = "",
) -> EventoGobierno:
    """Sella el veredicto de flota al ledger de gobierno (evento único).

    El evento ``veredicto_flota`` lleva el veredicto completo en
    ``detalles`` (sin PII): decisión, versión+sha del manifest,
    conteos y hasta 3 fallos nombrados (los primeros — el resumen
    completo vive en el gate de CI; el ledger no es un log de debug).
    El reloj es el del ledger (inyectado en su constructor — misma
    ley de determinismo que todo el gobierno).
    """
    detalles: dict[str, Any] = {
        "permitido": veredicto.permitido,
        "manifest_version": veredicto.manifest_version,
        "manifest_sha256": veredicto.manifest_sha256,
        "agentes_verificados": veredicto.agentes_verificados,
        "tools_verificadas": veredicto.tools_verificadas,
        "fallos_total": len(veredicto.fallos),
    }
    if veredicto.fallos:
        detalles["fallos_muestra"] = [
            {"agente": f.agente, "campo": f.campo, "detalle": f.detalle}
            for f in veredicto.fallos[:3]
        ]
    if constitucion_sha:
        detalles["constitucion_sha"] = constitucion_sha

    return ledger.registrar(
        actor="ai-guardian",
        rol="guardian",
        accion=ACCION_VEREDICTO_FLOTA,
        recurso="flota_agentes",
        detalles=detalles,
    )


def verificar_y_registrar(
    ledger: LedgerGobierno,
    clases: dict[str, type] | None = None,
) -> VeredictoFlota:
    """La única puerta compuesta: verificar + sellar en un paso (bootstrap)."""
    v = verificar_flota(clases=clases)
    registrar_veredicto(v, ledger=ledger)
    return v
