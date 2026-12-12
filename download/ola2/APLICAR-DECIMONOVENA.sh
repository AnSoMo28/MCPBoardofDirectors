#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-DECIMONOVENA · parche 0058 (vertical 19 ml_intelligence ·
# Q-PER-01 CERRADO — 0 repos in-memory · 19/19 verticales)
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0058-feat-Ola2.1-decimonovena-vertical-ml_intelligence.patch"
EXPECT_MD5="8220c9338462c6300d86f18fe4940946"
EXPECT_BASE="75f651d"   # punta = 0057-bis aplicado (run #71 verde)
REPO="club-platform-castillo_country_club"
BACKEND="$REPO/backend"

echo "══ APLICAR-DECIMONOVENA · parche 0058 (vertical ml_intelligence · Q-PER-01 CERRADO) ══"

# ── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──
echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"

REMOTE=$(git ls-remote origin audit/p2c3 | awk '{print $1}')
if [ "${REMOTE:0:7}" != "$EXPECT_BASE" ]; then
  echo "✗ remoto no es $EXPECT_BASE (es ${REMOTE:0:7}) — el parche calza SOLO sobre la punta 0057-bis"
  exit 1
fi
echo "remoto : $EXPECT_BASE ✓ (punta = 0057-bis aplicado · run #71 VERDE — este parche es la 19ª vertical)"

LOCAL=$(git rev-parse HEAD)
if [ "$LOCAL" != "$REMOTE" ]; then
  echo "✗ local ($LOCAL) ≠ remoto ($REMOTE) — primero: git pull"
  exit 1
fi
echo "local  : en punta ✓"

if [ -n "$(git diff --cached)" ] || [ -n "$(git status --porcelain --untracked-files=no | grep -v "^??")" ]; then
  DIRTY=$(git status --porcelain --untracked-files=no | grep -cv "^??" || true)
  echo "✗ árbol con cambios sin commit — commiteá o stash antes"
  exit 1
fi
echo "índice vacío ✓ · sin colisión ✓"

# colisiones: los 6 archivos del parche NO deben existir/no estar migrados
for f in \
  "$BACKEND/src/club_mcp/db/orm/repositories/ml_intelligence_repo.py" \
  "$BACKEND/src/club_mcp/db/orm/ml_intelligence_orm.py" \
  "$BACKEND/alembic/versions/0021_ml_intelligence.py" \
  "$BACKEND/tests/unit/persistence/test_ml_intelligence_persistence.py"; do
  [ -f "$f" ] && { echo "✗ ya existe $f — ¿0058 ya aplicado?"; exit 1; }
done
echo "sin colisión ✓ ($(git status --porcelain | grep -c '^??' || true) sucio(s) FUERA del parche)"

GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"

# anclas por LÍNEA EXACTA (lección decimoctava-bis: nunca por símbolo):
# negativa — la línea del swap SOLO existe tras aplicar el 0058.
grep -q 'return _MLIntelRepoORM(_persist_engine)' "$BACKEND/src/club_mcp/bootstrap.py" \
  && { echo "✗ el swap ya está aplicado (return _MLIntelRepoORM) — ¿0058 ya aplicado?"; exit 1; }
# positiva — la punta ES 75f651d: el swap 18º presente.
grep -q 'return _DocIntelRepoORM(' "$BACKEND/src/club_mcp/bootstrap.py" \
  || { echo "✗ bootstrap sin el swap del 18º repo — la base no es 75f651d"; exit 1; }
grep -q 'rag_stats = self.rag_service_ready' "$BACKEND/src/club_mcp/db/orm/repositories/document_intelligence_repo.py" \
  || { echo "✗ sin el fix 0057-bis — la base no es 75f651d"; exit 1; }
grep -q 'ignore:Pandas4Warning:UserWarning' "$BACKEND/pyproject.toml" \
  && { echo "✗ el olar prophet ya está — ¿0058 ya aplicado?"; exit 1; }
echo "anclas : swap 19º ausente ✓ · swap 18º presente ✓ · fix 0057-bis presente ✓ · olar ausente ✓ (base correcta)"

# ── PASO 1 · git am + push ──
echo ""
echo "── PASO 1 · git am (parche 0058) + push ──"
git am "$PATCH"
HEAD_SHA=$(git rev-parse HEAD)
echo "✓ 0058 aplicado @ ${HEAD_SHA:0:7} · autor $(git log -1 --format='%an <%ae>')"
git push origin audit/p2c3
echo "✓ push ${EXPECT_BASE}..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #72 esperado)"

# ── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──
echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #72 · 5/5 VERDE: consistency 13/13 (v9.30 intacto) · pytest 970→974 (4 nuevos persistencia) · persistencia 124→128 · ruff = baseline (aporte CERO: 17→0) · mypy ≤ baseline · smoke B0"

i=0
while [ $i -lt 20 ]; do
  i=$((i + 1))
  sleep 30
  STATUS=$(gh run list --branch audit/p2c3 --limit 5 --json headSha,status,conclusion,databaseId 2>/dev/null \
    | python3 -c "
import json, sys
sha = '$HEAD_SHA'
for r in json.load(sys.stdin):
    if r['headSha'][:len(sha)] == sha:
        c = r.get('conclusion') or r['status']
        print(f\"{c}|{r['databaseId']}\")
        break
else:
    print('none|0')
")
  S="${STATUS%%|*}"
  RID="${STATUS##*|}"
  echo "$i/20 · run #${RID:-?} · $S"
  if [ "$S" = "completed" ] && [ "$RID" != "0" ]; then
    if [ "$(gh run view "$RID" --json conclusion -q .conclusion)" = "success" ]; then
      echo ""
      echo "✓ CI VERDE — OLA 2.1-DECIMONOVENA CERRADA · Q-PER-01 CERRADO DEL TODO (19/19 verticales · 0 repos in-memory)"
      echo "   LO QUE CIERRA: el repo in-memory de ml_intelligence muere como fuente — Q-PER-01 (persistencia REAL de los 19 repos) CUMPLIDO"
      echo "   https://github.com/AnSoMo28/MCPBoardofDirectors/actions/runs/$RID"
      exit 0
    else
      echo "✗ CI ROJO — run $RID (revisá el log: gh run view $RID --log-failed)"
      exit 1
    fi
  fi
done
echo "✗ timeout 10 min sin conclusión — miralo vos: gh run list --branch audit/p2c3 --limit 3"
exit 1
