"""Gates de RAI como código sellado — Ola 5.4 (Q-IAC-04).

La suite que hace de la gobernanza de IA un artefacto EJECUTABLE
(ADR-0017):
- censo del manifest: los 7 pilares del charter, únicos, cada uno
  mapeado a una función del ciclo NIST AI RMF y con evidencia
  declarada (un pilar sin evidencia es falsa compliance);
- evidencia VIVA: cada símbolo citado por cada pilar existe en su
  módulo (un refactor que borra la evidencia rompe CI nombrando
  pilar+módulo+símbolo);
- veredicto por pilar sobre el árbol real: flota con dueños y
  niveles (accountability) · registry con pin default y alias
  vetados (transparencia) · política de memoria VERDE (privacidad)
  · constitución cargable + four-eyes + motor (seguridad) · juez
  con HARD GATE (fairness) · circuitos + sobre positivo (robustez)
  · ledger encadena + bundle + CLI del tercero (auditoría);
- líneas de falla individuales: pilar sin evidencia · símbolo
  muerto · censo roto · función RMF inventada · verificador que
  explota (el guardian nombra, no muere);
- sellado portable: sha256 del manifest determinista · veredicto
  sellable al ledger como evento veredicto_rai sin PII.

Determinismo total: sin red, sin reloj real, sin LLM — el pilar
decide por presencia de símbolos y veredictos vivos.
"""

from __future__ import annotations

import pytest

from club_mcp.ai.rai import (
    ACCION_VEREDICTO_RAI,
    FUNCIONES_RMF,
    NOMBRES_PILARES,
    PILARES,
    RAI_VERSION,
    VeredictoRAI,
    evaluar_rai,
    rai_a_dict,
    rai_a_json,
    registrar_veredicto_rai,
    sha256_rai,
    verificar_rai,
)
from club_mcp.gobierno.ledger import LedgerGobierno


# ── censo del manifest ─────────────────────────────────────────────


class TestCenso:
    def test_los_7_pilares_del_charter_exactos(self):
        assert NOMBRES_PILARES == (
            "accountability",
            "transparencia",
            "privacidad",
            "seguridad",
            "fairness",
            "robustez",
            "auditoria",
        )

    def test_version_1_y_sin_duplicados(self):
        assert RAI_VERSION == 1
        assert len(set(NOMBRES_PILARES)) == len(NOMBRES_PILARES)

    def test_cada_pilar_mapeado_a_funcion_rmf_valida(self):
        for pilar in PILARES:
            assert pilar.funcion_rmf in FUNCIONES_RMF, f"pilar '{pilar.nombre}' fuera del ciclo RMF"

    def test_las_4_funciones_rmf_del_ciclo_nist(self):
        assert FUNCIONES_RMF == ("gobernar", "mapear", "medir", "gestionar")

    def test_cada_pilar_declara_evidencia(self):
        for pilar in PILARES:
            assert pilar.evidencias, f"pilar '{pilar.nombre}' sin evidencia"

    def test_cada_pilar_declara_declaracion_legible(self):
        for pilar in PILARES:
            assert len(pilar.declaracion) > 20, f"pilar '{pilar.nombre}' con declaración vacía"

    def test_todo_modulo_de_evidencia_es_del_arbol_vivo(self):
        # los módulos citados: el gobierno (4.x) y la capa ai (5.x) —
        # nada de módulos inventados que siempre importen bien.
        prefijos_validos = ("club_mcp.gobierno.", "club_mcp.ai.", "club_mcp.hitl.")
        for pilar in PILARES:
            for modulo in pilar.evidencias:
                assert modulo.startswith(prefijos_validos), (
                    f"pilar '{pilar.nombre}' cita módulo fuera del árbol gobernado: {modulo}"
                )


# ── export y sellado ───────────────────────────────────────────────


class TestSellado:
    def test_rai_a_dict_estructura_canonica(self):
        d = rai_a_dict()
        assert d["version"] == RAI_VERSION
        assert len(d["pilares"]) == 7
        assert d["funciones_rmf"] == list(FUNCIONES_RMF)

    def test_json_determinista(self):
        assert rai_a_json() == rai_a_json()

    def test_sha256_estable_64_hex(self):
        h = sha256_rai()
        assert len(h) == 64
        assert h == sha256_rai()

    def test_sha_cambia_si_el_manifest_cambia(self):
        # el sha amarra el censo completo: un pilar editado sin bump
        # cambia el hash (el veredicto sellado detecta el drift).
        original = rai_a_json()
        d = rai_a_dict()
        d["pilares"][0]["declaracion"] = "editado sin bump"
        import json

        editado = json.dumps(d, sort_keys=True, ensure_ascii=False)
        assert editado != original


# ── veredicto sobre el árbol real ──────────────────────────────────


class TestVeredictoLineaBase:
    def test_evaluar_rai_verde_sobre_el_arbol(self):
        v = evaluar_rai()
        assert v.permitido, f"esperado VERDE, fallos: {v.fallos[:3]}"
        assert v.pilares_verificados == 7
        assert v.evidencias_verificadas == sum(
            len(s) for p in PILARES for s in p.evidencias.values()
        )

    def test_resumen_verde_nombra_pilares_y_evidencias(self):
        v = evaluar_rai()
        assert v.permitido
        assert "7 pilares" in v.resumen()
        assert "evidencias vivas" in v.resumen()

    def test_resumen_deny_nombra_pilar_y_campo(self):
        v = VeredictoRAI(
            permitido=False,
            rai_version=1,
            rai_sha256="x" * 64,
            pilares_verificados=7,
            evidencias_verificadas=0,
            fallos=(
                verificar_rai.__wrapped__.__globals__["FalloRAI"](
                    pilar="privacidad", campo="evidencia", detalle="muerta"
                )
                if hasattr(verificar_rai, "__wrapped__")
                else None,
            ),
        )
        # construir directo con la clase real para no depender de wrap
        from club_mcp.ai.rai import FalloRAI

        v = VeredictoRAI(
            permitido=False,
            rai_version=1,
            rai_sha256="x" * 64,
            pilares_verificados=7,
            evidencias_verificadas=0,
            fallos=(FalloRAI(pilar="privacidad", campo="evidencia", detalle="muerta"),),
        )
        assert "privacidad" in v.resumen()
        assert "evidencia" in v.resumen()


# ── pilar por pilar (línea de falla individual) ────────────────────


class TestPilarAccountability:
    def test_flota_con_duenos_y_niveles_vivos(self):
        from club_mcp.ai.rai import _verificar_accountability

        assert _verificar_accountability() == []

    def test_agente_sin_duenio_es_fallo_nombrado(self, monkeypatch):
        from dataclasses import replace

        import club_mcp.ai.manifest as manifest_mod
        from club_mcp.ai.rai import _verificar_accountability

        original = manifest_mod.FLOTA
        # copia ROTA del primer agente (replace — jamás mutar el
        # frozen compartido del manifest: la suite anterior lo cazó)
        roto = replace(original[0], dueño="")
        monkeypatch.setattr(manifest_mod, "FLOTA", (roto, *original[1:]))
        fallos = _verificar_accountability()
        assert any(f.campo == "dueño" and original[0].nombre in f.detalle for f in fallos)


class TestPilarTransparencia:
    def test_registry_vivo_con_default_y_alias_vetados(self):
        from club_mcp.ai.rai import _verificar_transparencia

        assert _verificar_transparencia() == []

    def test_piso_de_alias_prohibidos(self):
        from club_mcp.ai.model_registry import _ALIAS_PROHIBIDOS

        assert {"latest", "stable", "production", "prod", "default"} <= set(_ALIAS_PROHIBIDOS)


class TestPilarPrivacidad:
    def test_politica_de_memoria_verde_como_voto(self):
        from club_mcp.ai.rai import _verificar_privacidad

        assert _verificar_privacidad() == []


class TestPilarSeguridad:
    def test_constitucion_motor_y_four_eyes_vivos(self):
        from club_mcp.ai.rai import _verificar_seguridad

        assert _verificar_seguridad() == []

    def test_constitucion_carga_de_verdad(self):
        from club_mcp.gobierno.constitucion import Constitucion, cargar_constitucion

        c = cargar_constitucion()
        assert isinstance(c, Constitucion)


class TestPilarFairness:
    def test_juez_con_hard_gate(self):
        from club_mcp.ai.rai import _verificar_fairness

        assert _verificar_fairness() == []

    def test_hard_gate_textual_en_el_juez(self):
        import inspect

        from club_mcp.ai import llm_judge

        fuente = inspect.getsource(llm_judge.judge_response)
        assert "HARD GATE" in fuente


class TestPilarRobustez:
    def test_circuitos_fallback_y_sobre_vivos(self):
        from club_mcp.ai.rai import _verificar_robustez

        assert _verificar_robustez() == []

    def test_sobre_por_request_positivo(self):
        from club_mcp.ai.model_registry import PRESUPUESTO_REQUEST_TOKENS_DEFAULT

        assert PRESUPUESTO_REQUEST_TOKENS_DEFAULT > 0


class TestPilarAuditoria:
    def test_ledger_bundle_y_cli_vivos(self):
        from club_mcp.ai.rai import _verificar_auditoria

        assert _verificar_auditoria() == []

    def test_ledger_encadena_desde_genesis(self):
        from club_mcp.gobierno.ledger import GENESIS_HASH, LedgerGobierno

        ledger = LedgerGobierno(ts=lambda: "2026-01-01T00:00:00+00:00")
        e = ledger.registrar(actor="t", rol="t", accion="t", recurso="t")
        assert e.seq == 0 and e.prev_hash == GENESIS_HASH


# ── líneas de falla del guardian ───────────────────────────────────


class TestLineasDeFalla:
    def test_pilar_sin_evidencia_es_fallo(self, monkeypatch):
        import club_mcp.ai.rai as rai

        pilar_hueco = rai.PilarRAI(
            nombre="accountability",
            funcion_rmf=rai.RMF_GOBERNAR,
            declaracion="declarativo sin demostración",
            evidencias={},
        )
        monkeypatch.setattr(rai, "PILARES", (pilar_hueco, *rai.PILARES[1:]))
        fallos = rai.verificar_rai()
        assert any(f.campo == "evidencias" and f.pilar == "accountability" for f in fallos)

    def test_simbolo_muerto_es_fallo_nombrado(self, monkeypatch):
        import club_mcp.ai.rai as rai

        pilar_mintiendo = rai.PilarRAI(
            nombre="fairness",
            funcion_rmf=rai.RMF_MEDIR,
            declaracion="cita un símbolo que no existe",
            evidencias={"club_mcp.ai.llm_judge": ("evaluate_rubric", "SimboloInventado")},
        )
        monkeypatch.setattr(rai, "PILARES", (pilar_mintiendo, *rai.PILARES[1:]))
        fallos = rai.verificar_rai()
        assert any("SimboloInventado" in f.detalle and f.pilar == "fairness" for f in fallos)

    def test_modulo_muerto_es_fallo_nombrado(self, monkeypatch):
        import club_mcp.ai.rai as rai

        pilar_mintiendo = rai.PilarRAI(
            nombre="robustez",
            funcion_rmf=rai.RMF_MEDIR,
            declaracion="cita un módulo que no existe",
            evidencias={"club_mcp.ai.modulo_fantasma": ("CircuitBreaker",)},
        )
        monkeypatch.setattr(rai, "PILARES", (pilar_mintiendo, *rai.PILARES[1:]))
        fallos = rai.verificar_rai()
        assert any("modulo_fantasma" in f.detalle and f.pilar == "robustez" for f in fallos)

    def test_censo_roto_es_fallo(self, monkeypatch):
        import club_mcp.ai.rai as rai

        # 6 pilares (falta uno): el censo del charter se rompe
        monkeypatch.setattr(rai, "PILARES", rai.PILARES[:6])
        fallos = rai.verificar_rai()
        assert any(f.pilar == "(censo)" for f in fallos)

    def test_funcion_rmf_inventada_es_fallo(self, monkeypatch):
        from dataclasses import replace

        import club_mcp.ai.rai as rai

        inventado = replace(rai.PILARES[0], funcion_rmf="adivinar")
        monkeypatch.setattr(rai, "PILARES", (inventado, *rai.PILARES[1:]))
        fallos = rai.verificar_rai()
        assert any(f.campo == "funcion_rmf" and "adivinar" in f.detalle for f in fallos)

    def test_verificador_que_explota_es_fallo_nombrado_no_crash(self, monkeypatch):
        import club_mcp.ai.rai as rai

        def explota():
            raise RuntimeError("boom del verificador")

        monkeypatch.setitem(rai._VERIFICADORES, "fairness", explota)
        fallos = rai.verificar_rai()
        assert any(f.campo == "verificador" and "RuntimeError" in f.detalle for f in fallos)


# ── sellado al ledger ──────────────────────────────────────────────


class TestSelladoLedger:
    def _ledger(self) -> LedgerGobierno:
        return LedgerGobierno(ts=lambda: "2026-01-01T00:00:00+00:00")

    def test_veredicto_verde_se_sella_con_contenidos(self):
        ledger = self._ledger()
        v = evaluar_rai()
        evento = registrar_veredicto_rai(v, ledger=ledger)
        assert evento.accion == ACCION_VEREDICTO_RAI
        assert evento.detalles["permitido"] is True
        assert evento.detalles["rai_version"] == RAI_VERSION
        assert evento.detalles["pilares_verificados"] == 7
        assert "fallos_muestra" not in evento.detalles

    def test_veredicto_con_fallos_lleva_muestra_nombrada(self):
        from club_mcp.ai.rai import FalloRAI

        ledger = self._ledger()
        v = VeredictoRAI(
            permitido=False,
            rai_version=1,
            rai_sha256="x" * 64,
            pilares_verificados=7,
            evidencias_verificadas=0,
            fallos=(
                FalloRAI(pilar="p1", campo="c1", detalle="d1"),
                FalloRAI(pilar="p2", campo="c2", detalle="d2"),
                FalloRAI(pilar="p3", campo="c3", detalle="d3"),
                FalloRAI(pilar="p4", campo="c4", detalle="d4"),
            ),
        )
        evento = registrar_veredicto_rai(v, ledger=ledger)
        assert evento.detalles["fallos_total"] == 4
        assert len(evento.detalles["fallos_muestra"]) == 3  # hasta 3

    def test_evento_sin_pii(self):
        ledger = self._ledger()
        evento = registrar_veredicto_rai(evaluar_rai(), ledger=ledger)
        texto = str(evento.detalles)
        # sin PII: no hay emails ni teléfonos en un veredicto de pilar
        assert "@" not in texto and "+598" not in texto

    def test_actor_y_rol_del_guardian(self):
        ledger = self._ledger()
        evento = registrar_veredicto_rai(evaluar_rai(), ledger=ledger)
        assert evento.actor == "rai-guardian"
        assert evento.rol == "guardian"


# ── portabilidad (misma ley que manifest/registry/memoria) ─────────


class TestPortabilidad:
    def test_a_dict_e_json_consistentes(self):
        import json

        d = rai_a_dict()
        assert json.loads(rai_a_json()) == json.loads(json.dumps(d, sort_keys=True))

    def test_pilar_a_dict_lleva_evidencias_como_listas(self):
        p = PILARES[0]
        d = p.a_dict()
        assert isinstance(d["evidencias"], dict)
        for simbolos in d["evidencias"].values():
            assert isinstance(simbolos, list)

    def test_fallo_rai_es_frozen(self):
        import dataclasses

        from club_mcp.ai.rai import FalloRAI

        f = FalloRAI(pilar="x", campo="y", detalle="z")
        with pytest.raises(dataclasses.FrozenInstanceError):
            f.pilar = "otro"  # type: ignore[misc]
