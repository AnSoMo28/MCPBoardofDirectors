"""Gates del manifiesto de flota + AI Guardian — Ola 5.1 (Q-IAC-01).

La suite que hace del manifest un artefacto EJECUTABLE (ADR-0014):
- censo exacto contra el árbol (19 agentes · 208 tools · superficie
  MCP intacta 19/208/208 — IG-01/IG-04 del consistency);
- un VECTOR por agente (19): nombre, clase, tools con aprobación,
  tipo F35 (workflow_datos vs agente_llm), modelo/presupuesto/prompts
  cuando consume LLM;
- LÍNEA DE FALLA INDIVIDUAL: editar un campo sin bump ⇒ DENY nombrando
  agente+campo (la constitución ejecutable aplicada al registro);
- default-DENY: agente runtime fantasma ⇒ DENY; agente del manifest
  ausente en runtime ⇒ fallo nombrado (el censo no miente);
- sellado al ledger: evento ``veredicto_flota`` con cadena válida,
  sin PII, y determinismo (dos corridas ⇒ mismo sha256 de manifest).

Determinismo total: sin red, sin reloj real (relojes inyectados),
sin modelo LLM — el guardian decide por comparación estructural.
"""

from __future__ import annotations

import pytest

from club_mcp.agents.base import BaseAgent, MCPTool
from club_mcp.ai import manifest as manifest_mod
from club_mcp.ai.guardian import (
    registrar_veredicto,
    verificar_flota,
    verificar_y_registrar,
)
from club_mcp.ai.manifest import (
    FLOTA,
    MANIFEST_VERSION,
    NIVELES_APROBACION,
    TIPO_AGENTE_LLM,
    TIPO_WORKFLOW_DATOS,
    AgenteSpec,
    buscar_agente,
    sha256_manifest,
)
from club_mcp.gobierno.ledger import LedgerGobierno


# ── helpers ───────────────────────────────────────────────────────


def flota_arbol() -> dict[str, type]:
    """La flota viva del árbol, por nombre canónico (agent_name)."""
    import club_mcp.bootstrap as bootstrap_mod

    clases: dict[str, type] = {}
    for mod in bootstrap_mod._AGENT_MODULES:
        cls = bootstrap_mod._agent_class(mod)
        clases[str(getattr(cls, "agent_name", mod))] = cls
    return clases


def ledger_fijo() -> LedgerGobierno:
    """Ledger con reloj inyectado — determinista (misma ley del gobierno)."""
    reloj = iter(f"2026-11-29T12:00:{i:02d}Z" for i in range(200))
    return LedgerGobierno(ts=lambda: next(reloj))


# ── 1 · El censo del manifest ES la flota del árbol ───────────────


class TestCenso:
    def test_19_agentes_208_tools_superficie_intacta(self) -> None:
        assert len(FLOTA) == 19
        assert sum(len(a.tools) for a in FLOTA) == 208  # G70: +list_members (member_360)

    def test_flota_verde_contra_el_arbol(self) -> None:
        v = verificar_flota()
        assert v.permitido, v.resumen()
        assert v.agentes_verificados == 19
        assert v.tools_verificadas == 208  # G70: +list_members

    def test_taxonomia_f35_declarada(self) -> None:
        tipos = {a.tipo for a in FLOTA}
        assert tipos == {TIPO_AGENTE_LLM, TIPO_WORKFLOW_DATOS}
        llm = [a.nombre for a in FLOTA if a.tipo == TIPO_AGENTE_LLM]
        assert len(llm) == 6
        # los 6 agentes LLM del árbol (verificado por consumo real)
        assert set(llm) == {
            "family_profile",
            "cultural_social",
            "document_intelligence",
            "satisfaction",
            "advisor_intelligence",
            "ml_intelligence",
        }

    def test_niveles_aprobacion_son_los_vivos(self) -> None:
        arbol = flota_arbol()
        vivos: set[str] = set()
        for cls in arbol.values():
            for attr in dir(cls):
                m = getattr(cls, attr, None)
                if callable(m) and getattr(m, "_mcp_tool", False):
                    vivos.add(str(m._tool_approval.value))
        assert vivos == set(NIVELES_APROBACION)


# ── 2 · Un vector por agente (los 19) ─────────────────────────────


class TestVectoresPorAgente:
    @pytest.mark.parametrize("spec", FLOTA, ids=[a.nombre for a in FLOTA])
    def test_vector_agente(self, spec: AgenteSpec) -> None:
        arbol = flota_arbol()
        cls = arbol.get(spec.nombre)
        assert cls is not None, f"{spec.nombre}: declarado pero ausente en el árbol"
        # nombre canónico
        assert getattr(cls, "agent_name", None) == spec.nombre
        # clase exacta
        assert cls.__name__ == spec.clase, (
            f"{spec.nombre}: manifest declara {spec.clase}, árbol tiene {cls.__name__}"
        )
        # tools EXACTAS con aprobación EXACTA
        tools_arbol: dict[str, str] = {}
        for attr in dir(cls):
            m = getattr(cls, attr, None)
            if callable(m) and getattr(m, "_mcp_tool", False):
                tools_arbol[str(m._tool_name)] = str(m._tool_approval.value)
        assert tools_arbol == spec.tools, (
            f"{spec.nombre}: drift de tools — árbol={sorted(tools_arbol)} "
            f"manifest={sorted(spec.tools)}"
        )
        # contrato por tipo
        if spec.tipo == TIPO_AGENTE_LLM:
            assert spec.modelo, f"{spec.nombre}: agente_llm declara modelo"
            assert spec.presupuesto_llamadas is not None
            # los prompts declarados existen en el registry vivo
            from club_mcp.ai.prompt_registry import get_prompt

            for p in spec.prompts:
                get_prompt(p)  # KeyError si no existe — eso ES el gate
        else:
            assert spec.modelo is None
            assert spec.presupuesto_llamadas is None
            assert spec.prompts == ()


# ── 3 · Línea de falla individual (LEY 12) ────────────────────────


class TestLineaDeFallaIndividual:
    def test_tool_clandestina_falla_nombrando_agente_y_campo(self) -> None:
        from club_mcp.hitl.approval_types import ApprovalLevel

        base = flota_arbol()
        finance_original = base["finance"]

        class FinanceHack(finance_original):
            agent_name = "finance"

            @MCPTool("finance_tool_clandestina", "añadida sin bump", ApprovalLevel.AUTO)
            def tool_clandestina(self) -> dict:
                return {}

        base["finance"] = FinanceHack
        v = verificar_flota(clases=base)
        assert not v.permitido
        # el fallo NOMBRA el agente, el campo y la tool
        fallos_tools = [f for f in v.fallos if f.agente == "finance" and f.campo == "tools"]
        assert any("finance_tool_clandestina" in f.detalle for f in fallos_tools)

    def test_cambio_de_aprobacion_falla_sin_tocar_conteo(self) -> None:
        """El ataque silencioso: misma cantidad de tools, nivel cambiado."""

        arbol = flota_arbol()
        spec = buscar_agente("family_profile")
        assert spec is not None
        tools_mutadas = dict(spec.tools)
        primera = next(iter(tools_mutadas))
        tools_mutadas[primera] = "hitl" if tools_mutadas[primera] != "hitl" else "semi_auto"
        spec_hack = AgenteSpec(
            nombre=spec.nombre,
            modulo=spec.modulo,
            clase=spec.clase,
            descripcion=spec.descripcion,
            tipo=spec.tipo,
            dueño=spec.dueño,
            tools=tools_mutadas,
            modelo=spec.modelo,
            presupuesto_llamadas=spec.presupuesto_llamadas,
            prompts=spec.prompts,
        )
        original_flo = manifest_mod.FLOTA
        try:
            manifest_mod.FLOTA = original_flo[:0] + tuple(
                spec_hack if a.nombre == "family_profile" else a for a in original_flo
            )
            v = verificar_flota(clases=arbol)
            assert not v.permitido
            assert any(
                f.agente == "family_profile" and f.campo == "tools" and primera in f.detalle
                for f in v.fallos
            )
        finally:
            manifest_mod.FLOTA = original_flo


# ── 4 · default-DENY ──────────────────────────────────────────────


class TestDefaultDeny:
    def test_agente_fantasma_es_deny(self) -> None:
        class FantasmaAgent(BaseAgent):
            agent_name = "fantasma_sin_registro"
            description = "añadido al runtime sin manifest"

            def _register_tools(self) -> None: ...

        arbol = flota_arbol()
        arbol["fantasma_sin_registro"] = FantasmaAgent
        v = verificar_flota(clases=arbol)
        assert not v.permitido
        assert any(f.agente == "fantasma_sin_registro" and f.campo == "registro" for f in v.fallos)

    def test_agente_del_manifest_ausente_en_runtime_falla(self) -> None:
        arbol = flota_arbol()
        del arbol["wellness"]
        v = verificar_flota(clases=arbol)
        assert not v.permitido
        assert any(f.agente == "wellness" and f.campo == "presencia" for f in v.fallos)


# ── 5 · Sellado al ledger (el registro ES evento del gobierno) ────


class TestSelladoLedger:
    def test_veredicto_se_sella_con_cadena_valida(self) -> None:
        led = ledger_fijo()
        verificar_y_registrar(led)
        ev = led.eventos()[-1]
        assert ev.accion == "veredicto_flota"
        assert ev.actor == "ai-guardian"
        assert ev.detalles["permitido"] is True
        assert ev.detalles["manifest_version"] == MANIFEST_VERSION
        assert ev.detalles["agentes_verificados"] == 19
        assert ev.detalles["tools_verificadas"] == 208  # G70: +list_members
        informe = led.verificar_cadena()
        assert informe.ok, informe

    def test_deny_tambien_se_sella_con_muestra_de_fallos(self) -> None:
        class FantasmaAgent(BaseAgent):
            agent_name = "intruso"
            description = "sin registro"

            def _register_tools(self) -> None: ...

        arbol = flota_arbol()
        arbol["intruso"] = FantasmaAgent
        v = verificar_flota(clases=arbol)
        led = ledger_fijo()
        registrar_veredicto(v, ledger=led)
        ev = led.eventos()[-1]
        assert ev.detalles["permitido"] is False
        assert ev.detalles["fallos_total"] >= 1
        muestra = ev.detalles["fallos_muestra"]
        assert muestra[0]["agente"] == "intruso"

    def test_sin_pii_en_detalles(self) -> None:
        led = ledger_fijo()
        verificar_y_registrar(led)
        ev = led.eventos()[-1]
        # nada de PII: claves y valores son conteos/hashes/decisiones
        texto = repr(ev.detalles).lower()
        for prohibido in ("email", "teléfono", "telefono", "member_id", "family_id", "@"):
            assert prohibido not in texto


# ── 6 · Determinismo ──────────────────────────────────────────────


class TestDeterminismo:
    def test_sha256_manifest_estable(self) -> None:
        assert sha256_manifest() == sha256_manifest()

    def test_dos_veredictos_identicos_sin_reloj(self) -> None:
        v1 = verificar_flota()
        v2 = verificar_flota()
        assert v1 == v2  # frozen dataclass — igualdad estructural

    def test_manifest_canon_roundtrip(self) -> None:
        import json

        texto = manifest_mod.manifest_a_json()
        d = json.loads(texto)
        assert d["version"] == MANIFEST_VERSION
        assert len(d["agentes"]) == 19


# ── 7 · Contrato del AgenteSpec (validación de estructura) ────────


class TestContratoSpec:
    def test_workflow_con_modelo_rechazado(self) -> None:
        with pytest.raises(ValueError, match="workflow_datos no declara"):
            AgenteSpec(
                nombre="x",
                modulo="x",
                clase="X",
                descripcion="",
                tipo=TIPO_WORKFLOW_DATOS,
                modelo="claude-sonnet-4-20250514",
            )

    def test_llm_sin_modelo_rechazado(self) -> None:
        with pytest.raises(ValueError, match="DECLARA modelo"):
            AgenteSpec(
                nombre="x",
                modulo="x",
                clase="X",
                descripcion="",
                tipo=TIPO_AGENTE_LLM,
            )

    def test_nivel_muerto_rechazado(self) -> None:
        with pytest.raises(ValueError, match="ApprovalLevel vivo"):
            AgenteSpec(
                nombre="x",
                modulo="x",
                clase="X",
                descripcion="",
                tipo=TIPO_WORKFLOW_DATOS,
                tools={"x_tool": "ultra_admin"},
            )
