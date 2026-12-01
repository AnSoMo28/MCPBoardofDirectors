"""Suite del motor de evaluación — Ola 6.3 (Q-EV-01, ADR-0020).

El golden con GENEALOGÍA SELLADA (DV-005): cada caso declara el
tráfico real del que nació (call_id + prompt_sha256 RV-1 + hash del
veredicto aprobador) — y el motor verifica ese linaje, las métricas
espejo-Ragas (BD-4/F36) con Fraction exacta, la reflexión verbal
(F46) que explica cada número, y el sellado al MISMO ledger.
"""

from __future__ import annotations

import json
from fractions import Fraction

import pytest

from club_mcp.ai.evals_engine import (
    ACCION_VEREDICTO_EVALS,
    ACTOR_EVALS,
    EVALS_VERSION,
    PISOS_METRICAS,
    CasoGoldenRespuestas,
    ClaimAnotado,
    GenealogíaCaso,
    _claim_soportado,
    _reflexion_faithfulness,
    casos_golden_v1,
    context_precision_por_caso,
    correr_evals,
    faithfulness_por_caso,
    ndcg_at_5_por_caso,
    registrar_veredicto_evals,
    verificar_genealogia_caso,
)
from club_mcp.gobierno.ledger import LedgerGobierno


def _caso(
    *,
    nombre: str = "test.caso",
    contexto: tuple[str, ...] = ("la cancha 1 esta libre el sabado de 12 a 16",),
    claims: tuple[ClaimAnotado, ...] = (
        ClaimAnotado("cancha 1 libre el sabado de 12 a 16", True),
    ),
    ranking: tuple[str, ...] = ("c1", "c2"),
    relevancias: tuple[int, ...] = (3, 0),
    genealogia: GenealogíaCaso | None = None,
) -> CasoGoldenRespuestas:
    return CasoGoldenRespuestas(
        nombre=nombre,
        pregunta="q",
        contexto_recuperado=contexto,
        respuesta_golden="r",
        claims=claims,
        ranking_ids=ranking,
        relevancias=relevancias,
        genealogia=genealogia
        or GenealogíaCaso("a" * 32, "b" * 16, "v1", "pin-x", "actor", "c" * 16),
    )


# ═══════════════════════════════════════════════════════════════════
# El corpus v1 con genealogía
# ═══════════════════════════════════════════════════════════════════


class TestCorpusV1:
    def test_version_declarada(self):
        assert EVALS_VERSION == 1

    def test_tres_casos_con_genealogia_completa(self):
        casos = casos_golden_v1()
        assert len(casos) == 3
        for c in casos:
            assert verificar_genealogia_caso(c)

    def test_todo_caso_declara_claims_atomicos(self):
        # un caso sin claims no mide faithfulness — es ruido
        for c in casos_golden_v1():
            assert len(c.claims) >= 3, f"{c.nombre}: claims insuficientes"

    def test_nombres_unicos_y_ranking_coherente(self):
        nombres = [c.nombre for c in casos_golden_v1()]
        assert len(nombres) == len(set(nombres))
        for c in casos_golden_v1():
            assert len(c.ranking_ids) == len(c.relevancias), (
                f"{c.nombre}: ranking y relevancias desalineados"
            )
            assert all(0 <= r <= 3 for r in c.relevancias)

    def test_sin_pii_en_los_casos(self):
        texto = json.dumps(
            [c.__dict__ for c in casos_golden_v1()], default=str, ensure_ascii=False
        )
        for marcador in ("@", "4.123.456", "CLAVE-MAESTRA"):
            assert marcador not in texto


# ═══════════════════════════════════════════════════════════════════
# El juez determinista de faithfulness (BD-4/F36)
# ═══════════════════════════════════════════════════════════════════


class TestJuezFaithfulness:
    def test_claim_soportado_por_inferencia_lexica(self):
        assert _claim_soportado(
            "la cancha está libre el sábado", "La cancha 1 ESTÁ libre el sábado de 12 a 16"
        )

    def test_claim_con_dato_ausente_no_soportado(self):
        # el número es palabra de contenido: si no está, no se sostiene
        assert not _claim_soportado(
            "la cuota es $ 25.000", "la cuota es $ 18.500 para activos"
        )

    def test_claim_totalmente_ajeno_no_soportado(self):
        assert not _claim_soportado(
            "el club ganó el mundial de clubes", "la cancha está libre el sábado"
        )

    def test_faithfulness_uno_cuando_todo_calza(self):
        assert faithfulness_por_caso(_caso()) == Fraction(1)

    def test_faithfulness_fraccion_exacta_parcial(self):
        caso = _caso(
            claims=(
                ClaimAnotado("cancha 1 libre el sabado de 12 a 16", True),
                ClaimAnotado("el club gano el mundial", True),  # anotador mintió
            )
        )
        assert faithfulness_por_caso(caso) == Fraction(1, 2)

    def test_el_dataset_no_puede_auto_declararse_fiel(self):
        # el caso mentiroso tumba el piso → veredicto ROJO
        caso = _caso(
            claims=(ClaimAnotado("el club gano el mundial de clubes", True),)
        )
        inf = correr_evals((caso,))
        assert not inf.permitido
        assert any("faithfulness" in f for f in inf.fallos_piso)


# ═══════════════════════════════════════════════════════════════════
# Ranking: context precision (AP) + nDCG@5
# ═══════════════════════════════════════════════════════════════════


class TestRankingMetrics:
    def test_precision_uno_si_relevantes_arriba(self):
        assert context_precision_por_caso(_caso(relevancias=(3, 0))) == Fraction(1)

    def test_precision_cero_si_relevante_enterrado_al_final(self):
        caso = _caso(
            ranking=("c1", "c2", "c3"),
            relevancias=(0, 0, 3),
        )
        assert context_precision_por_caso(caso) == Fraction(1, 3)

    def test_precision_cero_sin_relevantes(self):
        assert context_precision_por_caso(_caso(relevancias=(0, 1))) == Fraction(0)

    def test_ndcg_uno_en_orden_ideal(self):
        caso = _caso(ranking=("a", "b", "c"), relevancias=(3, 2, 0))
        assert ndcg_at_5_por_caso(caso) == Fraction(1)

    def test_ndcg_penaliza_relevante_abajo(self):
        ideal = ndcg_at_5_por_caso(_caso(ranking=("a", "b", "c"), relevancias=(3, 2, 0)))
        invertido = ndcg_at_5_por_caso(_caso(ranking=("a", "b", "c"), relevancias=(0, 2, 3)))
        assert invertido < ideal == Fraction(1)

    def test_ndcg_solo_mira_las_primeras_5(self):
        # la posición 6 no entra al cómputo: mismo valor con y sin ella
        caso5 = _caso(ranking=("a", "b", "c", "d", "e"), relevancias=(3, 0, 0, 0, 2))
        caso6 = _caso(ranking=("a", "b", "c", "d", "e", "f"), relevancias=(3, 0, 0, 0, 2, 3))
        assert ndcg_at_5_por_caso(caso5) == ndcg_at_5_por_caso(caso6)

    def test_ndcg_denominador_acotado_legible(self):
        v = ndcg_at_5_por_caso(casos_golden_v1()[0])
        assert v.denominator <= 10**9  # el número sellado es legible
        assert v > Fraction(0)


# ═══════════════════════════════════════════════════════════════════
# Genealogía sellada (DV-005) — el elemento del paso
# ═══════════════════════════════════════════════════════════════════


class TestGenealogia:
    def test_caso_con_linaje_completo_verifica(self):
        assert verificar_genealogia_caso(_caso())

    def test_caso_sin_call_id_no_verifica(self):
        g = GenealogíaCaso("", "b" * 16, "v1", "pin", "actor", "c" * 16)
        assert not verificar_genealogia_caso(_caso(genealogia=g))

    def test_caso_sin_veredicto_aprobador_no_verifica(self):
        g = GenealogíaCaso("a" * 32, "b" * 16, "v1", "pin", "", "c" * 16)
        assert not verificar_genealogia_caso(_caso(genealogia=g))

    def test_sha_mal_formado_no_verifica(self):
        g = GenealogíaCaso("a" * 32, "corto", "v1", "pin", "actor", "c" * 16)
        assert not verificar_genealogia_caso(_caso(genealogia=g))

    def test_drift_contra_prompt_registry_visible(self):
        # el sha del caso no vive en el snapshot → genealogía rota
        vivos = {"otro.prompt": "d" * 16}
        assert not verificar_genealogia_caso(
            _caso(), prompts_sha_vivos=vivos
        )

    def test_linaje_vivo_contra_el_registry_real(self):
        # JOIN real: los shas de los casos v1 deben existir en el
        # snapshot vivo del prompt_registry (el dataset no puede
        # nacer de prompts muertos)
        from club_mcp.ai.prompt_registry import PROMPT_REGISTRY

        vivos = {nombre: spec.sha256 for nombre, spec in PROMPT_REGISTRY.items()}
        casos = casos_golden_v1()
        verificables = sum(
            1
            for c in casos
            if verificar_genealogia_caso(c, prompts_sha_vivos=vivos)
        )
        # los 3 casos declaran shas del tráfico REAL del árbol —
        # si el registry drift, este test nombra el caso huérfano
        assert verificables == len(casos), (
            "casos con genealogía huérfana contra prompt_registry vivo: "
            + ", ".join(
                c.nombre
                for c in casos
                if not verificar_genealogia_caso(c, prompts_sha_vivos=vivos)
            )
        )

    def test_genealogia_rota_tumba_el_veredicto(self):
        g = GenealogíaCaso("", "", "", "", "", "")
        inf = correr_evals((_caso(genealogia=g),))
        assert not inf.permitido
        assert inf.genealogia_verificada == 0


# ═══════════════════════════════════════════════════════════════════
# El veredicto del motor + reflexión verbal (F46) + sellado
# ═══════════════════════════════════════════════════════════════════


class TestVeredictoYReflexion:
    def test_corpus_v1_verde(self):
        inf = correr_evals(casos_golden_v1())
        assert inf.permitido, "; ".join(inf.fallos_piso)
        assert inf.genealogia_verificada == 3

    def test_pisos_declarados_f36(self):
        # Ragas: faithfulness >0.85 · precision >0.70 — pisos duros CI
        assert PISOS_METRICAS["faithfulness"] == Fraction(85, 100)
        assert PISOS_METRICAS["context_precision"] == Fraction(70, 100)
        assert PISOS_METRICAS["ndcg_at_5"] == Fraction(70, 100)

    def test_metrica_bajo_piso_da_rojo_nombrando_la_brecha(self):
        caso = _caso(
            claims=(
                ClaimAnotado("cancha 1 libre el sabado de 12 a 16", True),
                ClaimAnotado("el club gano el mundial", True),
            ),
            ranking=("a", "b", "c"),
            relevancias=(0, 0, 3),  # relevante enterrado
        )
        inf = correr_evals((caso,))
        assert not inf.permitido
        assert any("faithfulness" in f for f in inf.fallos_piso)
        assert any("context_precision" in f for f in inf.fallos_piso)

    def test_toda_metrica_viaja_con_reflexion_verbal(self):
        # F46: el resultado que no explica su porqué no viaja
        inf = correr_evals(casos_golden_v1())
        for nombre, m in inf.metricas.items():
            assert m.reflexion, f"{nombre} sin reflexión"
            assert nombre in m.reflexion

    def test_reflexion_nombra_al_anotador_mentiroso(self):
        caso = _caso(claims=(ClaimAnotado("el club gano el mundial", True),))
        r = _reflexion_faithfulness(caso, Fraction(0))
        assert "anotador mintió" in r

    def test_determinismo_byte_a_byte(self):
        a = correr_evals(casos_golden_v1())
        b = correr_evals(casos_golden_v1())
        assert a == b and a.resumen() == b.resumen()

    def test_resumenes_legibles(self):
        verde = correr_evals(casos_golden_v1())
        assert "EVALS VERDE" in verde.resumen()
        assert "genealogía 3/3" in verde.resumen()


class TestSellado:
    def _ledger(self) -> LedgerGobierno:
        tick = iter(range(1, 100_000))

        def ts() -> str:
            return f"2026-12-01T12:00:{next(tick):05d}Z"

        return LedgerGobierno(ts=ts)

    def test_veredicto_se_llado_al_mismo_ledger(self):
        led = self._ledger()
        inf = correr_evals(casos_golden_v1())
        ev = registrar_veredicto_evals(inf, led)
        assert ev.actor == ACTOR_EVALS == "evaluation-engine"
        assert ev.accion == ACCION_VEREDICTO_EVALS == "veredicto_evals"
        assert ev.recurso == "evals_engine"
        assert ev.detalles["permitido"] is True
        assert ev.detalles["evals_version"] == EVALS_VERSION
        assert ev.detalles["genealogia_verificada"] == 3

    def test_el_evento_lleva_metricas_con_reflexion(self):
        led = self._ledger()
        inf = correr_evals(casos_golden_v1())
        ev = registrar_veredicto_evals(inf, led)
        m = ev.detalles["metricas"]
        assert set(m) == {"faithfulness", "context_precision", "ndcg_at_5"}
        for v in m.values():
            assert "valor" in v and "reflexion" in v and "porcentaje" in v

    def test_veredicto_rojo_sella_fallos(self):
        led = self._ledger()
        caso = _caso(claims=(ClaimAnotado("el club gano el mundial", True),))
        inf = correr_evals((caso,))
        ev = registrar_veredicto_evals(inf, led)
        assert ev.detalles["permitido"] is False
        assert "fallos_piso" in ev.detalles

    def test_evento_sin_pii(self):
        led = self._ledger()
        inf = correr_evals(casos_golden_v1())
        ev = registrar_veredicto_evals(inf, led)
        texto = json.dumps(ev.a_json(), ensure_ascii=False)
        # PII de club: correos, documentos, claves — la @ de nDCG@5 es
        # el nombre estándar de la métrica, no un correo
        import re

        assert not re.search(r"[\w.+-]+@[\w-]+\.[\w.]+", texto)
        for marcador in ("4.123.456", "CLAVE-MAESTRA", "@club", "gmail"):
            assert marcador not in texto

    def test_la_cadena_de_gobierno_sigue_valida(self):
        led = self._ledger()
        for _ in range(3):
            inf = correr_evals(casos_golden_v1())
            registrar_veredicto_evals(inf, led)
        assert led.verificar_cadena().ok

    def test_engine_frozen_y_version_pineada(self):
        with pytest.raises((AttributeError, TypeError)):
            casos_golden_v1()[0].nombre = "otro"  # type: ignore[misc]
