"""Suite de contrato — el puerto de confianza (Fase 2.1 · Q-FE-01 · ADR-0024).

Blinda las CUATRO promesas del puente:

1. UNA SOLA FUENTE: el endpoint sirve LO MISMO que el acta sellada —
   ``medir_arranque`` es la única fuente (el frontend no puede
   desincronizarse del acta porque no hay segunda fuente).
2. DINAMIC CHECKLIST (BD-5): los 6 guardianes con estado individual —
   no un booleano «todo OK»; un DENY nombrado no rompe el endpoint.
3. AUDIT TRAIL: cada número lleva su hash y los comandos de
   verificación offline del tercero viajan con la respuesta.
4. READ-ONLY + SIN PII: el router no muta nada y no agrega PII
   (passthrough del acta, que nace sin PII por regla del ledger).
"""
from __future__ import annotations

from fastapi.testclient import TestClient

from club_mcp.api.app import create_api_app
from club_mcp.gobierno.arranque import (
    ACCION_ARRANQUE,
    ARRANQUE_VERSION,
    ORDEN_GUARDIANES,
    medir_arranque,
)
from club_mcp.gobierno.skills import SKILLS_VERSION


def _client() -> TestClient:
    """App mínima (agents_list vacío — el patrón de test_health: el
    endpoint de confianza mide el ÁRBOL, no la flota inyectada)."""
    app = create_api_app(agents_list=[])
    return TestClient(app)


def _admin_headers() -> dict[str, str]:
    """Token REAL de admin (Ola 7.1 · ADR-0029): el puente exige
    identidad en el borde — la suite de contrato se autentica como
    el operador del panel (patrón test_agents_routes.py)."""
    from club_mcp.auth.jwt_service import create_token_pair

    token = create_token_pair("admin_001", "admin", "Gerente").access_token
    return {"Authorization": f"Bearer {token}"}


class TestUnaSolaFuente:
    def test_el_endpoint_es_el_acta(self):
        """La respuesta del endpoint ES la medición del acta: cada
        campo del endpoint se re-deriva de ``medir_arranque`` — la
        ts varía entre corridas (medición viva), pero la ESTRUCTURA
        y los estados son los del acta, y el endpoint no tiene fuente
        propia (una sola verdad, sin segunda fuente posible)."""
        with _client() as c:
            r = c.get("/api/gobierno/confianza", headers=_admin_headers())
        assert r.status_code == 200
        d = r.json()
        acta = medir_arranque()
        assert d["permitido"] == acta.permitido
        assert d["arranque_version"] == acta.version == ARRANQUE_VERSION
        assert d["accion_ledger"] == ACCION_ARRANQUE
        # los guardianes del endpoint == los del acta (por campo)
        for g_ep, g_acta in zip(d["guardianes"], acta.guardianes, strict=True):
            assert g_ep["guardian"] == g_acta.guardian
            assert g_ep["estado"] == g_acta.estado
            assert g_ep["sha"] == g_acta.sha
            assert g_ep["version"] == g_acta.version
        assert d["ts"]  # la ts de la MEDICIÓN viva (no un cache)

    def test_los_guardianes_son_los_seis_en_orden(self):
        with _client() as c:
            d = c.get("/api/gobierno/confianza", headers=_admin_headers()).json()
        assert [g["guardian"] for g in d["guardianes"]] == list(ORDEN_GUARDIANES)

    def test_cada_guardian_lleva_su_sha_y_estado(self):
        """Dynamic Checklist: estado individual + sha del canon vivo."""
        with _client() as c:
            d = c.get("/api/gobierno/confianza", headers=_admin_headers()).json()
        por_nombre = {g["guardian"]: g for g in d["guardianes"]}
        flota = por_nombre["flota"]
        assert flota["estado"] in {"verde", "deny", "error"}
        assert flota["sha"] and len(flota["sha"]) == 64
        skills_g = por_nombre["skills"]
        assert skills_g["estado"] == "verde"  # 6.6 en tierra
        assert skills_g["version"] == SKILLS_VERSION


class TestSkillsAtestadas:
    def test_el_bloque_skills_es_el_veredicto_del_indice(self):
        from club_mcp.gobierno.skills import verificar_skills

        with _client() as c:
            d = c.get("/api/gobierno/confianza", headers=_admin_headers()).json()
        v = verificar_skills()
        assert d["skills"]["indice_sha256"] == v.indice_sha256
        assert d["skills"]["verificadas"] == v.skills_verificadas
        assert d["skills"]["permitido"] is True
        assert d["skills"]["version"] == SKILLS_VERSION == 1


class TestAuditTrail:
    def test_los_comandos_de_verificacion_viajan_con_la_respuesta(self):
        """El tercero no adivina: los comandos CLI van embebidos."""
        with _client() as c:
            d = c.get("/api/gobierno/confianza", headers=_admin_headers()).json()
        v = d["verificacion"]
        assert "verificar_bundle.py" in v["bundle"]
        assert "verificar_arranque.py" in v["arranque"]
        assert "verificar_recibo.py" in v["recibo"]
        assert "sin deps" in v["nota"] or "sin red" in v["nota"]

    def test_panel_version_versionado(self):
        """El contrato del panel es versionado (bump en toda extensión)."""
        with _client() as c:
            d = c.get("/api/gobierno/confianza", headers=_admin_headers()).json()
        assert d["panel_version"] == 1


class TestReadOnlySinPII:
    def test_el_endpoint_no_expone_rutas_de_mutacion(self):
        """El router de gobierno es READ-ONLY: solo /confianza existe."""
        with _client() as c:
            assert c.get("/api/gobierno/confianza", headers=_admin_headers()).status_code == 200
            # sin verbos de mutación sobre el gobierno
            assert c.post("/api/gobierno/confianza").status_code == 405
            assert c.delete("/api/gobierno/confianza").status_code == 405

    def test_sin_pii_en_la_respuesta(self):
        """El acta nace sin PII (regla del ledger); el passthrough no
        agrega: los campos del guardian son estructurales."""
        with _client() as c:
            d = c.get("/api/gobierno/confianza", headers=_admin_headers()).json()
        permitidos = {"guardian", "estado", "version", "sha", "resumen", "detalle"}
        for g in d["guardianes"]:
            assert set(g) == permitidos
