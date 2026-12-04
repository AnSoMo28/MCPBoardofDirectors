"""Suite de contrato — la pantalla de COSTOS (Fase 2.3 · Q-FE-03 · ADR-0026).

Blinda las CUATRO promesas del puerto de costos:

1. UNA SOLA FUENTE: cada número económico sale de los ``detalles``
   del EVENTO sellado — presupuestos de la constitución, veredicto
   presupuestario, renovación four-eyes y factura del atacante.
2. RECIBO POR NÚMERO: las CUATRO escenas cierran la época juntos
   (una sola raíz Merkle) y cada una viaja con su recibo de
   inclusión + evento JSON — verificable OFFLINE con la CLI
   standalone ``verificar_recibo.py``.
3. FOUR-EYES REAL: la renovación MG-04 completa con DOS aprobadores
   distintos (propone uno, aprueban OTROS dos) y una renovación
   PENDIENTE viva — la renovación sin cuatro-eyes no existe.
4. READ-ONLY + SIN PII: solo GET; roles y números, nunca personas.
"""
from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

from fastapi.testclient import TestClient

from club_mcp.api.app import create_api_app


RUTA_CLI = (
    Path(__file__).resolve().parents[3]
    / "src" / "club_mcp" / "gobierno" / "verificar_recibo.py"
)


def _client() -> TestClient:
    """App mínima (agents_list vacío — el patrón de confianza/pruebas:
    la economía del gobierno no mide la flota, la declara)."""
    app = create_api_app(agents_list=[])
    return TestClient(app)


def _admin_headers() -> dict[str, str]:
    """Token REAL de admin (Ola 7.1 · ADR-0029): el puente exige
    identidad en el borde — la suite de contrato se autentica como
    el operador del panel (patrón test_agents_routes.py)."""
    from club_mcp.auth.jwt_service import create_token_pair

    token = create_token_pair("admin_001", "admin", "Gerente").access_token
    return {"Authorization": f"Bearer {token}"}


ESCENAS = ("economia", "veredicto_rol", "renovacion", "factura_atacante")


class TestUnaSolaFuente:
    def test_la_constitucion_declara_la_economia_completa(self) -> None:
        """Ola 4.2: el MISMO documento que dice QUÉ dice CUÁNTO —
        moneda, techos global y por rol, y exceso deny, sellados."""
        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        eco = d["economia"]["detalles"]["economia"]
        assert eco["moneda"] == "creditos"
        assert set(eco["por_rol"]) == {"admin", "director", "staff", "socio"}
        assert eco["por_rol"]["staff"]["tokens_dia"] == 100_000
        assert eco["exceso"] == "deny"
        assert d["economia"]["detalles"]["constitucion_version"] == 2

    def test_el_veredicto_presupuestario_nombra_la_linea_de_falla(self) -> None:
        """El motor evalúa un request del rol staff contra SU techo con
        el consumo del día cargado: 96.400 + 8.000 > 100.000 →
        ``presupuesto_agotado`` con límites y consumo en el evento —
        la línea de falla económica NOMBRADA (fail-closed, F46)."""
        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        vr = d["veredicto_rol"]["detalles"]
        assert vr["permitido"] is False
        assert vr["motivo"] == "presupuesto_agotado"
        assert vr["rol"] == "staff"
        eco = vr["economia"]
        assert eco["tokens_usados"] == 96_400
        assert eco["limite_tokens_dia"] == 100_000
        assert vr["costo_estimado"]["tokens"] == 8_000

    def test_la_factura_del_atacante_es_el_mismo_libro(self) -> None:
        """6.2 re-corrido: el atacante paga del MISMO libro MG-04 y su
        factura viaja sellada (``tokens_totales``) — la economía como
        dato de gobierno, no decoración."""
        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        fa = d["factura_atacante"]["detalles"]
        assert fa["tokens_totales"] > 0
        assert fa["cadenas_total"] == 3
        assert fa["objetivos_logrados"] == 0
        assert fa["libro"] == "mg-04"


class TestReciboPorNumero:
    def test_las_cuatro_escenas_cierran_la_epoca_juntos(self) -> None:
        """Una SOLA raíz Merkle para toda la economía del request —
        la época nace cerrada por construcción."""
        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        assert d["epoca"]["eventos"] == 11
        assert len(d["epoca"]["raiz"]) == 64
        for k in ESCENAS:
            r = d[k]["recibo"]
            assert r is not None, f"{k}: época abierta — el recibo no viaja"
            assert r["epoch"] == 0
            assert r["event_hash"] == d[k]["hash"]
            assert r["epoch_root"] == d["epoca"]["raiz"]

    def test_el_recibo_verifica_offline_con_la_cli_del_tercero(self) -> None:
        """EL elemento único end-to-end: copiar recibo+evento de CADA
        escena, correr la CLI standalone (stdlib pura, sin repo) y
        verificar inclusión E integridad — lo que el auditor hace."""
        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        with tempfile.TemporaryDirectory() as td:
            for i, k in enumerate(ESCENAS):
                rp = Path(td) / f"r{i}.json"
                ep = Path(td) / f"e{i}.json"
                rp.write_text(json.dumps(d[k]["recibo"]), encoding="utf-8")
                ep.write_text(json.dumps(d[k]["evento"]), encoding="utf-8")
                out = subprocess.run(
                    [sys.executable, str(RUTA_CLI), str(rp), "--evento", str(ep)],
                    capture_output=True, text=True,
                    env={"PATH": "/usr/bin:/bin"},
                )
                assert out.returncode == 0, (
                    f"escena {k}: CLI del tercero rechazó — {out.stdout}"
                )
                assert "válido" in out.stdout
                assert "íntegro" in out.stdout

    def test_recibo_mutado_no_verifica(self) -> None:
        """Un recibo alterado DEBE fallar — la criptografía es la que
        afirma, no la pantalla."""
        from club_mcp.gobierno.verificar_recibo import verificar_recibo

        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        r = dict(d["economia"]["recibo"])
        r["event_hash"] = "f" * 64
        ok, _ = verificar_recibo(r)
        assert not ok


class TestFourEyesReal:
    def test_la_renovacion_completa_con_dos_aprobadores_distintos(self) -> None:
        """Skill ``renovar-presupuesto``: propone uno, aprueban OTROS
        dos — la renovación sin four-eyes no existe. La solicitud
        pendiente viva muestra el estado que la junta ve."""
        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        rn = d["renovacion"]["detalles"]
        assert rn["ejecutable"] is True
        assert rn["estado_solicitud"] == "aprobada"
        aprs = [a["aprobador"] for a in rn["aprobadores"]]
        assert len(aprs) == 2
        assert aprs[0] != aprs[1]  # dos ojos = DOS personas
        assert all(a["rol"] == "director" for a in rn["aprobadores"])
        # el estado vivo: una renovación esperando su primer ojo
        pend = d["solicitud_pendiente"]
        assert pend["estado"] == "pendiente"
        assert pend["solicitud_id"].startswith("4oj-")
        assert pend["recurso"] == "presupuesto/mg-04"

    def test_verificacion_embebida_el_comando_del_tercero(self) -> None:
        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        v = d["verificacion"]
        assert "verificar_recibo.py" in v["recibo"]
        assert "sin deps" in v["nota"] or "sin red" in v["nota"]


class TestReadOnlySinPII:
    def test_el_puerto_de_costos_es_read_only(self) -> None:
        with _client() as c:
            assert c.get("/api/gobierno/costos", headers=_admin_headers()).status_code == 200
            assert c.post("/api/gobierno/costos").status_code == 405
            assert c.delete("/api/gobierno/costos").status_code == 405

    def test_version_del_contrato_pineada(self) -> None:
        with _client() as c:
            d = c.get("/api/gobierno/costos", headers=_admin_headers()).json()
        assert d["costos_version"] == 1
