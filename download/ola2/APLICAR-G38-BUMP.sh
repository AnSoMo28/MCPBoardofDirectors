#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-G38-BUMP · parche 0066 (masters v9.33 · Ola 3.3 absorbida)
#
# Absorbe 0064 (vertical prompt_registry @ 3d6f010) + 0065 (fix run
# #78 WeakSet @ 7c6044f). Patrón v2: MC en SUBSHELL (nunca sale de
# la raíz) + máquina de estados A/B/C sobre la punta 7c6044f.
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0066-chore-G38-masters-v9.33-Ola3.3-absorbida.patch"
EXPECT_MD5="2408c1b310c7294cd834c884c395f3ab"
EXPECT_BASE="7c6044f"   # punta = fix run #78 (run #79 VERDE 5/5)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
BACKEND="club-platform-castillo_country_club/backend"

echo "══ APLICAR-G38-BUMP · parche 0066 (masters v9.32 → v9.33 · Ola 3.3 absorbida) ══"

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
if [ "${REMOTE:0:7}" = "$EXPECT_BASE" ] && [ "$LOCAL" = "$REMOTE" ] && ! grep -q "Version: 9.33" club-platform-castillo_country_club/MASTER_BASE.md; then
  GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
  [ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
  grep -q "Version: 9.32 · Generación G37" club-platform-castillo_country_club/MASTER_BASE.md \
    || { echo "✗ BASE no está en v9.32 — base incorrecta"; exit 1; }
  # ancla de evidencia real del fix 0065 en el árbol (no del parche):
  grep -q "WeakSet\[AsyncEngine\]" club-platform-castillo_country_club/backend/src/club_mcp/db/orm/session.py \
    || { echo "✗ session.py sin el guard WeakSet — ¿corriste APLICAR-RUN78-FIX.sh?"; exit 1; }
  STATE="A"
  echo "estado : A (fresco) — remoto $EXPECT_BASE ✓ · BASE v9.32 ✓ · WeakSet 0065 ✓ · md5 parche ✓"

elif grep -q "Version: 9.33 · Generación G38" club-platform-castillo_country_club/MASTER_BASE.md && [ "$LOCAL" != "$REMOTE" ] && git merge-base --is-ancestor "$REMOTE" HEAD; then
  N=$(git rev-list --count "$REMOTE"..HEAD)
  [ "$N" -eq 1 ] || { echo "✗ local está $N commits adelante — esperado 1 (solo el 0066). git log origin/audit/p2c3..HEAD"; exit 1; }
  git log -1 --format=%s HEAD | grep -q "^chore(G38)" \
    || { echo "✗ el commit adelante no es el bump G38 — no es de este arnés"; exit 1; }
  STATE="B"
  echo "estado : B (reanudar) — 0066 YA aplicado @ ${LOCAL:0:7} · falta SOLO push + CI"

elif grep -q "Version: 9.33 · Generación G38" club-platform-castillo_country_club/MASTER_BASE.md && [ "$LOCAL" = "$REMOTE" ]; then
  git log -1 --format=%s HEAD | grep -q "^chore(G38)" \
    || { echo "✗ HEAD no es el bump G38 — este arnés solo sigue SU push"; exit 1; }
  STATE="C"
  echo "estado : C (ya-pusheado) — falta SOLO el veredicto del CI"

else
  echo "✗ estado no reconocido: remoto ${REMOTE:0:7} · local ${LOCAL:0:7}"
  echo "  esperado: A fresco (remoto $EXPECT_BASE · v9.32) · B reanudar · C ya-pusheado"
  exit 1
fi

# ── PASO 1 · am (solo A) + MC local + push ───────────────────────
echo ""
echo "── PASO 1 · git am (solo estado A) + MC local + push ──"

if [ "$STATE" = "A" ]; then
  git am "$PATCH"
  LOCAL=$(git rev-parse HEAD)
  echo "✓ 0066 aplicado @ ${LOCAL:0:7} · autor $(git log -1 --format='%an <%ae>')"
fi
HEAD_SHA="$LOCAL"

# MC en SUBSHELL (lección v2: el cd vive y muere en el paréntesis)
if ! ( cd "$BACKEND" && uv run python ../scripts/verify-master-consistency.py > /tmp/mc-0066.log 2>&1 ); then
  echo "✗ MC falló localmente — NO se pushea. Revisá /tmp/mc-0066.log"
  exit 1
fi
grep -E "MC-01|IG-0[234]" /tmp/mc-0066.log || true
echo "✓ MC 13/13 local — seguro pushear"

if [ "$STATE" != "C" ]; then
  git push origin audit/p2c3
  echo "✓ push $EXPECT_BASE..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #80 esperado)"
fi

# ── PASO 2 · CI por head_sha (≤10 min · 20×30s) ──────────────────
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s) ──"
echo "esperado run #80 · 5/5 VERDE: consistency 13/13 (v9.33 · 3 archivos .md · 0 código — mismas cifras que run #79, solo docs)"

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
  echo "$i/20 · run #80 · ${STATUS:-esperando...}"
  case "$STATUS" in
    completed*) break ;;
  esac
  sleep 30
  STATUS=$(poll)
done

case "$STATUS" in
  "completed success")
    echo ""
    echo "✓ CI VERDE — BUMP G38 CERRADO · masters v9.33 íntegros · Ola 3.3 ABSORBIDA (Q-LLM-03 CERRADO DEL TODO)"
    echo "  siguiente: Ola 3.4 — golden set + LLM-as-judge (Q-LLM-04 · semillas = sha256 del registry)"
    ;;
  "completed "*)
    echo ""
    echo "✗ CI ROJO ($STATUS) — miralo: $REPO_API/actions/runs (branch audit/p2c3)"
    echo "  NOTA: si consistency falla, el MC local ya pasó 13/13 — pegame el log del job."
    exit 1
    ;;
  *)
    echo ""
    echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3"
    exit 1
    ;;
esac
