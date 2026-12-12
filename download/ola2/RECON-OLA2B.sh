#!/usr/bin/env bash
# RECON-OLA2B.sh — parte B: cierra los puntos ciegos de la recon v1
#   (v1 no podó .venv/node_modules, miró el pyproject equivocado y
#    buscó la guía a poca profundidad). Solo LEE; no imprime .env jamás.
#   B1 layout de db/ — ¿16 o 18 entidades? dónde vive auth
#   B2 el repo de auth — contenido acotado + esqueleto
#   B3 deps reales del backend + qué venv tiene qué
#   B4 config/DATABASE_URL + targets del Makefile
#   B5 docs de la guía (NEXT-STEPS / PAPERS) — búsqueda profunda sin venvs
#   B6 baselines del CI (mypy 735 · pytest 846) que Ola 2 re-baselineará
set -uo pipefail
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }
APP="club-platform-castillo_country_club"
SRC="$APP/backend/src"
say(){ printf '\n═══ %s ═══\n' "$*"; }

say "B0 · Sanity"
echo "rama $(git branch --show-current) @ $(git rev-parse --short HEAD) — esperado audit/p2c3 @ 6540804"

say "B1 · Layout de la capa db (¿16 o 18 entidades?)"
ls "$SRC/club_mcp" 2>/dev/null || echo "⛔ no encuentro $SRC/club_mcp — pegame: ls $SRC"
echo "--- db/ ---"; ls "$SRC/club_mcp/db" 2>/dev/null
echo "--- db/repositories/ (líneas · archivo) — lista COMPLETA ---"
wc -l "$SRC/club_mcp/db/repositories/"*.py 2>/dev/null | sort -rn
W="$SRC/club_mcp/db/__init__.py"
echo "--- db/__init__.py (wiring de los repos) ---"
[ -f "$W" ] && { echo "($(wc -l <"$W") líneas)"; sed -n '1,120p' "$W"; } || echo "(no hay __init__.py en db/)"

say "B2 · AUTH — dónde vive y su forma"
find "$SRC" -type f -name '*.py' \( -iname '*auth*' -o -iname '*session*' -o -iname '*token*' -o -iname '*user*' \) 2>/dev/null | head -12
echo "--- hits semánticos ---"
grep -rliE 'authenticate|password|verify_token' "$SRC" --include='*.py' 2>/dev/null | head -8
AUTH=$(find "$SRC/club_mcp/db/repositories" -type f -name '*.py' \( -iname '*auth*' -o -iname '*user*' -o -iname '*session*' \) 2>/dev/null | head -1)
[ -z "$AUTH" ] && AUTH=$(find "$SRC" -type f -name '*.py' -iname '*auth*' 2>/dev/null | head -1)
if [ -n "$AUTH" ]; then
  L=$(wc -l <"$AUTH")
  echo "--- $AUTH · $L líneas ---"
  if [ "$L" -le 350 ]; then cat "$AUTH"; else sed -n '1,250p' "$AUTH"; fi
  echo "--- esqueleto ---"
  grep -nE '^(class |def |async def |    (async )?def )' "$AUTH" | head -60
else
  echo "(no hay archivo *auth* — con la lista de B1 elijo yo el candidato)"
fi

say "B3 · Deps del backend + qué venv tiene qué"
P="$APP/backend/pyproject.toml"
if [ -f "$P" ]; then
  L=$(wc -l <"$P")
  echo "--- $P · $L líneas ---"
  sed -n '1,160p' "$P"
  [ "$L" -gt 160 ] && { echo "--- (archivo largo — secciones restantes) ---"; grep -nE '^\[|dependencies' "$P" | head -25; }
else
  echo "(no hay backend/pyproject.toml — pegame: ls $APP/backend)"
fi
for R in requirements.txt requirements-dev.txt requirements-lock.txt; do
  F="$APP/backend/$R"
  [ -f "$F" ] && { echo "--- $F (grep DB-stack) ---"; grep -iE 'sqlalchemy|alembic|psycopg|asyncpg|pgvector|pydantic|fastapi' "$F"; }
done
for V in .venv "$APP/.venv" "$APP/backend/.venv"; do
  [ -d "$V/Lib/site-packages" ] || continue
  echo "--- $V · DB-stack instalada ---"
  ls "$V/Lib/site-packages" | grep -iE '^(sqlalchemy|alembic|psycopg|asyncpg|pgvector)' || echo "  (sin nada de DB)"
  echo "    club_mcp editable: $(ls "$V/Lib/site-packages" | grep -icE 'club_mcp|__editable__') coincidencias"
done

say "B4 · Config (DATABASE_URL) + Makefile — sin imprimir .env"
grep -rn 'DATABASE_URL\|POSTGRES' "$SRC" --include='*.py' 2>/dev/null | head -15 || echo "(sin referencias — Ola 2 la introduce)"
find "$APP" "$APP/backend" -maxdepth 1 -name '.env*' 2>/dev/null
[ -f "$APP/.env.example" ] && { echo "--- .env.example ---"; sed -n '1,40p' "$APP/.env.example"; }
echo "--- targets del Makefile ---"
grep -nE '^[a-zA-Z0-9_.-]+:' "$APP/Makefile" 2>/dev/null | head -25

say "B5 · Docs de la guía (búsqueda profunda, sin venvs/node_modules)"
PRUNE=\( -name .git -o -name node_modules -o -name .venv \)
find . \( -name .git -o -name node_modules -o -name .venv \) -prune -o -type f \( -name 'NEXT-STEPS*' -o -name 'PAPERS*' \) -print 2>/dev/null
echo "--- .md que mencionan Ola 2 ---"
find . \( -name .git -o -name node_modules -o -name .venv \) -prune -o -type f -name '*.md' -print0 2>/dev/null \
  | xargs -0 -r grep -liE 'ola ?2' 2>/dev/null | head -12 || true
G=$(find . \( -name .git -o -name node_modules -o -name .venv \) -prune -o -type f -name 'NEXT-STEPS*' -print 2>/dev/null | head -1)
if [ -n "$G" ]; then
  echo "--- $G ($(wc -l <"$G") líneas) · headers ---"
  grep -n '^#' "$G" | head -40
  echo "--- sección S5 / Ola 2 ---"
  grep -nA12 -iE 'S5|ola ?2' "$G" | head -90
else
  echo "(NEXT-STEPS* no está en el árbol — la guía vive solo en el chat: me la pasás cuando retomemos GUIA-MAESTRA)"
fi
PP=$(find . \( -name .git -o -name node_modules -o -name .venv \) -prune -o -type f -name 'PAPERS*' -print 2>/dev/null | head -1)
[ -n "$PP" ] && echo "PAPERS encontrado: $PP ($(wc -l <"$PP") líneas) — lo leo completo para GUIA-MAESTRA"

say "B6 · Baselines del CI (lo que Ola 2 deberá re-baselinear)"
ls .github/workflows 2>/dev/null
for WF in .github/workflows/*.yml .github/workflows/*.yaml; do
  [ -f "$WF" ] || continue
  H=$(grep -nE 'mypy|pytest|vitest|735|846|470|ratchet|baseline|fail-fast|secret' "$WF" | head -12)
  [ -n "$H" ] && { echo "--- $WF ---"; echo "$H"; }
done

printf '\n✓ recon B completo — pegame la salida y te entrego el diseño de Ola 2.1\n'
