"""Suite deny-by-default — la puerta del puente (Ola 7.1 · Q-PV-01 · ADR-0029).

Blinda la LEY que la Fase 2 dejó escrita pero no implementada: el
gobierno visible del club (acta de arranque · familia de veredictos ·
economía de la IA) NO se sirve sin identidad en el borde. El hallazgo
S58 — tres endpoints nacidos sin ``Depends``, protegidos solo por el
``PermissionGate`` del frontend (que se salta con un ``curl``) — se
cierra acá con la matriz completa por endpoint:

  sin credencial  → 401 (ni siquiera sabe que el panel existe)
  token basura    → 401 (identidad no verificable)
  rol socio/staff → 403 (auténtico pero fuera de ADMIN/JUNTA)
  rol admin/junta → 200 (los destinatarios del panel)

La dependencia es la factory del corpus (``require_roles`` de
``auth/middleware.py`` — el patrón de ``agents.py``/``auth.py``),
aplicada por-endpoint como manda la doc de FastAPI: escrita una vez,
aplicada donde el recurso lo exige (OWASP API8: ningún endpoint
desprotegido; API5: la autorización se decide en el borde del
backend, no en el cliente que la pide).

Los tests de CONTRATO del contenido (una sola fuente · checklist
dinámica · recibos Merkle) viven en las suites de cada panel — esta
suite solo blinda la PUERTA; aquellas, el contenido detrás de ella.
"""
from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from club_mcp.api.app import create_api_app
from club_mcp.auth.jwt_service import create_token_pair

ENDPOINTS = (
    "/api/gobierno/confianza",
    "/api/gobierno/pruebas",
    "/api/gobierno/costos",
)


@pytest.fixture(scope="module")
def client() -> TestClient:
    """App mínima (agents_list vacío — el patrón de las suites del
    puente: los endpoints de gobierno miden el ÁRBOL, no la flota)."""
    app = create_api_app(agents_list=[])
    return TestClient(app)


def _token(role: str, user: str = "user_001") -> str:
    """Token firmado REAL (create_token_pair del corpus) — nunca un
    string mágico: el 401/403 que se mide es el del pipeline completo
    de verificación (firma · expiración · rol), no un stub."""
    return create_token_pair(user, role, "Usuario").access_token


def _auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


class TestSinIdentidad:
    """401: el gobierno ni se entera de que el extraño preguntó."""

    @pytest.mark.parametrize("endpoint", ENDPOINTS)
    def test_sin_credencial_es_401(self, client, endpoint):
        r = client.get(endpoint)
        assert r.status_code == 401, (
            "el endpoint del gobierno se sirvió SIN credencial — "
            "la deuda S58 regresó (ADR-0029)"
        )
        assert r.headers.get("www-authenticate") == "Bearer"

    @pytest.mark.parametrize("endpoint", ENDPOINTS)
    def test_token_basura_es_401(self, client, endpoint):
        r = client.get(endpoint, headers=_auth("esto-no-es-un-jwt"))
        assert r.status_code == 401


class TestRolInsuficiente:
    """403: autenticado NO es autorizado — socio y staff no leen el
    gobierno de la IA del club (el panel es de la DIRECCIÓN)."""

    @pytest.mark.parametrize("endpoint", ENDPOINTS)
    def test_socio_es_403(self, client, endpoint):
        r = client.get(endpoint, headers=_auth(_token("socio")))
        assert r.status_code == 403
        assert "junta" in r.json()["detail"].lower()

    @pytest.mark.parametrize("endpoint", ENDPOINTS)
    def test_staff_es_403(self, client, endpoint):
        r = client.get(endpoint, headers=_auth(_token("staff")))
        assert r.status_code == 403


class TestLosDestinatarios:
    """200: ADMIN (el operador) y JUNTA (la dirección) — y el gobierno
    que se sirve es el REAL: la respuesta lleva el acta/veredictos
    que las suites de contenido ya blindan (acá solo la puerta)."""

    @pytest.mark.parametrize("endpoint", ENDPOINTS)
    def test_admin_200(self, client, endpoint):
        r = client.get(endpoint, headers=_auth(_token("admin")))
        assert r.status_code == 200
        assert isinstance(r.json(), dict)

    @pytest.mark.parametrize("endpoint", ENDPOINTS)
    def test_junta_200(self, client, endpoint):
        r = client.get(endpoint, headers=_auth(_token("junta")))
        assert r.status_code == 200

    def test_junta_ve_el_acta_verdadera(self, client):
        """La puerta abierta al destinatario sirve el acta REAL (una
        sola fuente): el veredicto del endpoint es el de medir_arranque."""
        from club_mcp.gobierno.arranque import medir_arranque

        r = client.get(
            "/api/gobierno/confianza", headers=_auth(_token("junta"))
        )
        acta = medir_arranque()
        assert r.json()["permitido"] == acta.permitido


class TestLaPuertaEsDelBackend:
    """La lección estructural del hallazgo: el gate del FRONTEND
    (PermissionGate en el router de React) ordena la UX, no defiende
    el recurso. Esta prueba existe para que NADIE vuelva a confundir
    uno con otro: se llama al endpoint SIN pasar por el frontend —
    exactamente lo que hace un curl — y el backend debe negarse."""

    def test_el_backend_es_la_ultima_linea(self, client):
        """Sin la dependencia, este test es el hallazgo S58 en vivo:
        200 sirviendo el gobierno a un cliente sin identidad."""
        for endpoint in ENDPOINTS:
            assert client.get(endpoint).status_code == 401
