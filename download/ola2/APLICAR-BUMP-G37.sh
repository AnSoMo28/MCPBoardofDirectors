#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-BUMP-G37 · parche 0063 (masters v9.32 · Ola 3.2 absorbida)
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0063-chore-G37-masters-v9.32-Ola3.2-absorbida.patch"
EXPECT_MD5="b3a8f01f74541384940c52b9c148b462"
EXPECT_BASE="aede317"   # punta = vertical Ola 3.2 (run #76 VERDE)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"

echo "══ APLICAR-BUMP-G37 · parche 0063 (masters v9.31 → v9.32) ══"

# ── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──
echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"

REMOTE=$(git ls-remote origin audit/p2c3 | awk '{print $1}')
if [ "${REMOTE:0:7}" != "$EXPECT_BASE" ]; then
  echo "✗ remoto no es $EXPECT_BASE (es ${REMOTE:0:7}) — el parche calza SOLO sobre la punta del vertical 3.2"
  exit 1
fi
echo "remoto : $EXPECT_BASE ✓ (punta = vertical Ola 3.2 · run #76 VERDE)"

LOCAL=$(git rev-parse HEAD)
if [ "$LOCAL" != "$REMOTE" ]; then
  echo "✗ local ($LOCAL) ≠ remoto ($REMOTE) — primero: git pull"
  exit 1
fi
echo "local  : en punta ✓"

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "✗ árbol con cambios sin commit — commiteá o stash antes"
  exit 1
fi
echo "índice vacío ✓"

# anclas por LÍNEA EXACTA (la errata G36.1 nació de un ancla floja):
grep -q "Version: 9.31 · Generación G36" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "✗ BASE no está en v9.31 — base incorrecta"; exit 1; }
# v2: el ancla v1 buscaba '0022_llm_calls' DENTRO de bootstrap.py (string
# inexistente — falso positivo en aede317). Evidencia real del vertical:
# la migración existe en el árbol y el swap del ledger vive en bootstrap.
[ -f club-platform-castillo_country_club/backend/alembic/versions/0022_llm_calls.py ] \
  || { echo "✗ migración 0022_llm_calls ausente — corré APLICAR-VERTICAL-3.2-LLM-CALLS.sh primero"; exit 1; }
grep -q "TokenUsageLedgerPersistent" club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "✗ bootstrap sin el swap OPT-IN del ledger — base incorrecta"; exit 1; }
grep -q "Version: 9.32" club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "✗ BASE ya dice v9.32 — ¿0063 ya corrió?"; exit 1; }
echo "anclas : BASE v9.31 ✓ · migración 0022 + swap del ledger ✓ · v9.32 ausente ✓ (base correcta)"

GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"

# ── PASO 1 · git am (parche 0063) + push ──
echo ""
echo "── PASO 1 · git am (parche 0063) + push ──"
git am "$PATCH"
HEAD_SHA=$(git rev-parse HEAD)
echo "✓ 0063 aplicado @ ${HEAD_SHA:0:7} · autor $(git log -1 --format='%an <%ae>')"

# verificación LOCAL antes del push (lección G36.1: el MC corre ANTES):
cd club-platform-castillo_country_club/backend
uv run python ../scripts/verify-master-consistency.py > /tmp/mc-g37.log 2>&1
MC_RC=$?
tail -3 /tmp/mc-g37.log
if [ $MC_RC -ne 0 ]; then
  echo "✗ MC ROJO local — abortando ANTES del push (git am --abort para deshacer)"
  exit 1
fi
echo "✓ MC 13/13 local — seguro pushear"
cd ../..

git push origin audit/p2c3
echo "✓ push ${EXPECT_BASE}..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #77 esperado)"

# ── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s · veredicto SOLO al completar) ──
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #77 · 5/5 VERDE: consistency 13/13 (v9.32 · 3 archivos .md · 0 código — mismas cifras que run #76)"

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
      echo "✓ CI VERDE — BUMP G37 CERRADO · masters v9.32 íntegros (Q-LLM-02 CERRADO DEL TODO)"
      echo "   Ola 3.2 absorbida: §3.11-PRIMA · pytest 981 CI · persistencia 135 CI · bloque duplicado G36 curado"
      echo "   $REPO_API/actions/runs (branch audit/p2c3 · run #${RN})"
      exit 0
    else
      echo "✗ CI ROJO — run #${RN} (log: $REPO_API/actions/runs)"
      echo "  si es consistency: el MC local ya pasó — pegame el log del job"
      exit 1
    fi
  fi
done
echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3"
exit 1
