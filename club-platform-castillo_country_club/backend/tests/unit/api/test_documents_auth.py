"""Suite deny-by-default del corpus documental (Ola 7.3 · rider ADR-0031).

El último router preexistente sin auth del árbol (DV-010 remanente,
registrado en G51 §2.2 al cerrar S58): ``POST /api/documents/upload``
y ``GET /api/documents/supported`` nacieron antes de la ley del borde
y quedaron fuera del barrido del 0100. Esta suite blinda la puerta
con la MISMA matriz del panel de gobierno (ADR-0029):

  sin credencial  → 401 (el corpus ni se entera de que preguntaron)
  token basura    → 401
  rol socio/staff → 403 (autenticado no es autor de corpus)
  rol admin/junta → 200 (la dirección opera el corpus del club)

El upload es MÁS que una lectura: ingresa contenido al RAG del club
(contratos, finanzas, RRHH) — por eso la puerta es idéntica a la del
panel de gobierno y NO una simple lectura autenticada: quien sube el
conocimiento del club es la dirección, no cualquier socio con login
(OWASP API8: ningún endpoint desprotegido).
"""
from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from club_mcp.api.app import create_api_app
from club_mcp.auth.jwt_service import create_token_pair

ENDPOINTS_GET = ("/api/documents/supported",)


@pytest.fixture(scope="module")
def client() -> TestClient:
    app = create_api_app(agents_list=[])
    return TestClient(app)


def _token(role: str, user: str = "user_001") -> str:
    return create_token_pair(user, role, "Usuario").access_token


def _auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


class TestSinIdentidad:
    """401: el corpus documental no se lista ni se alimenta sin identidad."""

    @pytest.mark.parametrize("endpoint", ENDPOINTS_GET)
    def test_supported_sin_credencial_es_401(self, client, endpoint):
        r = client.get(endpoint)
        assert r.status_code == 401, (
            "GET /api/documents/supported se sirvió SIN credencial — el "
            "rider DV-010 no está aplicado (ADR-0031)"
        )
        assert r.headers.get("www-authenticate") == "Bearer"

    def test_upload_sin_credencial_es_401(self, client):
        r = client.post("/api/documents/upload")
        assert r.status_code == 401, (
            "POST /api/documents/upload aceptó un request SIN credencial — "
            "cualquier anónimo podría alimentar el RAG del club"
        )
        assert r.headers.get("www-authenticate") == "Bearer"

    @pytest.mark.parametrize("endpoint", ENDPOINTS_GET)
    def test_token_basura_es_401(self, client, endpoint):
        r = client.get(endpoint, headers=_auth("esto-no-es-un-jwt"))
        assert r.status_code == 401

    def test_upload_token_basura_es_401(self, client):
        r = client.post(
            "/api/documents/upload", headers=_auth("esto-no-es-un-jwt")
        )
        assert r.status_code == 401


class TestRolInsuficiente:
    """403: el socio autenticado LEE el club, no ESCRIBE su corpus."""

    @pytest.mark.parametrize("endpoint", ENDPOINTS_GET)
    def test_socio_es_403(self, client, endpoint):
        r = client.get(endpoint, headers=_auth(_token("socio")))
        assert r.status_code == 403
        assert "junta" in r.json()["detail"].lower()

    @pytest.mark.parametrize("endpoint", ENDPOINTS_GET)
    def test_staff_es_403(self, client, endpoint):
        r = client.get(endpoint, headers=_auth(_token("staff")))
        assert r.status_code == 403

    def test_upload_socio_es_403(self, client):
        """El upload con socio autenticado ni toca el parser: el 403
        lo decide la dependencia ANTES del handler (fail-closed en el
        borde, no en la lógica de negocio)."""
        r = client.post(
            "/api/documents/upload",
            headers=_auth(_token("socio")),
            files={"file": ("acto.txt", "contenido", "text/plain")},
            data={"category": "governance"},
        )
        assert r.status_code == 403

    def test_upload_staff_es_403(self, client):
        r = client.post(
            "/api/documents/upload",
            headers=_auth(_token("staff")),
            files={"file": ("acto.txt", "contenido", "text/plain")},
        )
        assert r.status_code == 403


class TestLosDestinatarios:
    """200/4xx de NEGOCIO (ya pasaron la puerta): admin y junta operan
    el corpus — el 200 de supported y el 422 del upload con archivo
    irrelevante prueban que la dependencia dejó PASAR al destinatario
    y el handler vivió su lógica propia."""

    def test_supported_admin_200(self, client):
        r = client.get(
            "/api/documents/supported", headers=_auth(_token("admin"))
        )
        assert r.status_code == 200
        body = r.json()
        assert body["status"] == "success"
        assert isinstance(body["supported_types"], list)

    def test_supported_junta_200(self, client):
        r = client.get(
            "/api/documents/supported", headers=_auth(_token("junta"))
        )
        assert r.status_code == 200

    def test_upload_admin_pasa_la_puerta(self, client):
        """Con token admin, el upload llega al handler: con un .txt
        válido llega al menos al parseo (el embedding puede fallar por
        entorno sin red — lo que NO puede pasar es 401/403)."""
        r = client.post(
            "/api/documents/upload",
            headers=_auth(_token("admin")),
            files={"file": ("acto.txt", "contenido del acto", "text/plain")},
            data={"category": "governance"},
        )
        assert r.status_code not in (401, 403), (
            "el destinatario (admin) fue rechazado en la puerta — la "
            "dependencia quedó demasiado cerrada"
        )

    def test_upload_junta_pasa_la_puerta(self, client):
        r = client.post(
            "/api/documents/upload",
            headers=_auth(_token("junta")),
            files={"file": ("acto.txt", "contenido del acto", "text/plain")},
        )
        assert r.status_code not in (401, 403)


class TestLaPuertaEsDelBackend:
    """S58 en vivo para el corpus: sin pasar por el frontend (un curl),
    el backend niega — el PermissionGate del router de React ordena la
    UX, no defiende el recurso."""

    def test_el_backend_es_la_ultima_linea(self, client):
        assert client.get("/api/documents/supported").status_code == 401
        assert client.post("/api/documents/upload").status_code == 401
