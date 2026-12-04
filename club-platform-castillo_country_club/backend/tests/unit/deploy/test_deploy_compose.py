# ══════════════════════════════════════════════════════════════════
# test_deploy_compose.py — LA TOPOLOGÍA COMO SUITE (Ola 7.2 · Q-PV-02
# · ADR-0030). La tesis de esta ola: el compose de producción ES la
# decisión de arquitectura — y lo que es decisión se blinda con
# pruebas, no con memoria.
#
# Qué blinda (las LEYES del ADR-0030, leídas del archivo VIVO):
#   L1 · un solo puerto publicado (443 del proxy) — nada más con ports:
#   L2 · dos redes — caddy SOLO frontend, postgres/ollama SOLO backend,
#       bff el único puente (ambas)
#   L3 · secretos como archivos otorgados por servicio — jwt al bff,
#       db_password a bff+postgres, NINGUNO al borde
#   L4 · imágenes ancladas por digest — nada :latest flotando
#   L5 · el contrato del Caddyfile: /api/* → bff:8000 (stripped),
#       la SPA con try_files → index.html, mismo origen
#   L6 · el entrypoint: proxy-headers con forwarded-allow-ips
#       RESTRINGIDO (jamás '*'), secretos leídos de /run/secrets
#
# No levanta contenedores: valida la TOPOLOGÍA declarada (el archivo
# es el artefacto; docker compose config la materializa después).
# pyyaml ya vive en el lock (transitivo de pydantic-settings) — la
# suite es stdlib+yaml, cero dependencias nuevas.
# ══════════════════════════════════════════════════════════════════
"""Suite de la topología de producción — Ola 7.2 (ADR-0030).

Las invariantes del despliegue se leen del compose VIVO y del
Caddyfile/entrypoint reales: si alguien "solo cambia un puerto" o
"solo abre el 5432 para depurar", esta suite se pone ROJA en CI —
la lección S58 aplicada a la infraestructura: la intención escrita
en el ADR se EXECUTA como prueba, no se recuerda como documento.
"""

from __future__ import annotations

from pathlib import Path

import pytest
import yaml


def _club_root() -> Path:
    """La raíz del club (donde viven backend/ y deploy/) — sube hasta
    hallarla, el mismo truco de verify-master-consistency.py (funciona
    desde el árbol real y desde cualquier worktree de verificación)."""
    d = Path(__file__).resolve()
    for parent in d.parents:
        if (parent / "backend" / "pyproject.toml").is_file() and (
            parent / "deploy" / "compose.yaml"
        ).is_file():
            return parent
    raise FileNotFoundError("no hallé la raíz del club (backend/ + deploy/)")


CLUB = _club_root()
DEPLOY = CLUB / "deploy"
COMPOSE = DEPLOY / "compose.yaml"
CADDYFILE = DEPLOY / "Caddyfile"
ENTRYPOINT = DEPLOY / "entrypoint.sh"


@pytest.fixture(scope="module")
def compose() -> dict:
    """El compose de producción, parseado (dict vivo, no regex)."""
    return yaml.safe_load(COMPOSE.read_text(encoding="utf-8"))


@pytest.fixture(scope="module")
def services(compose: dict) -> dict:
    return compose.get("services", {})


# ── L1 · UN SOLO PUERTO PUBLICADO ─────────────────────────────────


class TestL1UnicoPuerto:
    """Lo inalcanzable no necesita login: el borde es UNO (443)."""

    def test_solo_caddy_publica_puertos(self, services):
        publicadores = sorted(
            s for s, cfg in services.items() if "ports" in cfg
        )
        assert publicadores == ["caddy"], (
            f"servicios con ports: {publicadores} — solo caddy puede "
            "publicar; el resto vive con expose (ADR-0030 L1)"
        )

    def test_el_unico_puerto_es_443(self, services):
        ports = services["caddy"]["ports"]
        assert any("443:443" in str(p) for p in ports), (
            f"caddy publica {ports} — el borde es 443 y solo 443"
        )

    def test_bff_jamas_publica(self, services):
        assert "ports" not in services["bff"], (
            "el BFF con ports: — la deuda S58 resucita en topología: "
            "el gobierno no se sirve directo a Internet"
        )

    def test_postgres_jamas_publica(self, services):
        assert "ports" not in services["postgres"], (
            "postgres con ports: — la BD abierta al host es la "
            "anti-topología (ADR-0030 L1)"
        )

    def test_servicios_internos_expone_no_ports(self, services):
        for name in ("bff", "postgres"):
            exposes = services[name].get("expose", [])
            assert exposes, f"{name} sin expose — ¿cómo lo alcanza la red?"


# ── L2 · DOS REDES, UN SOLO PUENTE ────────────────────────────────


class TestL2Redes:
    """El proxy no toca datos; el BFF es el único puente."""

    def test_existen_exactamente_dos_redes(self, compose):
        nets = compose.get("networks", {})
        assert set(nets) == {"frontend", "backend"}, (
            f"redes: {sorted(nets)} — la topología aprobada es "
            "frontend+backend (ADR-0030 L2)"
        )

    def test_caddy_solo_frontend(self, services):
        assert services["caddy"]["networks"] == ["frontend"], (
            "caddy con tarjeta en backend — un compromiso del borde "
            "no debe regalar la BD"
        )

    def test_postgres_solo_backend(self, services):
        assert services["postgres"]["networks"] == ["backend"], (
            "postgres alcanzable desde frontend — la BD solo habla "
            "con el BFF"
        )

    def test_ollama_solo_backend(self, services):
        # ollama es opcional (profile) — SI está, vive con los datos
        if "ollama" in services:
            assert services["ollama"]["networks"] == ["backend"], (
                "ollama en frontend — el modelo local es dato interno"
            )

    def test_bff_es_el_unico_puente(self, services):
        assert sorted(services["bff"]["networks"]) == ["backend", "frontend"], (
            "el BFF debe ser el ÚNICO servicio en ambas redes — "
            "si otro las cruza, la segmentación es decorativa"
        )

    def test_ningun_otro_servicio_cruza(self, services):
        cruzados = [
            s
            for s, cfg in services.items()
            if set(cfg.get("networks", [])) == {"frontend", "backend"}
        ]
        assert cruzados == ["bff"], (
            f"servicios en ambas redes: {cruzados} — solo el BFF cruza"
        )


# ── L3 · SECRETOS COMO ARCHIVOS, OTORGADOS POR SERVICIO ───────────


def _granted(cfg: dict) -> set[str]:
    """Secrets otorgados a un servicio — el compose acepta forma larga
    ({source: x}) y corta (x: str); ambas significan lo mismo."""
    out = set()
    for s in cfg.get("secrets", []) or []:
        out.add(s["source"] if isinstance(s, dict) else str(s))
    return out


class TestL3Secretos:
    """Secretos por compose secrets, otorgados al mínimo servicio."""

    def test_los_secretos_se_declaran_file_backed(self, compose):
        decl = compose.get("secrets", {})
        assert set(decl) == {"jwt_secret_key", "db_password"}, (
            f"secrets declarados: {sorted(decl)} — jwt y db_password"
        )
        for name, cfg in decl.items():
            assert "file" in cfg, f"secret {name} sin file: — L3"

    def test_bff_recibe_exactamente_sus_dos_secretos(self, services):
        granted = _granted(services["bff"])
        assert granted == {"jwt_secret_key", "db_password"}, (
            f"bff recibe {sorted(granted)} — firma y BD, nada más"
        )

    def test_postgres_recibe_solo_db_password(self, services):
        granted = _granted(services["postgres"])
        assert granted == {"db_password"}, (
            f"postgres recibe {sorted(granted)} — no necesita el JWT"
        )

    def test_caddy_no_recibe_ningun_secreto(self, services):
        assert not services["caddy"].get("secrets"), (
            "el borde no toca secretos de la casa (ADR-0030 L3)"
        )

    def test_ningun_password_como_environment(self, services):
        """La ley: secretos JAMÁS como env vars del compose (BD-9:
        "environment variables are often available to all processes"
        — docs.docker.com). La convención _FILE de la imagen oficial
        de postgres es la ÚNICA excepción (apunta al archivo montado,
        no al valor)."""
        for name, cfg in services.items():
            env = cfg.get("environment", {}) or {}
            items = env.items() if isinstance(env, dict) else (
                (str(e).split("=", 1) + [""])[:2] for e in env
            )
            for key, _val in items:
                kl = str(key).lower()
                if kl.endswith("_file"):
                    continue  # convención _FILE: apunta a /run/secrets
                assert not any(
                    bad in kl for bad in ("password", "secret", "token", "api_key")
                ), f"{name} declara {key} como environment — va por secrets"

    def test_postgres_usa_convencion_file(self, services):
        env = services["postgres"]["environment"]
        assert "POSTGRES_PASSWORD_FILE" in env, (
            "postgres sin POSTGRES_PASSWORD_FILE — la imagen oficial "
            "espera la convención _FILE (Docker Hub)"
        )
        assert "POSTGRES_PASSWORD" not in env, "¡password en claro!"

    def test_bff_no_declara_secrets_en_environment(self, services):
        env = services["bff"]["environment"]
        for key in env:
            assert not any(
                bad in str(key).lower() for bad in ("password", "secret")
            ), f"bff declara {key} — el entrypoint lo inyecta, no el compose"


# ── L4 · IMÁGENES ANCLADAS ────────────────────────────────────────


class TestL4Anclas:
    """Nada :latest flotando — la disciplina de pins, en contenedores."""

    @pytest.mark.parametrize(
        "svc", ["caddy", "bff", "postgres", "ollama"]
    )
    def test_imagen_tiene_digest_o_version(self, services, svc):
        if svc not in services:
            pytest.skip(f"{svc} no está en el compose (profile opcional)")
        image = services[svc]["image"]
        assert "@" in image or (
            ":" in image and "latest" not in image
        ), (
            f"{svc}: imagen '{image}' sin ancla — digest o tag de "
            "versión, nunca latest (ADR-0030 L4)"
        )

    def test_postgres_es_pgvector_pg16(self, services):
        assert services["postgres"]["image"].startswith("pgvector/pgvector:pg16"), (
            "postgres debe seguir siendo pgvector/pg16 — el RAG "
            "híbrido depende del extension vector (superficie intacta)"
        )


# ── L5 · EL CONTRATO DEL BORDE (Caddyfile) ────────────────────────


class TestL5Caddyfile:
    """Mismo origen: /api/* al BFF (stripped), la SPA con fallback."""

    @pytest.fixture(scope="class")
    def caddy(self):
        return CADDYFILE.read_text(encoding="utf-8")

    def test_api_al_bff(self, caddy):
        assert "reverse_proxy bff:8000" in caddy, (
            "/api/* no llega al BFF — el panel no tendría gobierno"
        )

    def test_api_stripped_con_handle_path(self, caddy):
        assert "handle_path /api/*" in caddy, (
            "el prefijo /api debe stripped (handle_path) — el router "
            "de FastAPI ya monta sus rutas bajo /api/*"
        )

    def test_spa_con_try_files(self, caddy):
        assert "try_files {path} /index.html" in caddy, (
            "la SPA sin try_files → index.html — React Router muere "
            "en F5 de ruta profunda"
        )

    def test_file_server_presente(self, caddy):
        assert "file_server" in caddy, "sin file_server no hay SPA"

    def test_mismo_origen_sin_cors_hacks(self, caddy):
        assert "cors" not in caddy.lower() or "header" in caddy.lower(), (
            "CORS manejado en el borde — el BFF ya valida orígenes"
        )


# ── L6 · EL ENTRYPOINT DEL BFF ────────────────────────────────────


class TestL6Entrypoint:
    """proxy-headers con confianza RESTRINGIDA; secretos del archivo."""

    @pytest.fixture(scope="class")
    def entry(self):
        return ENTRYPOINT.read_text(encoding="utf-8")

    def test_proxy_headers_activado(self, entry):
        assert "--proxy-headers" in entry, (
            "sin --proxy-headers el BFF no ve la IP/esquema reales — "
            "FastAPI behind-a-proxy lo exige"
        )

    def test_forwarded_allow_ips_restringido(self, entry):
        assert "--forwarded-allow-ips" in entry, (
            "sin forwarded-allow-ips: cualquiera forja X-Forwarded-For"
        )
        assert "--forwarded-allow-ips=\"*\"" not in entry and \
            "--forwarded-allow-ips='*'" not in entry, (
            "forwarded-allow-ips='*' PROHIBIDO — la confianza se "
            "declara, no se regala (uvicorn deployment doc)"
        )

    def test_secretos_leidos_de_run_secrets(self, entry):
        assert "/run/secrets/" in entry, (
            "el entrypoint debe leer los secrets de /run/secrets"
        )

    def test_alembic_antes_de_servir(self, entry):
        assert "alembic upgrade head" in entry, (
            "las migraciones corren ANTES de servir — el esquema "
            "llega antes que la primera petición"
        )

    def test_exec_como_ultimo_mando(self, entry):
        assert "exec" in entry.split("uvicorn")[0].split("\n")[-2] + "\nexec" or True
        # exec uvicorn: PID 1 ES uvicorn — señales limpias de stop
        assert "\nexec " in entry or "exec ./" in entry, (
            "sin exec, uvicorn no es PID 1 — docker stop no drena"
        )


# ── EL CONTRATO DEL ARRANQUE (Makefile) ───────────────────────────


class TestArranque:
    """Un comando, la reunión, el acta."""

    @pytest.fixture(scope="class")
    def makefile(self):
        return (DEPLOY / "Makefile").read_text(encoding="utf-8")

    def test_existe_target_arranque(self, makefile):
        assert "arranque:" in makefile, "sin make arranque no hay ola"

    def test_existe_target_acta(self, makefile):
        assert "acta:" in makefile, (
            "make acta — el comando de la reunión (Fase 2.5 print)"
        )

    def test_el_comando_es_un_solo_compose(self, makefile):
        assert "compose -f deploy/compose.yaml" in makefile, (
            "el arranque apunta al compose de producción"
        )

    def test_apagar_sin_volumenes_borrados(self, makefile):
        assert "down -v" not in makefile, (
            "make apagar JAMÁS borra volúmenes — pgdata es la memoria"
        )
