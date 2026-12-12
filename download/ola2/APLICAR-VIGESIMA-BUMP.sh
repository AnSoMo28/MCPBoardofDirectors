#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-VIGESIMA-BUMP · parche 0060 (bump G36 masters v9.31 —
# absorbe la decimonovena: Q-PER-01 CERRADO DEL TODO)
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0060-chore-G36-masters-v9.31-decimonovena-absorbida.patch"
EXPECT_MD5="223d997270642a69b4d812060f40d1fc"
EXPECT_BASE="5bb4cc2"   # punta = bis 0059 (run #73 VERDE 5/5)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"

echo "══ APLICAR-VIGESIMA-BUMP · parche 0060 (G36 · masters v9.31 · Q-PER-01 CERRADO DEL TODO) ══"

# ── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──
echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"

REMOTE=$(git ls-remote origin audit/p2c3 | awk '{print $1}')
if [ "${REMOTE:0:7}" != "$EXPECT_BASE" ]; then
  echo "✗ remoto no es $EXPECT_BASE (es ${REMOTE:0:7}) — el parche calza SOLO sobre la punta bis 0059"
  exit 1
fi
echo "remoto : $EXPECT_BASE ✓ (punta = bis 0059 · run #73 VERDE 5/5)"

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
# negativa — v9.31 SOLO existe tras aplicar el 0060.
grep -q '9.31 · Generación G36' club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "✗ masters ya en v9.31 — ¿0060 ya corrió?"; exit 1; }
# positivas — la base ES 5bb4cc2 (bis 0059 aplicado):
grep -q '9.30 · Generación G35' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "✗ masters no están en v9.30 — la base no es 5bb4cc2"; exit 1; }
grep -q 'guest_rows: Sequence\[GuestMonthlySnapshotORM\]' club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/ml_intelligence_repo.py \
  || { echo "✗ sin el fix bis 0059 — la base no es 5bb4cc2"; exit 1; }
echo "anclas : v9.31 ausente ✓ · v9.30 presente ✓ · bis 0059 presente ✓ (base correcta)"

GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"

# ── PASO 1 · git am + push ──
echo ""
echo "── PASO 1 · git am (parche 0060) + push ──"
git am "$PATCH"
HEAD_SHA=$(git rev-parse HEAD)
echo "✓ 0060 aplicado @ ${HEAD_SHA:0:7} · autor $(git log -1 --format='%an <%ae>')"
git push origin audit/p2c3
echo "✓ push ${EXPECT_BASE}..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #74 esperado)"

# ── PASO 2 · CI por head_sha vía API pública (sin gh) ──
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #74 · 5/5 VERDE: consistency 13/13 con masters v9.31 (MC-01 BASE=CP=CL=9.31) · pytest 974 · persistencia 128 · ruff = baseline · mypy = baseline 733 · smoke B0 · SOLO 3 archivos .md tocados (0 código — los gates de código ni se enteran)"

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
      echo "✓ CI VERDE — MASTERS v9.31 · G36 · OLA 2.1-DECIMONOVENA ABSORBIDA · Q-PER-01 CERRADO DEL TODO"
      echo "   19/19 verticales persistentes · 0 repos in-memory · el árbol ↔ masters ↔ manifest vuelven a calzar EXACTO"
      echo "   $REPO_API/actions/runs (branch audit/p2c3 · run #${RN})"
      exit 0
    else
      echo "✗ CI ROJO — run #${RN} (log: $REPO_API/actions/runs — o gh run view si tenés gh)"
      exit 1
    fi
  fi
done
echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3 | grep conclusion"
exit 1
