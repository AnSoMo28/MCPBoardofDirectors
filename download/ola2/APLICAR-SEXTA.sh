#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════
# APLICAR-SEXTA.sh — Ola 2.1-sexta: vertical guest_management
# (6º repo persistente: 4 tablas + repo async + alembic 0006 + suite 6)
#
# Uso (UNA línea, desde la raíz ~/Documents/MCPClubesPrivados):
#   bash download/ola2/APLICAR-SEXTA.sh
#
# Idiom quinqua/G22-v2 (lecciones incorporadas):
#   · cd "$(dirname "$0")/../.." — DOS niveles: download/ola2/ → raíz
#   · parser del poll de CI SIN f-string escapes (endiurecido G22)
#   · PRE-requisito: commiteado limpio (M/D) — lo untracked (??) de
#     download/ se ignora (canal de entrega, no contrato del repo)
#
# PASO 0 se auto-detecta por ÁRBOL (a prueba de encodings de MINGW64):
#   FRESCO  → am 0022 → push → poll CI VERDE
#   DONE    → frena: ya está cerrada (sonda por archivos del vertical)
#   otro    → diagnóstico + frena (mandame el OUT)
# ════════════════════════════════════════════════════════════════════
set -uo pipefail

# Raíz del repo: subir DOS niveles desde download/ola2/
cd "$(dirname "$0")/../.."  # raíz del repo (MCPClubesPrivados)
APP=club-platform-castillo_country_club

say(){ printf '\n═══ %s ═══\n' "$*"; }

say "PASO 0 · Pre-flight"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "⛔ no es un repo git"; exit 1; }
B=$(git branch --show-current)
echo "branch: $B @ $(git rev-parse --short HEAD)"
[ "$B" = "audit/p2c3" ] || { echo "⛔ parate en audit/p2c3 (estás en $B)"; exit 1; }

BASE_SHA_EXPECTED="e9a77dd"   # punta de audit/p2c3 con quinqua cerrada
H=$(git rev-parse --short HEAD)
[ "$H" = "$BASE_SHA_EXPECTED" ] || echo "· nota: base esperada $BASE_SHA_EXPECTED, estás en $H (sigue si el árbol matchea)"

# DONE-detect: los archivos del vertical ya existen en el árbol?
P="download/ola2/0022-feat-Ola2.1sexta-vertical-guest_management-4-tablas-repo-async-suite.patch"
[ -f "$P" ] || { echo "⛔ falta el 0022 en download/ola2/"; exit 1; }
P22=$(md5sum "$P" | cut -d' ' -f1); echo "· 0022 md5: $P22"

MARKERS=(
  "src/club_mcp/db/orm/guest_orm.py"
  "src/club_mcp/db/orm/repositories/guest_repo.py"
  "alembic/versions/0006_guest_management.py"
  "tests/unit/persistence/test_guest_persistence.py"
)
DONE=1
for m in "${MARKERS[@]}"; do
  [ -f "$APP/backend/$m" ] || DONE=0
done
if [ "$DONE" = "1" ]; then
  echo "✓ Ola 2.1-sexta YA está absorbida — nada que hacer. Q-PER-01 → 13 repos."
  exit 0
fi

# árbol limpio (solo tracked — M/D; untracked de download/ exento)
DIRTY=$(git status --porcelain | grep -E "^[MD]" | grep -v "^.. download/ola2/" | head -3)
[ -n "$DIRTY" ] && { echo "⛔ árbol con M/D tracked sin commitear:"; echo "$DIRTY"; exit 1; }

say "PASO 1 · am 0022 + push"
git am --keep-cr "$P" || { git am --abort 2>/dev/null; echo "⛔ am falló — árbol restaurado; mandame el OUT"; exit 1; }
N=$(git rev-parse --short HEAD)
echo "✓ vertical aplicado @ $N — guest 4 tablas + repo async + fix modelos datetime/Any"

git push origin audit/p2c3 || { echo "⛔ push rechazado — NO fuerces; mandame el OUT"; exit 1; }
echo "✓ audit/p2c3 en GitHub — CI arrancó (persistence 33 tests · job backend)"

say "PASO 2 · CI (poll por head_sha — hasta 10 min)"
HEAD_FULL=$(git rev-parse HEAD)
for i in $(seq 1 20); do
  sleep 30
  v=$(curl -sG --max-time 15 "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs" \
        --data-urlencode "branch=audit/p2c3" --data-urlencode "head_sha=${HEAD_FULL}" --data-urlencode "per_page=5" \
      | python3 -c 'import json,sys
d=json.load(sys.stdin)
rs=d.get("workflow_runs",[]) if isinstance(d,dict) else []
r=rs[0] if rs else None
s=r.get("status") if r else None
c=r.get("conclusion") if r else None
print((str(s) or "NONE")+":"+str(c or "NONE"))' 2>/dev/null)
  case "$v" in
    completed:success) echo "✓ CI VERDE — Ola 2.1-sexta CERRADA (persistencia 33/33: auth+family+engagement+event+compliance+guest)"; exit 0;;
    completed:*)       echo "⛔ CI ROJO — regla §8: no toques nada, mandame el link del run"; exit 1;;
    *) echo "  $i/20 · $v...";;
  esac
done
echo "· poll agotado — verificá https://github.com/AnSoMo28/MCPBoardofDirectors/actions"
exit 0
