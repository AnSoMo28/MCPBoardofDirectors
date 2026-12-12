#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-G39-BUMP · parche 0068 (masters v9.34 · Ola 3.4 absorbida)
#
# Absorbe 389fbd8 (vertical golden+juez 0067) + 27580fe (job-name
# pytest 1062). Patrón v2: MC en SUBSHELL (nunca sale de la raíz) +
# máquina de estados A/B/C sobre la punta 27580fe (run #81 VERDE).
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0068-chore-G39-masters-v9.34-Ola3.4-absorbida.patch"
EXPECT_MD5="d9df9bb147a5b6a355486574d13a6c1c"
EXPECT_BASE="27580fe"   # punta = job-name CI (run #81 VERDE 5/5)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
BACKEND="club-platform-castillo_country_club/backend"

echo "══ APLICAR-G39-BUMP · parche 0068 (masters v9.33 → v9.34 · Ola 3.4 absorbida) ══"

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
if [ "${REMOTE:0:7}" = "$EXPECT_BASE" ] && [ "$LOCAL" = "$REMOTE" ] && ! grep -q "Version: 9.34" club-platform-castillo_country_club/MASTER_BASE.md; then
  GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
  [ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
  grep -q "Version: 9.33 · Generación G38" club-platform-castillo_country_club/MASTER_BASE.md \
    || { echo "✗ BASE no está en v9.33 — base incorrecta"; exit 1; }
  # anclas de evidencia real del vertical 0067 en el árbol (no del parche):
  grep -q "judge_response" club-platform-castillo_country_club/backend/src/club_mcp/ai/llm_judge.py \
    || { echo "✗ llm_judge.py sin judge_response — ¿corriste APLICAR-Ola34.sh?"; exit 1; }
  [ -f club-platform-castillo_country_club/backend/tests/unit/ai/golden/prompts_v1.json ] \
    || { echo "✗ golden prompts_v1.json ausente — ¿corriste APLICAR-Ola34.sh?"; exit 1; }
  grep -q "pytest 1062" .github/workflows/ci.yml \
    || { echo "✗ ci.yml sin job-name pytest 1062 — el 27580fe no está aplicado"; exit 1; }
  STATE="A"
  echo "estado : A (fresco) — remoto $EXPECT_BASE ✓ · BASE v9.33 ✓ · juez+golden 0067 ✓ · job-name 1062 ✓ · md5 parche ✓"

elif grep -q "Version: 9.34 · Generación G39" club-platform-castillo_country_club/MASTER_BASE.md && [ "$LOCAL" != "$REMOTE" ] && git merge-base --is-ancestor "$REMOTE" HEAD; then
  N=$(git rev-list --count "$REMOTE"..HEAD)
  [ "$N" -eq 1 ] || { echo "✗ local está $N commits adelante — esperado 1 (solo el 0068). git log origin/audit/p2c3..HEAD"; exit 1; }
  git log -1 --format=%s HEAD | grep -q "^chore(G39)" \
    || { echo "✗ el commit adelante no es el bump G39 — no es de este arnés"; exit 1; }
  STATE="B"
  echo "estado : B (reanudar) — 0068 YA aplicado @ ${LOCAL:0:7} · falta SOLO push + CI"

elif grep -q "Version: 9.34 · Generación G39" club-platform-castillo_country_club/MASTER_BASE.md && [ "$LOCAL" = "$REMOTE" ]; then
  git log -1 --format=%s HEAD | grep -q "^chore(G39)" \
    || { echo "✗ HEAD no es el bump G39 — este arnés solo sigue SU push"; exit 1; }
  STATE="C"
  echo "estado : C (ya-pusheado) — falta SOLO el veredicto del CI"

else
  echo "✗ estado no reconocido: remoto ${REMOTE:0:7} · local ${LOCAL:0:7}"
  echo "  esperado: A fresco (remoto $EXPECT_BASE · v9.33) · B reanudar · C ya-pusheado"
  exit 1
fi

# ── PASO 1 · am (solo A) + MC local + push ───────────────────────
echo ""
echo "── PASO 1 · git am (solo estado A) + MC local + push ──"

if [ "$STATE" = "A" ]; then
  git am "$PATCH"
  LOCAL=$(git rev-parse HEAD)
  echo "✓ 0068 aplicado @ ${LOCAL:0:7} · autor $(git log -1 --format='%an <%ae>')"
fi
HEAD_SHA="$LOCAL"

# MC en SUBSHELL (lección v2: el cd vive y muere en el paréntesis)
if ! ( cd "$BACKEND" && uv run python ../scripts/verify-master-consistency.py > /tmp/mc-0068.log 2>&1 ); then
  echo "✗ MC falló localmente — NO se pushea. Revisá /tmp/mc-0068.log"
  exit 1
fi
grep -E "MC-01|IG-0[234]" /tmp/mc-0068.log || true
echo "✓ MC 13/13 local — seguro pushear"

if [ "$STATE" != "C" ]; then
  git push origin audit/p2c3
  echo "✓ push $EXPECT_BASE..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #82 esperado)"
fi

# ── PASO 2 · CI por head_sha (≤10 min · 20×30s) ──────────────────
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s) ──"
echo "esperado run #82 · 5/5 VERDE: consistency 13/13 (v9.34 · 3 archivos .md · 0 código — mismas cifras que run #81, solo docs)"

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
  echo "$i/20 · run #82 · ${STATUS:-esperando...}"
  case "$STATUS" in
    completed*) break ;;
  esac
  sleep 30
  STATUS=$(poll)
done

case "$STATUS" in
  "completed success")
    echo ""
    echo "✓ CI VERDE — BUMP G39 CERRADO · masters v9.34 íntegros · Ola 3.4 ABSORBIDA (Q-LLM-04 CERRADO DEL TODO)"
    echo "  serie LLM-OPS COMPLETA: Q-LLM-01/02/03/04 ✅ — siguiente: Ola 4 (GOBERNANZA backend — Q-GOV-01..04)"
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
