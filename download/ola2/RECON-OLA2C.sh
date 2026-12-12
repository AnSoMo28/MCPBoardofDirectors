#!/usr/bin/env bash
# RECON-OLA2C.sh — parte C: contenido de los archivos que Ola 2.1 toca
#   (auth vertical · config/settings · convención de repos · ensamblado
#    del server · layout de tests · ci.yml · formato de masters).
#   Solo LEE; no imprime .env jamás.
set -uo pipefail
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }
APP="club-platform-castillo_country_club"
SRC="$APP/backend/src"
T="$APP/backend/tests"
say(){ printf '\n═══ %s ═══\n' "$*"; }

say "C0 · Sanity"
echo "rama $(git branch --show-current) @ $(git rev-parse --short HEAD) — esperado audit/p2c3 @ 6540804"

say "C1 · AUTH vertical completo (models/seed/jwt/password/rbac/middleware)"
for f in models.py seed_users.py password_service.py jwt_service.py rbac.py middleware.py; do
  F="$SRC/club_mcp/auth/$f"
  [ -f "$F" ] && { echo "--- auth/$f · $(wc -l <"$F") líneas ---"; cat "$F"; }
done

say "C2 · CONFIG (dónde vive get_settings — tocado en Ola 1.1)"
find "$SRC/club_mcp/config" -type f -name '*.py' -not -path '*__pycache__*' 2>/dev/null | while read -r F; do
  echo "--- $F · $(wc -l <"$F") líneas ---"; cat "$F"
done

say "C3 · Convención de repos + el patrón in-memory (el más chico: compliance)"
F="$SRC/club_mcp/db/repositories/__init__.py"
echo "--- $F · $(wc -l <"$F") líneas ---"; cat "$F"
F="$SRC/club_mcp/db/repositories/compliance_repo.py"
echo "--- $F · $(wc -l <"$F") líneas ---"; cat "$F"

say "C4 · server.py + bootstrap.py + registry.py (dónde se ensambla la app)"
for f in server.py bootstrap.py registry.py; do
  F="$SRC/club_mcp/$f"
  [ -f "$F" ] && { L=$(wc -l <"$F"); echo "--- $F · $L líneas (head 120 + esqueleto) ---"; sed -n '1,120p' "$F"; echo "--- esqueleto ---"; grep -nE '^(class |def |async def |    (async )?def )' "$F" | head -40; }
done

say "C5 · Tests backend (layout + conftest + patrón reciente de Ola 1)"
if [ -d "$T" ]; then
  ls "$T"
  F="$T/conftest.py"
  [ -f "$F" ] && { echo "--- $F · $(wc -l <"$F") líneas ---"; cat "$F"; }
  echo "--- tests de seguridad/auth de Ola 1 ---"
  find "$T" -type f \( -iname '*secur*' -o -iname '*secret*' -o -iname '*auth*' \) 2>/dev/null | head -8
  FIRST=$(find "$T" -maxdepth 1 -type f -name 'test_*.py' | sort | head -1)
  [ -n "$FIRST" ] && { echo "--- $FIRST · $(wc -l <"$FIRST") líneas (head 60) ---"; sed -n '1,60p' "$FIRST"; }
else
  echo "⛔ no encuentro $T — pegame: ls $APP/backend"
fi

say "C6 · Makefile + scripts/ + uv.lock (determinismo del CI)"
cat "$APP/Makefile" 2>/dev/null
echo "--- backend/scripts/ ---"; ls "$APP/backend/scripts" 2>/dev/null | head -20
echo "--- scripts/ raíz app ---"; ls "$APP/scripts" 2>/dev/null | head -20
ls "$APP/backend/uv.lock" "$APP/uv.lock" uv.lock 2>/dev/null || echo "(sin uv.lock en esas rutas)"

say "C7 · ci.yml COMPLETO (5 jobs + baselines + dónde entra el service postgres)"
cat .github/workflows/ci.yml

say "C8 · Masters: formato de versión (para el bump v9.13→v9.14)"
for f in MASTER_BASE.md MASTER_CHECKLIST.md MASTER_CHECKPOINT.md; do
  F="$APP/$f"
  [ -f "$F" ] && { echo "--- $f · $(wc -l <"$F") líneas (head 30) ---"; sed -n '1,30p' "$F"; }
done
grep -n 'v9\.13' "$APP"/MASTER_*.md 2>/dev/null | head -12

printf '\n✓ recon C completo — con esto escribo los parches de Ola 2.1\n'
