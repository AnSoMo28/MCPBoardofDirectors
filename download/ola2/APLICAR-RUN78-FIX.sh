#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-RUN78-FIX.sh · parche 0065 (Ola 3.3 · fix run #78)
# instrument_engine por identidad (WeakSet) — heisenbug del guard id()
#
# Patrón v2 (errata): MC local en SUBSHELL (nunca sale de la raíz) +
# máquina de estados re-ejecutable A/B/C sobre la punta 3d6f010.
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0065-fix-Ola3.3-run78-otel-weakset.patch"
EXPECT_MD5="8e60c3e6a04d2a27d5dd8ec38b97bd1b"
EXPECT_BASE="3d6f010"   # punta = vertical 0064 (run #78 ROJO — este parche lo cierra)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
BACKEND="club-platform-castillo_country_club/backend"
SESSION="$BACKEND/src/club_mcp/db/orm/session.py"

echo "══ APLICAR-RUN78-FIX · parche 0065 (Ola 3.3 · fix run #78) ══"

# ── PASO 0 · preflight + máquina de estados ──────────────────────
echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"

REMOTE=$(git ls-remote origin audit/p2c3 | awk '{print $1}')
LOCAL=$(git rev-parse HEAD)

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "✗ árbol con cambios sin commit — commiteá o stash antes"
  exit 1
fi
echo "índice vacío ✓"

STATE=""
if [ "${REMOTE:0:7}" = "$EXPECT_BASE" ] && [ "$LOCAL" = "$REMOTE" ] && grep -q "_INSTRUMENTED: set\[int\] = set()" "$SESSION"; then
  GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
  [ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
  STATE="A"
  echo "estado : A (fresco) — remoto $EXPECT_BASE ✓ · guard id() presente (base correcta) ✓ · md5 parche ✓"

elif grep -q "WeakSet\[AsyncEngine\]" "$SESSION" && [ "$LOCAL" != "$REMOTE" ] && git merge-base --is-ancestor "$REMOTE" HEAD; then
  N=$(git rev-list --count "$REMOTE"..HEAD)
  [ "$N" -eq 1 ] || { echo "✗ local está $N commits adelante — esperado 1 (solo el 0065). git log origin/audit/p2c3..HEAD"; exit 1; }
  git diff --name-only "$REMOTE"..HEAD | grep -q "db/orm/session.py" \
    || { echo "✗ el commit adelante no toca session.py — no es el 0065"; exit 1; }
  STATE="B"
  echo "estado : B (reanudar) — 0065 YA aplicado @ ${LOCAL:0:7} · falta SOLO push + CI"

elif grep -q "WeakSet\[AsyncEngine\]" "$SESSION" && [ "$LOCAL" = "$REMOTE" ]; then
  git log -1 --format=%s HEAD | grep -q "run #78" \
    || { echo "✗ HEAD no es el fix del run #78 — este arnés solo sigue SU push"; exit 1; }
  STATE="C"
  echo "estado : C (ya-pusheado) — falta SOLO el veredicto del CI"

else
  echo "✗ estado no reconocido: remoto ${REMOTE:0:7} · local ${LOCAL:0:7}"
  echo "  esperado: A fresco (remoto $EXPECT_BASE · guard id()) · B reanudar · C ya-pusheado"
  exit 1
fi

# ── PASO 1 · am (solo A) + MC local + push ───────────────────────
echo ""
echo "── PASO 1 · git am (solo estado A) + MC local + push ──"

if [ "$STATE" = "A" ]; then
  git am "$PATCH"
  LOCAL=$(git rev-parse HEAD)
  echo "✓ 0065 aplicado @ ${LOCAL:0:7} · autor $(git log -1 --format='%an <%ae>')"
fi
HEAD_SHA="$LOCAL"

# MC en SUBSHELL (lección v2: el cd vive y muere en el paréntesis)
if ! ( cd "$BACKEND" && uv run python ../scripts/verify-master-consistency.py > /tmp/mc-0065.log 2>&1 ); then
  echo "✗ MC falló localmente — NO se pushea. Revisá /tmp/mc-0065.log"
  exit 1
fi
grep -E "IG-0[234]" /tmp/mc-0065.log || true
echo "✓ MC 13/13 local — seguro pushear"

if [ "$STATE" != "C" ]; then
  git push origin audit/p2c3
  echo "✓ push $EXPECT_BASE..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #79 esperado)"
fi

# ── PASO 2 · CI por head_sha (≤10 min · 20×30s) ──────────────────
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s) ──"
echo "esperado run #79 · 5/5 VERDE: consistency + frontend + security + backend (pytest 990 · persistencia 135 — el fix muere la secuencia que cazó el original · ruff ≤ 1282 · mypy ≤ 733)"

poll() {
  curl -sS "$REPO_API/actions/runs?branch=audit/p2c3&per_page=5" 2>/dev/null \
    | python3 -c "
import json, sys
try:
    runs = json.load(sys.stdin).get('workflow_runs', [])
except Exception:
    sys.exit(0)
for r in runs:
    if r['head_sha'].startswith('${HEAD_SHA:0:7}'):
        print(r['status'], r.get('conclusion') or '')
        break
"
}

sleep 30
STATUS=$(poll)
for i in $(seq 1 20); do
  echo "$i/20 · run #79 · ${STATUS:-esperando...}"
  case "$STATUS" in
    completed*) break ;;
  esac
  sleep 30
  STATUS=$(poll)
done

case "$STATUS" in
  "completed success")
    echo ""
    echo "✓ CI VERDE — RUN #78 CERRADO (fix-forward) · Ola 3.3 CERRADA (Q-LLM-03)"
    echo "  siguiente: bump G38 (masters v9.32→v9.33 · absorbe 0064+0065)"
    ;;
  "completed "*)
    echo ""
    echo "✗ CI ROJO ($STATUS) — miralo: $REPO_API/actions/runs (branch audit/p2c3)"
    echo "  NOTA: si vuelve a fallar persistence con db.statements=0, es OTRO"
    echo "  heisenbug de allocations — pegame el output y sigo la caza."
    exit 1
    ;;
  *)
    echo ""
    echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3"
    exit 1
    ;;
esac
