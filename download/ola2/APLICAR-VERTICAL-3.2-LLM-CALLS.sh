#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-3.2-LLM-CALLS · parche 0062 (Ola 3.2 · cierre
# REAL de Q-LLM-02: llm_calls + presupuesto persistente)
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0062-feat-Ola3.2-vertical-llm-calls-presupuesto.patch"
EXPECT_MD5="e7707e0d97a9e4c5a5cb5ae4d3f3a91f"
EXPECT_BASE="89822a2"   # punta = errata G36.1 (run #75 VERDE)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"

echo "══ APLICAR-VERTICAL-3.2-LLM-CALLS · parche 0062 (Q-LLM-02 de verdad) ══"

# ── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──
echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"

REMOTE=$(git ls-remote origin audit/p2c3 | awk '{print $1}')
if [ "${REMOTE:0:7}" != "$EXPECT_BASE" ]; then
  echo "✗ remoto no es $EXPECT_BASE (es ${REMOTE:0:7}) — el parche calza SOLO sobre la punta errata G36.1"
  exit 1
fi
echo "remoto : $EXPECT_BASE ✓ (punta = errata G36.1 · run #75 VERDE)"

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

# anclas por LÍNEA EXACTA:
grep -q "llm_calls" club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  && { echo "✗ el vertical ya está aplicado (bootstrap cita llm_calls) — ¿0062 ya corrió?"; exit 1; }
grep -q "0019_rag_chunks (VECTOR 1024)" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "✗ BASE sin la errata G36.1 (0019 ausente) — corré APLICAR-ERRATA-G36.1.sh primero"; exit 1; }
[ ! -f club-platform-castillo_country_club/backend/alembic/versions/0022_llm_calls.py ] \
  || { echo "✗ 0022 ya existe — el vertical ya fue aplicado"; exit 1; }
echo "anclas : bootstrap sin llm_calls ✓ · errata G36.1 presente ✓ · 0022 ausente ✓ (base correcta)"

GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"

# ── PASO 1 · git am (parche 0062) + push ──
echo ""
echo "── PASO 1 · git am (parche 0062) + push ──"
git am "$PATCH"
HEAD_SHA=$(git rev-parse HEAD)
echo "✓ 0062 aplicado @ ${HEAD_SHA:0:7} · autor $(git log -1 --format='%an <%ae>')"
git push origin audit/p2c3
echo "✓ push ${EXPECT_BASE}..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #76 esperado)"

# ── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s · veredicto SOLO al completar) ──
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #76 · 5/5 VERDE: pytest 974 (968+6) · persistencia 128→134 (6 sqlite + 1 PG-real) · ruff = baseline · mypy = baseline 721 ≤ 733 · smoke B0 · consistency 13/13"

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
      echo "✓ CI VERDE — OLA 3.2 CERRADA · Q-LLM-02 DE VERDAD (presupuesto sobrevive restart)"
      echo "   2 tablas (llm_calls append-only + llm_usage_daily) · suite 6+1 · persistencia 128→134"
      echo "   $REPO_API/actions/runs (branch audit/p2c3 · run #${RN})"
      exit 0
    else
      echo "✗ CI ROJO — run #${RN} (log: $REPO_API/actions/runs)"
      echo "  si es mypy/ruff: la regla §3.2.8 exige bis con el vertical en 0 — pegame el log"
      exit 1
    fi
  fi
done
echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3"
exit 1
