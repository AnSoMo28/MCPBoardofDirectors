#!/bin/sh
# ══════════════════════════════════════════════════════════════════
# deploy/entrypoint.sh — el puente secrets→proceso (Ola 7.2 · ADR-0030)
#
# Docker Compose monta los secrets como ARCHIVOS en /run/secrets/
# ("Services can only access secrets when explicitly granted" —
# docs.docker.com · use-secrets). Este entrypoint los lee y los
# exporta como variables SOLO del proceso uvicorn que va a arrancar:
# nunca terminan en `docker inspect`, nunca en el environment del
# contenedor, nunca en un log de shell (L3 del ADR-0030).
#
# El orden fail-fast es la ley de Ola 1 (Q-SEC-01) actuando en el
# borde del deploy: si falta un secreto, el contenedor MUERE con
# mensaje claro — no arranca "a medias".
# ══════════════════════════════════════════════════════════════════
set -eu

die() { echo "[entrypoint] FATAL: $*" >&2; exit 1; }

read_secret() {
    # lee un secret montado, sin eco del valor — solo su longitud
    f="/run/secrets/$1"
    [ -f "$f" ] || die "secret '$1' no montado en $f — el compose lo otorga; ¿se desplegó deploy/secrets/?"
    val="$(cat "$f")"
    [ -n "$val" ] || die "secret '$1' vacío — regenerar (deploy/README.md §rotación)"
    echo "$val"
}

JWT_SECRET_KEY="$(read_secret jwt_secret_key)"
export JWT_SECRET_KEY
CLUB_DB_PASSWORD="$(read_secret db_password)"
export CLUB_DB_PASSWORD

# La URL completa de conexión se compone de la TOPOLOGÍA (env, no
# secreto: host/puerto/usuario/base) + la contraseña (secreto).
export DATABASE_URL="postgresql+asyncpg://${CLUB_DB_USER:-club_user}:${CLUB_DB_PASSWORD}@${CLUB_DB_HOST:-postgres}:${CLUB_DB_PORT:-5432}/${CLUB_DB_NAME:-club_db}"
unset CLUB_DB_PASSWORD

# Migraciones ANTES de servir (alembic head) — el esquema llega
# antes que la primera petición de la junta. Idempotente: alembic
# en head es no-op.
echo "[entrypoint] aplicando migraciones (alembic upgrade head)…"
./backend/.venv/bin/python -m alembic upgrade head 2>/dev/null \
    || python -m alembic upgrade head \
    || die "alembic falló — la BD no está lista; revisa postgres healthcheck"

# Q-SEC-01 de verdad: production con secreto placeholder NO ARRANCA.
# El validador de settings.py lo rechaza — lo dejamos actuar y si
# pasa (secreto real), servimos.
echo "[entrypoint] arrancando BFF — uvicorn (proxy-headers: solo caddy)…"
exec ./backend/.venv/bin/python -m uvicorn club_mcp.api.app:app \
    --host 0.0.0.0 --port 8000 \
    --proxy-headers \
    --forwarded-allow-ips="${CLUB_FORWARD_ALLOW_IPS:-172.28.0.0/16}" \
    --no-access-log
# --forwarded-allow-ips RESTRINGIDO a la red interna del compose:
# "anyone can set these headers you must configure which clients
# you will trust" (uvicorn · deployment). NUNCA '*' — el BFF no es
# alcanzable por nadie que no sea caddy, y aún así lo declaramos.
