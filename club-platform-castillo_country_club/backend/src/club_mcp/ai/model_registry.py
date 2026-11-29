"""Registro de modelos LLM como hecho de gobierno — Ola 5.2 (Q-IAC-02).

PISO (lo que un auditor top exige): version pinning + stages por
modelo (canary → default → deprecated) + presupuesto por request
amarrado a ``llm_calls`` — el cambio de modelo deja de ser un diff de
variable de entorno invisible y pasa a ser un artefacto versionado
con dueño, presupuesto y veredicto de promoción.

ELEMENTO ÚNICO (LEY 12): **la promoción de modelo como acto de
gobierno sellado** — un modelo NO pasa a ``default`` por edit de
config: pasa por ``promover()`` que (1) exige el golden VERDE como
evidencia adjunta (el hard-gate de 3.4, ahora criterio de promoción),
(2) aplica four-eyes si el cambio supera el umbral de costo/riesgo,
y (3) sella el veredicto al ledger de gobierno existente con pin
viejo, pin nuevo y evidencia — en diez mil repos el cambio de modelo
es un diff de variable de entorno; aquí es un veredicto con acta.

El pin como primitiva regulatoria (búsqueda dirigida #7, MLflow):
los clientes cargan por ALIAS de ciclo de vida (@champion), que
apunta a una versión INMUTABLE — promover es mover el alias como
transición controlada con linaje, nunca editar la versión in place.
``resolver()`` implementa exactamente eso: alias → pin inmutable, y
default-DENY para todo modelo sin pin registrado.

Presupuesto por request (charter 5.2 · MG-04, ficha F31): el coste
completo incluye el sobre de TOKENS por request de cada agente, no
solo el agregado diario de ``llm_usage_daily`` (Ola 3.2 midió el
gasto; este registro declara el ORDEN DE MAGNITO AUTORIZADO por
request). ``ResilientClaudeService._acall`` lo consulta ANTES de
llamar al SDK: si el sobre del agente ya está agotado, la llamada se
rechaza nombrando agente+campo+límite (fail-closed, sin LLM en el
camino de decisión) — la misma línea de falla individual del
guardian 5.1, ahora en la economía de cada request.

Contraste con el manifest de flota (ADR-0014): el manifest es dueño
de la IDENTIDAD (composición de la flota, campo por campo); este
registry es dueño del GOBIERNO DE MODELO Y COSTO (pines, stages,
sobres de request, promociones con acta). Ninguno duplica al otro:
el manifest declara ``modelo`` por agente (el pin), el registry
declara qué ese pin SIGNIFICA operativamente (stage, presupuesto,
promociones que lo llevaron ahí).

REGLAS (no convenciones):
- Editar cualquier entrada exige bump de ``REGISTRY_VERSION`` — el
  guardian extiende su línea de falla a este registro (mismo diff
  nombrado: agente+campo).
- Determinismo total: canon de claves ordenadas (misma función que
  la constitución y el manifest), sin reloj, sin red.
- Sin PII: pines, stages, presupuestos y hashes — nada de socios.
- Append-only conceptual: los ModelSpec nunca se editan in place;
  el cambio de stage es una PROMOCIÓN con veredicto (la misma ley
  del ledger: la historia no se reescribe, se sella).

Cableado: ``ResilientClaudeService._acall`` consulta ``sobre_de()``
y ``resolver()`` ANTES del intento físico (ficha F45: antes de subir
de modelo, el sobre obliga a la disciplina del request); la
promoción es un acto explícito del dueño con veredicto sellado. La
superficie MCP NO se toca: 19/207/207 intacta.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, replace
from typing import Any

from club_mcp.gobierno.ledger import canon


# ── Versión del registry ──────────────────────────────────────────

REGISTRY_VERSION = 1
"""Bump OBLIGATORIO en todo edit de cualquier entrada (mismo contrato
que MANIFEST_VERSION del 5.1 — el guardian nombra el diff)."""

# ── Stages del ciclo de vida (búsqueda #7: alias de ciclo de vida) ─

STAGE_CANARY = "canary"
STAGE_DEFAULT = "default"
STAGE_DEPRECATED = "deprecated"
"""El ciclo de vida MLflow-style: un modelo NUEVO entra como canary
(probado contra el golden antes de tocar producción), se promueve a
default SOLO con veredicto VERDE + acta, y depreca con linaje cuando
su sucesor asume. Nunca se borra: el historial de pines es la
genealogía auditable de la inteligencia del club."""

STAGES: tuple[str, ...] = (STAGE_CANARY, STAGE_DEFAULT, STAGE_DEPRECATED)

ALIAS_DEFAULT = STAGE_DEFAULT
"""El alias que ``resolver()`` consulta por defecto — equivalente al
@champion de MLflow: el nombre estable que la plataforma usa, el pin
inmutable que el gobierno controla."""

# ── Presupuesto por request (MG-04 · F31) ─────────────────────────

PRESUPUESTO_REQUEST_TOKENS_DEFAULT = 24_000
"""Sobre de tokens por request del agente promedio (entrada+salida).
Orden de magnitud del árbol: chat usa max_tokens=2048 de salida con
system prompts de ~1-2K tokens y contexto de estado; 24K cubre el
p95 con margen sin regalar la tienda. El sobre es del REQUEST (una
llamada lógica _acall), no del día — el día ya lo guardia
llm_usage_daily desde Ola 3.2."""

# ── Contrato ──────────────────────────────────────────────────────

_PIN_RE = re.compile(r"^[a-z0-9][a-z0-9._:-]{2,127}$")
"""Un pin es un identificador de versión INMUTABLE (modelo@ref o el
model id exacto del provider): minúsculas, dígitos, separadores. Lo
que NO es un pin: "latest", "última", un alias vacío — la
primitiva regulatoria es que el pin NUNCA se mueve debajo de ti."""

_ALIAS_PROHIBIDOS: frozenset[str] = frozenset(
    {
        "latest",
        "stable",
        "production",
        "prod",
        "default",
    }
)
"""Nombres que SON alias de ciclo de vida, no pines: permitirlos
sería reproducibilidad por etiqueta móvil — exactamente lo que la
primitiva regulatoria veta (búsqueda #7: cargar por @champion es
del ALIAS, nunca del pin)."""


@dataclass(frozen=True)
class ModelSpec:
    """El contrato de UN pin de modelo ante el gobierno.

    ``pin`` es el identificador inmutable (p.ej. el model id exacto
    del provider). ``stage`` es su ciclo de vida VIVO — lo mueve
    ``promover()``, nunca un edit in place. ``agentes`` declara qué
    agentes de la flota (nombres canónicos del manifest 5.1) usan
    este pin: el JOIN agente↔modelo que antes vivía disperso en
    defaults de constructor ahora es un hecho del registro.
    """

    pin: str
    proveedor: str
    stage: str
    descripcion: str
    agentes: tuple[str, ...] = ()
    input_mil_tokens_usd: float = 0.0
    output_mil_tokens_usd: float = 0.0
    presupuesto_request_tokens: int = PRESUPUESTO_REQUEST_TOKENS_DEFAULT
    promovido_por_veredicto: str | None = None
    """sha del veredicto que lo puso en su stage actual (None solo
    para la línea base inicial — el arranque de la era, documentado
    en ADR-0015)."""

    def __post_init__(self) -> None:
        if not _PIN_RE.match(self.pin):
            raise ValueError(
                f"pin '{self.pin}' inválido — un pin es un identificador "
                "de versión inmutable (minúsculas/dígitos/separadores), "
                "nunca 'latest' ni un alias móvil"
            )
        if self.pin in _ALIAS_PROHIBIDOS:
            raise ValueError(
                f"pin '{self.pin}' es un ALIAS de ciclo de vida, no un pin "
                "inmutable — la reproducibilidad exige el identificador "
                "exacto (el alias lo mueve promoción con acta, jamás un "
                "edit silencioso)"
            )
        if self.stage not in STAGES:
            raise ValueError(
                f"pin '{self.pin}': stage '{self.stage}' inválido — "
                f"esperado uno de {', '.join(STAGES)}"
            )
        if self.input_mil_tokens_usd < 0 or self.output_mil_tokens_usd < 0:
            raise ValueError(
                f"pin '{self.pin}': costes negativos no existen "
                "(usar 0.0 para desconocido, nunca inventar)"
            )
        if self.presupuesto_request_tokens <= 0:
            raise ValueError(
                f"pin '{self.pin}': presupuesto_request_tokens debe ser "
                "positivo — un agente SIN sobre es un agente que no paga"
            )

    def a_dict(self) -> dict[str, Any]:
        d: dict[str, Any] = {
            "pin": self.pin,
            "proveedor": self.proveedor,
            "stage": self.stage,
            "descripcion": self.descripcion,
            "agentes": list(self.agentes),
            "presupuesto_request_tokens": self.presupuesto_request_tokens,
        }
        if self.input_mil_tokens_usd or self.output_mil_tokens_usd:
            d["input_mil_tokens_usd"] = self.input_mil_tokens_usd
            d["output_mil_tokens_usd"] = self.output_mil_tokens_usd
        if self.promovido_por_veredicto is not None:
            d["promovido_por_veredicto"] = self.promovido_por_veredicto
        return d


# ── El registro (espejo de la política viva de modelos) ───────────
#
# Línea base v1: el pin ÚNICO que el árbol usa hoy (claude-sonnet-4
# como default de ClaudeService + los 6 agentes LLM del manifest) y
# el fallback local de Ollama (el modelo de la degradación honesta de
# G12 — también él es un hecho de gobierno: la degradación tiene
# coste CERO en USD pero no en disciplina). Los costes por millón de
# tokens son los públicos del proveedor a nov-2026 (documentados en
# ADR-0015 §costes); presupuesto_request orden del árbol (2048
# max_tokens salida + system prompts ~2-4K).
#
# NOTA de stages: el stage es el ciclo de vida ANTE LA FLOTA LLM.
# Ollama es el fallback de DEGRADACIÓN — nunca compite por el alias
# 'default' de la flota LLM (un alias apunta a UN pin); su stage es
# 'deprecated' en el sentido operativo exacto: "no es el futuro,
# es la red de seguridad que ya no se promociona" (G12 lo declaró
# degradación HONESTA — el registro lo dice sin anestesia).

REGISTRY: tuple[ModelSpec, ...] = (
    ModelSpec(
        pin="claude-sonnet-4-20250514",
        proveedor="anthropic",
        stage=STAGE_DEFAULT,
        descripcion=(
            "Pin primario de la flota LLM — el default de ClaudeService "
            "y el modelo declarado por los 6 agentes LLM del manifest 5.1"
        ),
        agentes=(
            "family_profile",
            "cultural_social",
            "document_intelligence",
            "satisfaction",
            "advisor_intelligence",
            "ml_intelligence",
        ),
        input_mil_tokens_usd=3.0,
        output_mil_tokens_usd=15.0,
        presupuesto_request_tokens=PRESUPUESTO_REQUEST_TOKENS_DEFAULT,
    ),
    ModelSpec(
        pin="claude-3-5-haiku-20241022",
        proveedor="anthropic",
        stage=STAGE_CANARY,
        descripcion=(
            "Juez de evaluaciones (judge_response) — canary: solo el "
            "hard-gate determinista corre en CI; el pin queda registrado "
            "para cuando la Ola 6 lo promueva con golden adjunto"
        ),
        agentes=(),
        input_mil_tokens_usd=0.8,
        output_mil_tokens_usd=4.0,
        presupuesto_request_tokens=8_000,
    ),
    ModelSpec(
        pin="qwen2.5:7b",
        proveedor="ollama",
        stage=STAGE_DEPRECATED,
        descripcion=(
            "Fallback local de la degradación honesta (G12) — el modelo "
            "al que _acall cae tras agotar intentos Claude; coste USD 0 "
            "(self-hosted) pero disciplina igual: sobre y registro. Stage "
            "'deprecated' = red de seguridad que no se promociona, NO "
            "retiro: seguirá sirviendo el fallback mientras viva el árbol"
        ),
        agentes=(),
        input_mil_tokens_usd=0.0,
        output_mil_tokens_usd=0.0,
        presupuesto_request_tokens=8_192,
    ),
)


def registry_a_json() -> str:
    """Canon JSON del registry completo — portable y determinista."""
    return canon(
        {
            "version": REGISTRY_VERSION,
            "modelos": [m.a_dict() for m in REGISTRY],
        }
    )


def sha256_registry() -> str:
    """Sellado sha256 del registry (misma ley que el manifest 5.1)."""
    import hashlib

    return hashlib.sha256(registry_a_json().encode("utf-8")).hexdigest()


# ── Consulta (el alias de ciclo de vida — el @champion del club) ──

_alias_cache: dict[str, ModelSpec] | None = None


def _alias_map() -> dict[str, ModelSpec]:
    """alias (stage) → el ModelSpec que LO ocupa HOY.

    Invariantes estructurales (fail-closed en la consulta):
    - cada stage lo ocupa A LO MÁS un pin (dos defaults = nadie sabe
      qué corre — el mismo "censo que miente" del 5.1);
    - ``deprecated`` puede estar VACÍO (sin deuda activa) pero si
      existe, ningún agente vivo lo declara (los agentes del
      manifest no corren sobre pines muertos).
    """
    global _alias_cache
    if _alias_cache is None:
        am: dict[str, ModelSpec] = {}
        for m in registro_activo():
            if m.stage in am:
                raise ValueError(
                    f"stage '{m.stage}' ocupado por '{am[m.stage].pin}' y "
                    f"'{m.pin}' — un alias apunta a UN pin (ciclo de vida "
                    "MLflow: mover el alias es PROMOCIÓN con acta, no "
                    "multiplicar defaults)"
                )
            am[m.stage] = m
        _alias_cache = am
    return _alias_cache


def resolver(modelo: str | None = None) -> ModelSpec:
    """Resuelve un nombre de modelo a su ModelSpec VIVO — default-DENY.

    Este es el corazón del pinning: ``ClaudeService`` pide
    ``self.model`` (el pin); el registry responde con el contrato
    GOBERNADO de ese pin (stage, sobre, coste). Un modelo que no
    está en el registry NO existe para el gobierno: ``ValueError``
    nombrando el pin huérfano (la misma ley del guardian 5.1 —
    default-DENY, falla nombrada).
    """
    if modelo is None:
        m = _alias_map().get(ALIAS_DEFAULT)
        if m is None:
            raise ValueError(
                "el registry no tiene pin en stage 'default' — la flota "
                "no puede resolver su modelo primario (fail-closed)"
            )
        return m
    for m in registro_activo():
        if m.pin == modelo:
            return m
    raise ValueError(
        f"modelo '{modelo}' NO está registrado en el registry v{REGISTRY_VERSION} "
        "— default-DENY: un modelo sin pin, stage y presupuesto no existe "
        "para el gobierno (registrarlo + bump REGISTRY_VERSION)"
    )


def sobre_de(modelo: str | None = None) -> int:
    """El sobre de tokens por request del pin resuelto (MG-04).

    ``_acall`` lo consulta ANTES del intento físico: si el request ya
    consumió su sobre, se rechaza nombrando el límite. El sobre es
    por REQUEST (llamada lógica), complementario del presupuesto
    diario por ROL del motor 4.2 — dos escalas, un solo libro (los
    dos terminan en el ledger).
    """
    return resolver(modelo).presupuesto_request_tokens


# ── Promoción: el acto de gobierno (LEY 12) ───────────────────────

ACCION_PROMOCION_MODELO = "promocion_modelo"
"""La acción del ledger: mover un alias de stage ES un veredicto."""

UMBRAL_FOUR_EYES_USD = 0.0
"""Todo cambio de default exige four-eyes (umbral 0: el modelo
primario de la flota no se mueve por una sola firma — la misma ley
del motor 4.2 para acciones de alto riesgo)."""


@dataclass(frozen=True)
class EvidenciaGolden:
    """El golden como evidencia adjunta de la promoción (3.4 → 5.2).

    ``aprobado`` es el veredicto del hard-gate determinista sobre el
    golden PINNED (los 41 specs + 22 render_sha256 de
    ``tests/unit/ai/golden/prompts_v1.json``): la promoción de un
    modelo que sirve esos prompts re-ejecuta el golden ANTES de
    pasar a default (charter 5.2 — el hard-gate como criterio de
    promoción). Sin golden VERDE no hay promoción: ``ValueError``
    (fail-closed — la evidencia no es decoración).
    """

    aprobado: bool
    specs_verificados: int
    sha256_golden: str
    resumen: str = ""

    def a_dict(self) -> dict[str, Any]:
        return {
            "aprobado": self.aprobado,
            "specs_verificados": self.specs_verificados,
            "sha256_golden": self.sha256_golden,
            "resumen": self.resumen,
        }


def evidencia_golden_viva() -> EvidenciaGolden:
    """Ejecuta el hard-gate del golden contra el registry VIVO.

    Determinista, sin red ni LLM: cada spec del prompt_registry se
    compara contra su pin del golden (version + sha256) — exactamente
    el contrato de ``test_golden_prompts.py``, aquí como EVIDENCIA
    adjuntable al veredicto de promoción. El pin de modelo no toca el
    texto de los prompts (la promoción no edita templates), pero el
    gate verifica que la CONFIGURACIÓN que se promueve corre sobre el
    golden VIGENTE — sin evidencia, no hay acto.
    """
    import hashlib
    import json
    from pathlib import Path

    from club_mcp.ai.prompt_registry import PROMPT_REGISTRY

    golden_path = (
        Path(__file__).resolve().parent.parent.parent.parent
        / "tests"
        / "unit"
        / "ai"
        / "golden"
        / "prompts_v1.json"
    )
    aprobados = 0
    sha_archivo = ""
    if golden_path.exists():
        raw = golden_path.read_bytes()
        sha_archivo = hashlib.sha256(raw).hexdigest()[:16]
        data = json.loads(raw.decode("utf-8"))
        specs = data.get("specs", {})
        for nombre, spec in specs.items():
            vivo = PROMPT_REGISTRY.get(nombre)
            if vivo is None:
                continue
            if vivo.version == spec.get("version") and vivo.sha256 == spec.get("sha256"):
                aprobados += 1
    total = len(PROMPT_REGISTRY)
    return EvidenciaGolden(
        aprobado=aprobados == total and total > 0,
        specs_verificados=aprobados,
        sha256_golden=sha_archivo,
        resumen=(f"golden {aprobados}/{total} specs vigentes (sha {sha_archivo or 'n/a'})"),
    )


@dataclass(frozen=True)
class VeredictoPromocion:
    """El acta de la promoción — portable, sin PII, sellable."""

    permitido: bool
    pin: str
    stage_origen: str
    stage_destino: str
    motivo: str
    evidencia: EvidenciaGolden | None = None
    four_eyes: tuple[str, ...] = ()
    registry_version: int = REGISTRY_VERSION

    def a_dict(self) -> dict[str, Any]:
        d: dict[str, Any] = {
            "permitido": self.permitido,
            "pin": self.pin,
            "stage_origen": self.stage_origen,
            "stage_destino": self.stage_destino,
            "motivo": self.motivo,
            "registry_version": self.registry_version,
        }
        if self.evidencia is not None:
            d["evidencia_golden"] = self.evidencia.a_dict()
        if self.four_eyes:
            d["four_eyes"] = list(self.four_eyes)
        return d


def _validar_transicion(origen: str, destino: str) -> None:
    """El ciclo de vida es una máquina de estados, no un lienzo.

    canary → default (promoción con golden) · default → deprecated
    (retiro con linaje) · deprecated → canary (resurrección
    explícita — permitida pero nombrada). TODO lo demás es error:
    ``default → canary`` escondería un rollback como promoción.
    """
    validas = {
        (STAGE_CANARY, STAGE_DEFAULT),
        (STAGE_DEFAULT, STAGE_DEPRECATED),
        (STAGE_DEPRECATED, STAGE_CANARY),
    }
    if (origen, destino) not in validas:
        raise ValueError(
            f"transición '{origen}' → '{destino}' inválida — el ciclo de "
            "vida es canary→default→deprecated (y deprecated→canary como "
            "resurrección explícita); un rollback se declara, no se "
            "disfraza de promoción"
        )


def _con_reserva(acta_veredicto: str) -> str:
    """Reserva de nombres para el acta (mismo canon del club)."""
    return acta_veredicto.strip().lower()


def promover(
    pin: str,
    destino: str,
    *,
    evidencia: EvidenciaGolden,
    aprobadores: tuple[str, ...] = (),
    actor: str = "platform-owner",
    ledger: Any = None,
    verificar_four_eyes: Any = None,
) -> tuple[ModelSpec, VeredictoPromocion]:
    """Promueve un pin de stage — EL acto de gobierno del modelo.

    La única vía legítima de cambio de stage (charter 5.2):
    1. el pin debe existir y la transición ser válida (máquina de
       estados — sin rollbacks disfrazados);
    2. el golden debe estar VERDE (evidencia adjunta — fail-closed:
       ``ValueError`` si ``evidencia.aprobado`` es falso);
    3. si el destino es ``default``, four-eyes obligatorio (umbral 0
       USD: el modelo primario jamás se mueve por una sola firma) —
       el callable ``verificar_four_eyes`` del club (ADR-0012) o la
       verificación estructural mínima in-process;
    4. el veredicto se sella al ledger existente como evento
       ``promocion_modelo`` con pin viejo/nuevo, evidencia y
       aprobadores — nadie abre un segundo libro.

    Devuelve (nuevo ModelSpec, veredicto). El registro global es
    INMUTABLE en producción real: el cambio vive en el veredicto y
    en el PR que bump REGISTRY_VERSION (línea de falla individual);
    esta función produce el artefacto que ese PR materializa.
    """
    spec = resolver(pin)
    _validar_transicion(spec.stage, destino)

    if not evidencia.aprobado:
        raise ValueError(
            f"promoción de '{pin}' a '{destino}' SIN golden VERDE — "
            "fail-closed: la evidencia no es decoración (charter 5.2: "
            "cada cambio de stage re-ejecuta el golden ANTES de pasar "
            "a default)"
        )

    four_eyes: tuple[str, ...] = ()
    if destino == STAGE_DEFAULT:
        if verificar_four_eyes is not None:
            verificar_four_eyes(pin=pin, aprobadores=aprobadores)
        elif len({_con_reserva(a) for a in aprobadores}) < 2:
            raise ValueError(
                f"promoción de '{pin}' a default exige four-eyes: mínimo "
                "2 aprobadores distintos (umbral 0 USD — el modelo "
                "primario de la flota no se mueve por una sola firma)"
            )
        four_eyes = tuple(sorted(set(aprobadores)))

    nuevo = replace(
        spec,
        stage=destino,
        promovido_por_veredicto=sha256_registry()[:16],
    )
    v = VeredictoPromocion(
        permitido=True,
        pin=pin,
        stage_origen=spec.stage,
        stage_destino=destino,
        motivo=(
            f"golden VERDE ({evidencia.resumen}) · four-eyes {len(four_eyes)} firma(s)"
            if four_eyes
            else f"golden VERDE ({evidencia.resumen})"
        ),
        evidencia=evidencia,
        four_eyes=four_eyes,
    )

    if ledger is not None:
        ledger.registrar(
            actor=actor,
            rol="owner-modelos",
            accion=ACCION_PROMOCION_MODELO,
            recurso=f"modelo:{pin}",
            detalles={
                **v.a_dict(),
                "stage_origen": v.stage_origen,
                "registry_sha256": sha256_registry(),
            },
        )
    return nuevo, v


def aplicar_promocion(nuevo: ModelSpec) -> tuple[ModelSpec, ...]:
    """Materializa una promoción aprobada en el REGISTRY del proceso.

    Devuelve el registro NUEVO (el viejo queda como historia en los
    veredictos del ledger — append-only). En producción el cambio
    permanente exige PR + bump de REGISTRY_VERSION (la suite lo
    exige); esta función es para runtime controlado (tests, canary
    real del proceso) — el gobierno del REPO es el git.
    """
    if nuevo.stage == STAGE_DEFAULT:
        # el que era default se depreca al llegar su sucesor — la
        # transición compuesta canary→default→deprecated es UN acto
        registro: list[ModelSpec] = []
        for m in REGISTRY:
            if m.pin == nuevo.pin:
                registro.append(nuevo)
            elif m.stage == STAGE_DEFAULT and nuevo.stage == STAGE_DEFAULT:
                registro.append(
                    replace(
                        m,
                        stage=STAGE_DEPRECATED,
                        promovido_por_veredicto=sha256_registry()[:16],
                    )
                )
            else:
                registro.append(m)
        _reset_cache()
        return tuple(registro)
    registro = [nuevo if m.pin == nuevo.pin else m for m in REGISTRY]
    _reset_cache()
    return tuple(registro)


def _reset_cache() -> None:
    """Tests/promoción: invalida el cache de alias (mismo patrón que
    prompt_registry tras un registro dinámico). NO toca el registro
    activo — solo su índice derivado."""
    global _alias_cache
    _alias_cache = None


# Registro ACTIVO del proceso (REGISTRY es la línea base del repo;
# _REGISTRY_ACTIVO permite a aplicar_promocion() operar sin mutar la
# constante — la inmutabilidad es del artefacto, no un obstáculo).
_REGISTRY_ACTIVO: tuple[ModelSpec, ...] | None = None


def registro_activo() -> tuple[ModelSpec, ...]:
    """El registro vivo del proceso (línea base o post-promoción)."""
    global _REGISTRY_ACTIVO
    if _REGISTRY_ACTIVO is None:
        _REGISTRY_ACTIVO = REGISTRY
    return _REGISTRY_ACTIVO


def fijar_registro(modelos: tuple[ModelSpec, ...]) -> None:
    """Fija el registro activo del proceso (tests / canary real)."""
    global _REGISTRY_ACTIVO
    _REGISTRY_ACTIVO = tuple(modelos)
    _reset_cache()


# ── Guardian del registry (extensión del 5.1 — mismo diff nombrado) ─


@dataclass(frozen=True)
class FalloRegistry:
    """Una diferencia registry↔manifest/runtime, NOMBRADA."""

    pin: str
    campo: str
    detalle: str


def verificar_registry() -> list[FalloRegistry]:
    """Verifica el registry contra el manifest de flota — espejo vivo.

    La línea de falla individual del 5.1, extendida al gobierno de
    modelos: cada agente LLM del manifest declara ``modelo`` (un
    pin); el registry DEBE tener ese pin registrado y NO deprecated.
    Un pin huérfano (manifest apunta a un modelo que el registry no
    gobierna) o un agente corriendo sobre un pin muerto = fallo
    NOMBRADO — editar sin bump de REGISTRY_VERSION rompe CI diciendo
    exactamente qué pin y qué campo.
    """
    from club_mcp.ai.manifest import FLOTA, TIPO_AGENTE_LLM

    fallos: list[FalloRegistry] = []
    pins_vivos = {m.pin: m for m in registro_activo()}

    for agente in FLOTA:
        if agente.tipo != TIPO_AGENTE_LLM:
            continue
        spec = pins_vivos.get(agente.modelo or "")
        if spec is None:
            fallos.append(
                FalloRegistry(
                    pin=agente.modelo or "(vacío)",
                    campo="registro",
                    detalle=(
                        f"agente '{agente.nombre}' declara modelo "
                        f"'{agente.modelo}' que NO está en el registry "
                        f"v{REGISTRY_VERSION} — default-DENY: un agente "
                        "sobre un pin no gobernado no existe para el "
                        "gobierno (registrarlo + bump REGISTRY_VERSION)"
                    ),
                )
            )
        elif spec.stage == STAGE_DEPRECATED:
            fallos.append(
                FalloRegistry(
                    pin=spec.pin,
                    campo="stage",
                    detalle=(
                        f"agente '{agente.nombre}' corre sobre el pin "
                        f"DEPRECATED '{spec.pin}' — migrar el agente o "
                        "resucitar el pin con promoción explícita "
                        "(deprecated→canary)"
                    ),
                )
            )
        elif agente.nombre not in spec.agentes:
            fallos.append(
                FalloRegistry(
                    pin=spec.pin,
                    campo="agentes",
                    detalle=(
                        f"agente '{agente.nombre}' usa el pin '{spec.pin}' "
                        "pero no está declarado en su lista 'agentes' — el "
                        "JOIN agente↔modelo del registry miente "
                        "(bump REGISTRY_VERSION)"
                    ),
                )
            )
    return fallos
