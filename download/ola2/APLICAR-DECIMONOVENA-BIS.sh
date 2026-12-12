#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-DECIMONOVENA-BIS · parche 0059 (fix mypy ratchet del
# run #72 — la vertical 19 YA está en el árbol vía 0058 @ 025a6ba)
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0059-fix-Ola2.1-decimonovena-bis-mypy-ratchet-typing-data-layer.patch"
EXPECT_MD5="51c30e1ccd5075ac11df0e2853b7f559"
EXPECT_BASE="025a6ba"   # punta = 0058 aplicado (run #72 ROJO SOLO en mypy)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"

echo "══ APLICAR-DECIMONOVENA-BIS · parche 0059 (fix mypy ratchet · run #72 root cause) ══"

# ── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──
echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"

REMOTE=$(git ls-remote origin audit/p2c3 | awk '{print $1}')
if [ "${REMOTE:0:7}" != "$EXPECT_BASE" ]; then
  echo "✗ remoto no es $EXPECT_BASE (es ${REMOTE:0:7}) — el parche calza SOLO sobre la punta 0058"
  exit 1
fi
echo "remoto : $EXPECT_BASE ✓ (punta = 0058 aplicado · run #72 ROJO en mypy — este parche lo cierra)"

LOCAL=$(git rev-parse HEAD)
if [ "$LOCAL" != "$REMOTE" ]; then
  echo "✗ local ($LOCAL) ≠ remoto ($REMOTE) — primero: git pull"
  exit 1
fi
echo "local  : en punta ✓"

if [ -n "$(git diff --cached)" ] || [ -n "$(git status --porcelain --untracked-files=no | grep -v "^??")" ]; then
  echo "✗ árbol con cambios sin commit — commiteá o stash antes"
  exit 1
fi
echo "índice vacío ✓"

# anclas por LÍNEA EXACTA (discriminan base/aplicado):
# negativa — el fix SOLO existe tras aplicar el 0059.
grep -q 'guest_rows: Sequence\[GuestMonthlySnapshotORM\]' club-platform-castillo-country_club/backend/src/club_mcp/db/orm/repositories/ml_intelligence_repo.py \
  && { echo "✗ el fix ya está aplicado (Sequence[GuestMonthlySnapshotORM]) — ¿0059 ya corrió?"; exit 1; }
# positiva — la base ES 025a6ba: el vertical 19 presente.
grep -q 'return _MLIntelRepoORM(_persist_engine)' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "✗ sin el swap 19º — la base no es 025a6ba"; exit 1; }
grep -q 'ignore:Pandas4Warning:UserWarning' club-platform-castillo_country_club/backend/pyproject.toml \
  || { echo "✗ sin el olar prophet — la base no es 025a6ba"; exit 1; }
# positiva — el archivo con el BUG presente (typing del 0058 sin corregir):
grep -q 'type: ignore\[import-untyped\]' club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/ml_intelligence_repo.py \
  && { echo "✗ el archivo ya lleva type: ignore — ¿0059 ya corrió?"; exit 1; }
echo "anclas : fix ausente ✓ · swap 19º presente ✓ · olar presente ✓ (base correcta)"

GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"

# ── PASO 1 · git am + push ──
echo ""
echo "── PASO 1 · git am (parche 0059) + push ──"
git am "$PATCH"
HEAD_SHA=$(git rev-parse HEAD)
echo "✓ 0059 aplicado @ ${HEAD_SHA:0:7} · autor $(git log -1 --format='%an <%ae>')"
git push origin audit/p2c3
echo "✓ push ${EXPECT_BASE}..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #73 esperado)"

# ── PASO 2 · CI por head_sha vía API PÚBLICA (sin gh) ──
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #73 · 5/5 VERDE: consistency 13/13 · pytest 974 · persistencia 128 · ruff = baseline · MYPY = baseline 733 (el archivo del vertical aporta 0 — el fix cierra los +19 del run #72) · smoke B0"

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
      echo "✓ CI VERDE — OLA 2.1-DECIMONOVENA CERRADA · Q-PER-01 CERRADO DEL TODO (19/19 verticales · 0 repos in-memory)"
      echo "   el mypy ratchet del run #72 queda pagado: el archivo del vertical aporta 0 al baseline 733"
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
