#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-ERRATA-G36.1 · parche 0061 (árbol alembic del BASE cortado
# en 0018 — 3 líneas: 0019/0020/0021 listadas, head real = 21)
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0061-chore-G36.1-errata-masters-alembic-0019-0021.patch"
EXPECT_MD5="f64417f16365852d25478f74f9a66ae9"
EXPECT_BASE="3085b98"   # punta = bump G36 (run #74 VERDE 5/5)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"

echo "══ APLICAR-ERRATA-G36.1 · parche 0061 (BASE alembic 0019-0021 · MC 13/13) ══"

# ── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──
echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"

REMOTE=$(git ls-remote origin audit/p2c3 | awk '{print $1}')
if [ "${REMOTE:0:7}" != "$EXPECT_BASE" ]; then
  echo "✗ remoto no es $EXPECT_BASE (es ${REMOTE:0:7}) — el parche calza SOLO sobre la punta bump G36"
  exit 1
fi
echo "remoto : $EXPECT_BASE ✓ (punta = bump G36 v9.31 · run #74 VERDE 5/5)"

LOCAL=$(git rev-parse HEAD)
if [ "$LOCAL" != "$REMOTE" ]; then
  echo "✗ local ($LOCAL) ≠ remoto ($REMOTE) — primero: git pull"
  exit 1
fi
echo "local  : en punta ✓"

if [ -n "$(git status --porcelain --untracked-files=no | grep -v "^??")" ]; then
  echo "✗ árbol con cambios sin commit — commiteá o stash antes"
  exit 1
fi
echo "índice vacío ✓"

# anclas por LÍNEA EXACTA:
grep -q '0019_rag_chunks (VECTOR 1024)' club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "✗ errata ya aplicada (0019 listada) — ¿0061 ya corrió?"; exit 1; }
grep -q '0018_approvalengine (2 tablas + 2 índices)' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "✗ sin la línea 0018 — la base no es v9.31 bump G36"; exit 1; }
grep -q '9.31 · Generación G36' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "✗ masters no están en v9.31 — la base no es 3085b98"; exit 1; }
echo "anclas : 0019 ausente ✓ · 0018 presente ✓ · v9.31 presente ✓ (base correcta)"

GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"

# ── PASO 1 · git am + push ──
echo ""
echo "── PASO 1 · git am (parche 0061) + push ──"
git am "$PATCH"
HEAD_SHA=$(git rev-parse HEAD)
echo "✓ 0061 aplicado @ ${HEAD_SHA:0:7} · autor $(git log -1 --format='%an <%ae>')"
git push origin audit/p2c3
echo "✓ push ${EXPECT_BASE}..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #75 esperado)"

# ── PASO 2 · CI por head_sha vía API pública (sin gh) ──
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #75 · 5/5 VERDE: consistency 13/13 (v9.31 · 3 líneas de .md · 0 código)"

poll() {
  curl -sS "$REPO_API/actions/runs?branch=audit/p2c3&per_page=5" 2>/dev/null \
    | python3 -c "
import json, sys
sha = '$HEAD_SHA'
try:
    runs = json.load(sys.stdin).get('workflow_runs', [])
except Exception:
    print('parse-error'); raise SystemExit
for r in runs:
    if r['head_sha'][:len(sha)] == sha:
        print(f\"{r['status']}|{r.get('conclusion') or ''}|{r['run_number']}\")
        break
else:
    print('pending|')
"
}

i=0
while [ $i -lt 20 ]; do
  i=$((i + 1))
  sleep 30
  STATUS=$(poll)
  S="${STATUS%%|*}"
  REST="${STATUS#*|}"
  CONC="${REST%%|*}"
  RN="${REST##*|}"
  echo "$i/20 · run #${RN:-?} · ${S}${CONC:+ · $CONC}"
  if [ "$S" = "completed" ]; then
    if [ "$CONC" = "success" ]; then
      echo ""
      echo "✓ CI VERDE — ERRATA G36.1 CERRADA · masters v9.31 íntegros (alembic head 0021 = 21 migraciones listadas)"
      echo "   $REPO_API/actions/runs (branch audit/p2c3 · run #${RN})"
      exit 0
    else
      echo "✗ CI ROJO — run #${RN} (log: $REPO_API/actions/runs)"
      exit 1
    fi
  fi
done
echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3"
exit 1
