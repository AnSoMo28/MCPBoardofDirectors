"""Gates del model registry + presupuesto MG-04 — Ola 5.2 (Q-IAC-02).

La suite que hace del gobierno de modelos un artefacto EJECUTABLE
(ADR-0015):
- censo del registry contra el manifest VIVO (los 6 agentes LLM
  declaran pines registrados · JOIN agente↔modelo honesto · ningún
  agente sobre un pin deprecated);
- LÍNEA DE FALLA INDIVIDUAL: pin huérfano / agente sobre deprecated
  / JOIN que miente ⇒ fallo NOMBRANDO pin+campo;
- default-DENY de ``resolver()`` (modelo no registrado no existe
  para el gobierno) + fail-closed estructural de ModelSpec (pin
  inválido · stage muerto · coste negativo · sobre vacío);
- máquina de estados de promoción (canary→default→deprecated, sin
  rollbacks disfrazados) + four-eyes obligatorio a default + golden
  VERDE como evidencia adjunta (fail-closed sin él);
- la promoción sellada al ledger existente (evento promocion_modelo
  con cadena válida, sin PII);
- MG-04 en _acall: el sobre por request rechaza ANTES del SDK
  nombrando pin+límite · pin no registrado ⇒ rechazo estructurado ·
  el pin gobernado viaja en la respuesta · contrato RV-1 intacto.

Determinismo total: sin red, sin reloj real, sin LLM — el registry
decide por comparación estructural.
"""

from __future__ import annotations

import pytest

from club_mcp.ai import model_registry as mr
from club_mcp.ai.manifest import FLOTA, TIPO_AGENTE_LLM
from club_mcp.ai.model_registry import (
    ALIAS_DEFAULT,
    PRESUPUESTO_REQUEST_TOKENS_DEFAULT,
    REGISTRY,
    REGISTRY_VERSION,
    STAGE_CANARY,
    STAGE_DEFAULT,
    STAGE_DEPRECATED,
    EvidenciaGolden,
    ModelSpec,
    VeredictoPromocion,
    aplicar_promocion,
    evidencia_golden_viva,
    fijar_registro,
    promover,
    registro_activo,
    resolver,
    sha256_registry,
    sobre_de,
    verificar_registry,
)
from club_mcp.gobierno.ledger import LedgerGobierno


# ── helpers ────────────────────────────────────────────────────────


def _agents_llm() -> list[str]:
    return [a.nombre for a in FLOTA if a.tipo == TIPO_AGENTE_LLM]


@pytest.fixture(autouse=True)
def _registry_linea_base():
    """Cada test arranca del registry del repo (sin mutaciones fugitivas)."""
    fijar_registro(REGISTRY)
    yield
    fijar_registro(REGISTRY)


def _ev(aprobado: bool = True) -> EvidenciaGolden:
    return EvidenciaGolden(
        aprobado=aprobado,
        specs_verificados=41,
        sha256_golden="abc123def4567890",
        resumen="golden 41/41 (test)",
    )


# ══════════════════════════════════════════════════════════════════
# 1 · CENSO — el registry es espejo verificado de la política viva
# ══════════════════════════════════════════════════════════════════


def test_censo_pins_registrados():
    """Los 3 pines de la línea base: sonnet (default) · haiku (canary) ·
    qwen fallback (deprecated como red de seguridad)."""
    pins = {m.pin: m.stage for m in registro_activo()}
    assert pins == {
        "claude-sonnet-4-20250514": STAGE_DEFAULT,
        "claude-3-5-haiku-20241022": STAGE_CANARY,
        "qwen2.5:7b": STAGE_DEPRECATED,
    }


def test_censo_join_agentes_manifest():
    """El JOIN agente↔modelo: los 6 agentes LLM del manifest están
    declarados en el pin default — el censo no miente."""
    spec = resolver("claude-sonnet-4-20250514")
    assert set(_agents_llm()) == set(spec.agentes)


def test_censo_un_default_un_canary():
    """La invariante de alias: cada stage a LO MÁS un pin (el mapa de
    alias se construye sin ValueError = la invariante vive)."""
    am = mr._alias_map()
    assert ALIAS_DEFAULT in am
    assert am[ALIAS_DEFAULT].pin == "claude-sonnet-4-20250514"


def test_version_y_sha_estables():
    """Determinismo: mismo registry ⇒ mismo sha256 (dos llamadas)."""
    assert sha256_registry() == sha256_registry()
    assert len(sha256_registry()) == 64
    assert REGISTRY_VERSION == 1


def test_verificar_registry_linea_base_verde():
    """La línea base pasa el guardian: 0 fallos contra el manifest."""
    assert verificar_registry() == []


# ══════════════════════════════════════════════════════════════════
# 2 · LÍNEA DE FALLA INDIVIDUAL (LEY 12 — el diff nombrado)
# ══════════════════════════════════════════════════════════════════


def test_fallo_pin_huerfano_del_manifest():
    """Un agente LLM cuyo modelo NO está en el registry ⇒ fallo
    nombrando agente+pin (default-DENY del gobierno de modelos)."""
    from club_mcp.ai.manifest import AgenteSpec

    huérfano = AgenteSpec(
        nombre="agente_fantasma_llm",
        modulo="x",
        clase="X",
        descripcion="x",
        tipo=TIPO_AGENTE_LLM,
        modelo="claude-opus-99-fantasma",
        tools={},
    )
    flota_con_fantasma = (*FLOTA, huérfano)
    import club_mcp.ai.model_registry as mod

    original = mod.verificar_registry.__code__
    try:
        # monkey-patch mínimo: verificar contra flota extendida
        import club_mcp.ai.manifest as manifest_mod

        floja_vieja = manifest_mod.FLOTA
        manifest_mod.FLOTA = flota_con_fantasma
        fallos = verificar_registry()
        assert len(fallos) == 1
        assert fallos[0].pin == "claude-opus-99-fantasma"
        assert "agente_fantasma_llm" in fallos[0].detalle
        assert "NO está en el registry" in fallos[0].detalle
    finally:
        manifest_mod.FLOTA = floja_vieja
        assert mod.verificar_registry.__code__ == original


def test_fallo_agente_sobre_deprecated():
    """Agente del manifest corriendo sobre pin deprecated ⇒ fallo
    nombrando el stage (migrar o resucitar con promoción explícita)."""
    import club_mcp.ai.manifest as manifest_mod

    floja_vieja = manifest_mod.FLOTA
    try:
        manifest_mod.FLOTA = tuple(
            a.__class__(
                **{**a.__dict__, "modelo": "qwen2.5:7b"}
                if a.tipo == TIPO_AGENTE_LLM
                else {**a.__dict__}
            )
            for a in FLOTA
        )
        fallos = verificar_registry()
        assert fallos and all(f.campo == "stage" for f in fallos)
        assert "DEPRECATED" in fallos[0].detalle
    finally:
        manifest_mod.FLOTA = floja_vieja


def test_fallo_join_que_miente():
    """Agente que usa el pin pero no está en su lista 'agentes' ⇒ el
    JOIN del registry miente (fallo nombrado, campo 'agentes')."""
    spec_mentiroso = (
        *(m for m in REGISTRY if m.pin != "claude-sonnet-4-20250514"),
        ModelSpec(
            pin="claude-sonnet-4-20250514",
            proveedor="anthropic",
            stage=STAGE_DEFAULT,
            descripcion="sin los 6 agentes",
            agentes=("family_profile",),  # miente: faltan 5
            input_mil_tokens_usd=3.0,
            output_mil_tokens_usd=15.0,
        ),
    )
    fijar_registro(spec_mentiroso)
    fallos = verificar_registry()
    assert len(fallos) == 5  # los 5 agentes ausentes del JOIN
    assert all(f.campo == "agentes" for f in fallos)


# ══════════════════════════════════════════════════════════════════
# 3 · DEFAULT-DENY + FAIL-CLOSED ESTRUCTURAL
# ══════════════════════════════════════════════════════════════════


def test_resolver_modelo_no_registrado_es_deny_nombrado():
    """El corazón del pinning: un modelo sin pin/stage/sobre NO existe
    para el gobierno — ValueError nombrando al huérfano."""
    with pytest.raises(ValueError, match=r"gpt-99-clandestino.*NO está registrado"):
        resolver("gpt-99-clandestino")


def test_resolver_alias_default_vivo():
    """resolver() sin argumento = el alias default (el @champion)."""
    assert resolver(None).pin == "claude-sonnet-4-20250514"


def test_spec_pin_invalido_falla_cerrado():
    """'latest' NO es un pin (alias móvil = trampa de reproducibilidad):
    sintácticamente calza, semánticamente es un ALIAS — vetado."""
    with pytest.raises(ValueError, match="pin 'latest' es un ALIAS"):
        ModelSpec(
            pin="latest",
            proveedor="anthropic",
            stage=STAGE_CANARY,
            descripcion="x",
        )
    with pytest.raises(ValueError, match="pin 'X-UpperCase' inválido"):
        ModelSpec(
            pin="X-UpperCase",
            proveedor="anthropic",
            stage=STAGE_CANARY,
            descripcion="x",
        )


def test_spec_stage_muerto_falla():
    with pytest.raises(ValueError, match="stage 'produccion' inválido"):
        ModelSpec(
            pin="claude-x-20270101",
            proveedor="anthropic",
            stage="produccion",
            descripcion="x",
        )


def test_spec_coste_negativo_falla():
    """Coste negativo = inventar dinero — jamás."""
    with pytest.raises(ValueError, match="costes negativos"):
        ModelSpec(
            pin="claude-x-20270101",
            proveedor="anthropic",
            stage=STAGE_CANARY,
            descripcion="x",
            input_mil_tokens_usd=-1.0,
        )


def test_spec_sobre_vacio_falla():
    """Un agente sin sobre es un agente que no paga."""
    with pytest.raises(ValueError, match="presupuesto_request_tokens"):
        ModelSpec(
            pin="claude-x-20270101",
            proveedor="anthropic",
            stage=STAGE_CANARY,
            descripcion="x",
            presupuesto_request_tokens=0,
        )


def test_alias_duplicado_falla_cerrado():
    """Dos pines en 'default' = nadie sabe qué corre."""
    duplicado = (
        *REGISTRY,
        ModelSpec(
            pin="claude-opus-4-20260101",
            proveedor="anthropic",
            stage=STAGE_DEFAULT,
            descripcion="segundo default clandestino",
        ),
    )
    fijar_registro(duplicado)
    with pytest.raises(ValueError, match=r"ocupado por.*y.*claude-opus"):
        resolver(None)


# ══════════════════════════════════════════════════════════════════
# 4 · PROMOCIÓN — el acto de gobierno (LEY 12)
# ══════════════════════════════════════════════════════════════════


def test_maquina_de_estados_rechaza_rollback_disfrazado():
    """default → canary es un rollback disfrazado de promoción: NO."""
    with pytest.raises(ValueError, match=r"transición 'default' → 'canary' inválida"):
        promover(
            "claude-sonnet-4-20250514",
            STAGE_CANARY,
            evidencia=_ev(),
            aprobadores=("a", "b"),
        )


def test_promocion_sin_golden_verde_es_fail_closed():
    """La evidencia no es decoración: sin golden VERDE no hay acto."""
    with pytest.raises(ValueError, match="SIN golden VERDE"):
        promover(
            "claude-3-5-haiku-20241022",
            STAGE_DEFAULT,
            evidencia=_ev(aprobado=False),
            aprobadores=("a", "b"),
        )


def test_promocion_a_default_exige_four_eyes():
    """Una sola firma NO mueve el modelo primario de la flota."""
    with pytest.raises(ValueError, match=r"four-eyes.*2 aprobadores"):
        promover(
            "claude-3-5-haiku-20241022",
            STAGE_DEFAULT,
            evidencia=_ev(),
            aprobadores=("solo-yo",),
        )


def test_promocion_valida_produce_veredicto_con_acta():
    """canary → default con golden + 2 firmas: veredicto permitido con
    pin origen/destino, evidencia y four-eyes en el acta."""
    nuevo, v = promover(
        "claude-3-5-haiku-20241022",
        STAGE_DEFAULT,
        evidencia=_ev(),
        aprobadores=("ana", "bob"),
    )
    assert isinstance(v, VeredictoPromocion)
    assert v.permitido is True
    assert v.stage_origen == STAGE_CANARY
    assert v.stage_destino == STAGE_DEFAULT
    assert v.four_eyes == ("ana", "bob")
    assert v.evidencia is not None and v.evidencia.aprobado
    assert nuevo.stage == STAGE_DEFAULT


def test_promocion_se_sella_al_ledger_existente():
    """El veredicto llega al MISMO libro: evento promocion_modelo con
    cadena válida y el pin como recurso — nadie abre un segundo libro."""
    ledger = LedgerGobierno()
    promover(
        "claude-3-5-haiku-20241022",
        STAGE_DEFAULT,
        evidencia=_ev(),
        aprobadores=("ana", "bob"),
        ledger=ledger,
    )
    ev = ledger.eventos()[-1]
    assert ev.accion == mr.ACCION_PROMOCION_MODELO
    assert ev.recurso == "modelo:claude-3-5-haiku-20241022"
    assert ev.detalles["evidencia_golden"]["aprobado"] is True
    assert ev.detalles["four_eyes"] == ["ana", "bob"]
    # cadena válida: el hash del evento calza con su cálculo
    assert ev.calcular_hash(ev.prev_hash) == ev.hash


def test_aplicar_promocion_depreca_al_predecesor():
    """La transición compuesta: al promover haiku a default, sonnet
    pasa a deprecated en el registro del proceso (linaje vivo)."""
    haiku = resolver("claude-3-5-haiku-20241022")
    nuevo, _ = promover(
        "claude-3-5-haiku-20241022",
        STAGE_DEFAULT,
        evidencia=_ev(),
        aprobadores=("ana", "bob"),
    )
    registro = aplicar_promocion(nuevo)
    stages = {m.pin: m.stage for m in registro}
    assert stages["claude-3-5-haiku-20241022"] == STAGE_DEFAULT
    assert stages["claude-sonnet-4-20250514"] == STAGE_DEPRECATED
    # y el guardian ahora NOMBRA la deuda: 6 agentes sobre deprecated
    fijar_registro(registro)
    fallos = verificar_registry()
    assert fallos and all(f.campo == "stage" for f in fallos)
    assert haiku.pin == "claude-3-5-haiku-20241022"


# ══════════════════════════════════════════════════════════════════
# 5 · EVIDENCIA GOLDEN VIVA (el hard-gate 3.4 como criterio 5.2)
# ══════════════════════════════════════════════════════════════════


def test_evidencia_golden_viva_verde():
    """El golden del árbol está VIGENTE: 41/41 specs — promocionable."""
    ev = evidencia_golden_viva()
    assert ev.aprobado is True
    assert ev.specs_verificados == 41
    assert len(ev.sha256_golden) == 16


# ══════════════════════════════════════════════════════════════════
# 6 · MG-04 — presupuesto por request en el flujo reactivo
# ══════════════════════════════════════════════════════════════════


def _wrapper(inner_model: str | None):
    """ResilientClaudeService con inner fake (como la suite RV-1)."""
    from club_mcp.ai.resilience import (
        CircuitBreaker,
        ResilientClaudeService,
        TokenUsageLedger,
    )

    class _Inner:
        def __init__(self, model: str | None) -> None:
            if model is not None:
                self.model = model

    class _Response:
        def __init__(self) -> None:
            class _C:
                text = "ok"

            class _U:
                input_tokens = 10
                output_tokens = 5

            c = _C()
            self.content = [c]
            self.stop_reason = "end_turn"
            self.usage = _U()

    svc = ResilientClaudeService(
        inner=_Inner(inner_model),  # type: ignore[arg-type]
        max_attempts=1,
        breaker=CircuitBreaker(name="t"),
        fallback=None,
        ledger=TokenUsageLedger(daily_budget=1_000_000),
        use_fallback=False,
    )

    async def _attempt(system_prompt, user_prompt, max_tokens, history):
        return _Response()

    svc._attempt = _attempt  # type: ignore[method-assign]
    return svc


@pytest.mark.asyncio
async def test_mg04_sobre_rechaza_antes_del_sdk():
    """El sobre del pin decide ANTES del intento físico: un request
    que excede entrada+salida sale sin tocar el SDK, nombrando el
    pin y el límite (fail-closed, sin LLM en el camino)."""
    svc = _wrapper("claude-sonnet-4-20250514")
    out = await svc._acall("sys" * 50_000, "usr", 2048)
    assert out["error"] == "budget_request_excedido"
    br = out["budget_request"]
    assert br["pin"] == "claude-sonnet-4-20250514"
    assert br["sobre_tokens"] == PRESUPUESTO_REQUEST_TOKENS_DEFAULT
    assert br["entrada_estimada_tokens"] + br["max_tokens"] > br["sobre_tokens"]
    # honestidad del rechazo: 0 tokens consumidos
    assert out["usage"] == {"input_tokens": 0, "output_tokens": 0}


@pytest.mark.asyncio
async def test_mg04_request_dentro_del_sobre_pasa_y_lleva_pin():
    """Dentro del sobre: la llamada corre y el pin GOBERNADO viaja en
    la respuesta (evidencia para el caller, contrato RV-1 intacto)."""
    svc = _wrapper("claude-sonnet-4-20250514")
    out = await svc._acall("sys corto", "usr corto", 512)
    assert out["content"] == "ok"
    assert out["pin_modelo"] == "claude-sonnet-4-20250514"
    # el contrato RV-1 de usage sigue EXACTO: 2 llaves + prompt opcional
    assert set(out["usage"]) == {"input_tokens", "output_tokens"}


@pytest.mark.asyncio
async def test_mg04_pin_no_registrado_rechazo_estructurado():
    """default-DENY en el flujo reactivo: pin huérfano ⇒ rechazo
    nombrado (modelo_no_registrado), no crash de la flota."""
    svc = _wrapper("gpt-99-clandestino")
    out = await svc._acall("sys", "usr", 100)
    assert out["error"] == "modelo_no_registrado"
    assert "NO está registrado" in out["budget_request"]["mensaje"]


@pytest.mark.asyncio
async def test_mg04_inner_sin_modelo_pasa_por_el_default_del_registry():
    """Inner de prueba sin .model: resuelve por ALIAS default — el
    contrato de orquestación (_acall) no rompe a los fakes."""
    svc = _wrapper(None)
    out = await svc._acall("sys", "usr", 100)
    assert out["content"] == "ok"
    assert out["pin_modelo"] == "claude-sonnet-4-20250514"


def test_sobre_por_alias_default():
    """sobre_de() consulta el alias — la API corta de MG-04."""
    assert sobre_de(None) == PRESUPUESTO_REQUEST_TOKENS_DEFAULT
    assert sobre_de("claude-3-5-haiku-20241022") == 8_000


# ══════════════════════════════════════════════════════════════════
# 7 · SIN PII + PORTABILIDAD
# ══════════════════════════════════════════════════════════════════


def test_canon_sin_pii_determinista():
    """El canon del registry: claves ordenadas, sin PII (pines y
    números — nada de socios), mismo sha en dos serializaciones."""
    j1 = mr.registry_a_json()
    j2 = mr.registry_a_json()
    assert j1 == j2
    for prohibido in ("socio", "member_id", "email", "@club"):
        assert prohibido not in j1


def test_veredicto_promocion_portable_sin_pii():
    v = VeredictoPromocion(
        permitido=True,
        pin="claude-x",
        stage_origen=STAGE_CANARY,
        stage_destino=STAGE_DEFAULT,
        motivo="golden VERDE",
        evidencia=_ev(),
        four_eyes=("ana", "bob"),
    ).a_dict()
    assert v["evidencia_golden"]["aprobado"] is True
    assert "four_eyes" in v
