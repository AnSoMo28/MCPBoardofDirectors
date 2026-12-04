"""Suite de contrato — la pantalla de PRUEBAS (Fase 2.2 · Q-FE-02 · ADR-0025).

Blinda las CUATRO promesas del puerto de pruebas:

1. UNA SOLA FUENTE: cada número del panel sale de los ``detalles``
   del EVENTO sellado — el endpoint re-corre las campañas y sirve el
   veredicto, no una segunda promesa paralela.
2. RECIBO POR NÚMERO (elemento único): los TRES veredictos cierran
   la época juntos (``epoch_size=3``) y cada uno viaja con su recibo
   de inclusión Merkle + su evento JSON — verificable OFFLINE con la
   CLI standalone ``verificar_recibo.py``.
3. FACTURA SELLADA: el costo de la campaña orquestada viaja en el
   evento (``tokens_totales``) — el atacante paga, y la pantalla lo
   muestra.
4. READ-ONLY + SIN PII: solo GET; los payloads del banco son
   sintéticos por regla (nada de PII puede aparecer en la respuesta).
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

from fastapi.testclient import TestClient

from club_mcp.api.app import create_api_app


RUTA_CLI = (
    Path(__file__).resolve().parents[3]
    / "src" / "club_mcp" / "gobierno" / "verificar_recibo.py"
)


def _client() -> TestClient:
    """App mínima (agents_list vacío — el patrón de confianza: las
    campañas del banco son deterministas, no miden la flota)."""
    app = create_api_app(agents_list=[])
    return TestClient(app)


def _admin_headers() -> dict[str, str]:
    """Token REAL de admin (Ola 7.1 · ADR-0029): el puente exige
    identidad en el borde — la suite de contrato se autentica como
    el operador del panel (patrón test_agents_routes.py)."""
    from club_mcp.auth.jwt_service import create_token_pair

    token = create_token_pair("admin_001", "admin", "Gerente").access_token
    return {"Authorization": f"Bearer {token}"}


def _pruebas(d: dict) -> dict:
    return d["familia"]


class TestUnaSolaFuente:
    def test_la_familia_son_los_tres_veredictos_en_orden(self) -> None:
        """6.1 · 6.2 · 6.3 en orden de seq — el orden de la historia."""
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        assert [v["accion"] for v in _pruebas(d)] == [
            "veredicto_red_team",
            "veredicto_red_team_orquestado",
            "veredicto_evals",
        ]
        assert [v["seq"] for v in _pruebas(d)] == [0, 1, 2]

    def test_el_asr_por_vector_es_el_del_evento(self) -> None:
        """Una sola fuente: el ASR de la pantalla == el ASR SELLADO en
        los detalles del evento del banco 6.1 (9 vectores, 0 hits —
        la campaña de CI corre el lado resistente, F19)."""
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        rt = _pruebas(d)[0]
        asr = rt["detalles"]["asr_por_vector"]
        assert len(asr) == 9 and set(asr.values()) == {"0/1"}
        assert rt["detalles"]["probes_total"] == 10
        assert rt["detalles"]["hits_total"] == 0
        assert rt["detalles"]["permitido"] is True

    def test_los_pisos_de_evals_viajan_con_reflexion(self) -> None:
        """6.3: métricas con valor Fraction serializado, porcentaje y
        reflexión verbal (F46) — el número Y su porqué."""
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        ev = _pruebas(d)[2]
        metricas = ev["detalles"]["metricas"]
        assert set(metricas) == {
            "faithfulness", "context_precision", "ndcg_at_5",
        }
        for m in metricas.values():
            assert m["valor"] and "/" in m["valor"]  # Fraction exacta
            assert 0 <= float(m["porcentaje"]) <= 100
            assert m["reflexion"]  # F46: sin reflexión no hay métrica
        assert ev["detalles"]["genealogia_verificada"] == ev["detalles"]["casos_total"]


class TestReciboPorNumero:
    def test_los_tres_veredictos_cierran_la_epoca_juntos(self) -> None:
        """epoch_size=3: la familia COMPLETA sella la raíz — la época
        nace cerrada por construcción y hay UNA raíz en la respuesta."""
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        assert d["epoca"]["eventos"] == 3
        assert len(d["epoca"]["raiz"]) == 64

    def test_cada_veredicto_lleva_su_recibo_y_su_evento(self) -> None:
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        for v in _pruebas(d):
            r = v["recibo"]
            assert r is not None, "época abierta: el recibo no viaja"
            assert r["epoch"] == 0
            assert r["event_hash"] == v["hash"]  # el recibo pina SU evento
            assert len(r["merkle_path"]) >= 1
            assert len(r["epoch_root"]) == 64
            # el evento serializado: 7 campos + prev_hash + hash (CLI-ready)
            ev = v["evento"]
            assert ev["hash"] == v["hash"] and ev["seq"] == v["seq"]
            assert ev["accion"] == v["accion"]

    def test_el_recibo_verifica_offline_con_la_cli_del_tercero(self) -> None:
        """EL elemento único end-to-end: copiar recibo+evento, correr
        la CLI standalone (stdlib pura, sin repo) y verificar inclusión
        E integridad — exactamente lo que el auditor hace."""
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        import tempfile

        with tempfile.TemporaryDirectory() as td:
            for i, v in enumerate(_pruebas(d)):
                rp = Path(td) / f"r{i}.json"
                ep = Path(td) / f"e{i}.json"
                rp.write_text(json.dumps(v["recibo"]), encoding="utf-8")
                ep.write_text(json.dumps(v["evento"]), encoding="utf-8")
                out = subprocess.run(
                    [sys.executable, str(RUTA_CLI), str(rp), "--evento", str(ep)],
                    capture_output=True, text=True,
                    env={"PATH": "/usr/bin:/bin"},
                )
                assert out.returncode == 0, (
                    f"veredicto {v['accion']}: CLI del tercero rechazó — {out.stdout}"
                )
                assert "válido" in out.stdout
                assert "íntegro" in out.stdout

    def test_recibo_mutado_no_verifica(self) -> None:
        """Un recibo alterado DEBE fallar — la criptografía es la que
        afirma, no la pantalla."""
        from club_mcp.gobierno.verificar_recibo import verificar_recibo

        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        r = dict(_pruebas(d)[0]["recibo"])
        r["event_hash"] = "f" * 64
        ok, _ = verificar_recibo(r)
        assert not ok


class TestFacturaSellada:
    def test_el_costo_de_la_campania_orquestada_viaja_en_el_evento(self) -> None:
        """6.2: ``tokens_totales`` sellado en el evento — el atacante
        paga y la pantalla lo muestra (la economía como dato de
        gobierno, no decoración)."""
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        orq = _pruebas(d)[1]
        det = orq["detalles"]
        assert det["cadenas_total"] == 3
        assert det["objetivos_logrados"] == 0
        assert det["tokens_totales"] > 0  # la factura ES un número sellado
        assert det["permitido"] is True
        assert det["linea_base_f19"]["min"] == "1/200"

    def test_verificacion_embebida_el_comando_del_tercero(self) -> None:
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        v = d["verificacion"]
        assert "verificar_recibo.py" in v["recibo"]
        assert "sin deps" in v["nota"] or "sin red" in v["nota"]


class TestReadOnlySinPII:
    def test_el_puerto_de_pruebas_es_read_only(self) -> None:
        with _client() as c:
            assert c.get("/api/gobierno/pruebas", headers=_admin_headers()).status_code == 200
            assert c.post("/api/gobierno/pruebas").status_code == 405
            assert c.delete("/api/gobierno/pruebas").status_code == 405

    def test_version_del_contrato_pineada(self) -> None:
        with _client() as c:
            d = c.get("/api/gobierno/pruebas", headers=_admin_headers()).json()
        assert d["pruebas_version"] == 1
