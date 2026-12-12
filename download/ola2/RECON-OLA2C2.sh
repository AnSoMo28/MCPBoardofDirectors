#!/usr/bin/env bash
# RECON-OLA2C2.sh — recuperación de lo que el paste truncó (C0-C2 + inicio C3).
# PROTOCOLO NUEVO: TODO el output se guarda en download/ola2/OUT-RECON-OLA2C2.txt
# (aunque el terminal se trunque, el archivo lo tiene completo — subilo si corta).
# Solo LEE; no imprime .env jamás.
set -uo pipefail
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }
OUT="download/ola2/OUT-RECON-OLA2C2.txt"
exec > >(tee "$OUT") 2>&1
APP="club-platform-castillo_country_club"
SRC="$APP/backend/src"
say(){ printf '\n═══ %s ═══\n' "$*"; }

say "S0 · Sanity"
echo "rama $(git branch --show-current) @ $(git rev-parse --short HEAD) — esperado audit/p2c3 @ 6540804"
echo "output completo guardado en: $OUT"

say "S1 · AUTH vertical completo (lo que Ola 2.1 convierte en tabla + repo)"
for f in models.py seed_users.py password_service.py jwt_service.py rbac.py middleware.py; do
  F="$SRC/club_mcp/auth/$f"
  [ -f "$F" ] && { echo "--- auth/$f · $(wc -l <"$F") líneas ---"; cat "$F"; }
done

say "S2 · CONFIG + patrón de tests de auth de Ola 1"
find "$SRC/club_mcp/config" -type f -name '*.py' -not -path '*__pycache__*' | while read -r F; do
  echo "--- $F · $(wc -l <"$F") líneas ---"; cat "$F"
done
F="$APP/backend/tests/unit/api/test_auth_routes.py"
[ -f "$F" ] && { echo "--- $F · $(wc -l <"$F") líneas ---"; cat "$F"; }

say "S3 · repositories/__init__.py + arranque de compliance_repo (patrón in-memory)"
F="$SRC/club_mcp/db/repositories/__init__.py"
echo "--- $F · $(wc -l <"$F") líneas ---"; cat "$F"
F="$SRC/club_mcp/db/repositories/compliance_repo.py"
echo "--- $F · head 1-90 ---"; sed -n '1,90p' "$F"

say "S4 · ci-baseline.json (los valores vivos de los ratchets)"
cat "$APP/backend/docs/evidence/ci-baseline.json" 2>/dev/null || echo "(no encontrado en esa ruta)"
echo "--- docs/evidence/ ---"; ls "$APP/backend/docs/evidence" 2>/dev/null | head -12

say "S5 · doble check alembic en backend/ (sin venvs)"
find "$APP/backend" -name 'alembic*' -not -path '*venv*' -not -path '*__pycache__*' 2>/dev/null | head -5
echo "(vacío = confirmado: Ola 2.1 hace el alembic init desde cero)"

printf '\n✓ recuperación completa — todo quedó también en %s\n' "$OUT"
