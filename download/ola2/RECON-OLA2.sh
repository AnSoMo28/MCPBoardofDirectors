#!/usr/bin/env bash
# RECON-OLA2.sh — junta TODO el contexto que necesito para diseñar Ola 2.1
# (persistencia real: alembic + postgres+pgvector, repo por repo desde auth).
# Solo LEE: no modifica nada, no imprime .env ni secretos.
# Corrélo y pegame la salida COMPLETA (si corta, en 2-3 mensajes).
set -uo pipefail
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }
APP="club-platform-castillo_country_club"
say(){ printf '\n═══ %s ═══\n' "$*"; }

say "R0 · Sanity post-Ola 1"
git status -sb
git log --oneline -6
echo "tags: $(git tag --list 'v9.1*' | tr '\n' ' ')"
echo "HEAD: $(git rev-parse --short HEAD) — esperado 6540804 (5468724 fue el test, ya descartado)"

say "R1 · Intérpretes (a dónde instala tu pip)"
echo "python -> $(command -v python) · $(python -V 2>&1)"
echo "pip    -> $(command -v pip)"
pip -V 2>&1

say "R2 · docker-compose (postgres+pgvector)"
for f in $(find . -maxdepth 3 -name 'docker-compose*.y*ml' -not -path './.git/*' 2>/dev/null); do
  echo "--- $f ---"; sed -n '1,120p' "$f"
done

say "R3 · ¿alembic ya existe?"
A=$(find . -maxdepth 4 \( -name 'alembic.ini' -o -name 'alembic' \) -not -path './.git/*' -not -path '*__pycache__*' 2>/dev/null)
[ -n "$A" ] && echo "$A" || echo "(nada — Ola 2.1 hará el alembic init desde cero)"
echo "--- raíz de $APP ---"; ls "$APP" 2>/dev/null | head -25 || echo "⛔ no encuentro la carpeta $APP"

say "R4 · Deps DB declaradas (alembic/sqlalchemy/psycopg/pgvector)"
for f in "$APP/pyproject.toml" "$APP/requirements.txt" "$APP/requirements-dev.txt" pyproject.toml requirements.txt; do
  [ -f "$f" ] && { echo "--- $f ---"; grep -inE 'alembic|sqlalchemy|psycopg|pgvector|asyncpg' "$f" | head -20; }
done

say "R5 · Capa de repos (mapa de las 18 entidades in-memory)"
find "$APP" -type d \( -iname '*repositor*' -o -iname '*repo*' \) -not -path '*__pycache__*' 2>/dev/null | head -10
echo "--- archivos de repos (líneas · path) ---"
find "$APP" -type f -name '*.py' \( -path '*repositor*' -o -iname '*repo*.py' \) -not -path '*__pycache__*' 2>/dev/null \
  | while read -r f; do echo "$(wc -l <"$f") · $f"; done | sort -rn | head -30

say "R6 · El repo de AUTH (primera migración)"
find "$APP" -type f -name '*.py' -iname '*auth*' -not -path '*__pycache__*' 2>/dev/null | head -6
AUTH=$(find "$APP" -type f -name '*.py' -path '*repositor*' -iname '*auth*' -not -path '*__pycache__*' 2>/dev/null | head -1)
[ -z "$AUTH" ] && AUTH=$(find "$APP" -type f -name '*.py' -iname '*auth*' -not -path '*__pycache__*' 2>/dev/null | head -1)
if [ -n "$AUTH" ]; then
  L=$(wc -l <"$AUTH")
  echo "--- $AUTH · $L líneas ---"
  sed -n '1,400p' "$AUTH"
  echo "--- esqueleto (clases/métodos, para ver más allá del corte) ---"
  grep -nE '^(class |def |async def |    (async )?def )' "$AUTH" | head -80
else
  echo "(no matcheo *auth* — pegame el listado de R5 y te digo cuál es)"
fi

say "R7 · La guía (NEXT-STEPS-2027.md) + download/"
G=$(find . -maxdepth 3 -name 'NEXT-STEPS-2027.md' -not -path './.git/*' 2>/dev/null | head -1)
if [ -n "$G" ]; then
  L=$(wc -l <"$G")
  echo "--- $G · $L líneas ---"
  if [ "$L" -le 350 ]; then cat "$G"
  else
    echo "(solo esqueleto — después te pido rangos exactos)"
    grep -n '^#' "$G" | head -50
    echo "--- matches Ola 2 / S5 / §8 ---"
    grep -nE 'Ola ?2|S5|§8' "$G" | head -30
  fi
else
  echo "(no encontré NEXT-STEPS-2027.md — decime la ruta si está en otro lado)"
fi
echo "--- download/ ---"; ls download/ 2>/dev/null

printf '\n✓ recon completo — pegame la salida entera y arranco el diseño de Ola 2.1\n'
