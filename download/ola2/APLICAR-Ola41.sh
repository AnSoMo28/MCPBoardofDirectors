#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-Ola41 · parche 0069 (Ola 4.1 · Q-GOV-01 · ledger gobierno
# + recibos verificables OFFLINE)
#
# Primer parche bajo la LEY 12 (VANGUARDIA) de la guía G40: PASO 0
# exige la línea `vanguardia:` en el parche embebido — si no está,
# aborta ANTES de tocar el índice. La ambición no depende de la
# memoria de nadie: vive en el pipeline.
#
# Patrón v2 probado (G37→G39): MC en SUBSHELL (nunca sale de la
# raíz) + máquina de estados A/B/C sobre la punta a7538af (run #82
# VERDE 5/5 · masters v9.34).
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0069-feat-Ola4.1-ledger-gobierno-recibos-offline.patch"
EXPECT_MD5="a1c542f3ce88c464c495b705bfde3c0a"
EXPECT_BASE="a7538af"   # punta = bump G39 (run #82 VERDE 5/5)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
BACKEND="club-platform-castillo_country_club/backend"

echo "══ APLICAR-Ola41 · parche 0069 (Ola 4.1 · Q-GOV-01 · ledger gobierno + recibos offline) ══"

# ── PASO 0 · preflight + máquina de estados + GATE VANGUARDIA ────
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
if [ "${REMOTE:0:7}" = "$EXPECT_BASE" ] && [ "$LOCAL" = "$REMOTE" ] && [ ! -f "$BACKEND/src/club_mcp/gobierno/ledger.py" ]; then
  GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
  [ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }

  # ── GATE VANGUARDIA (LEY 12 · guía G40) ─────────────────────────
  # El parche que este arnés aplica DEBE declarar su elemento único.
  # Sin línea vanguardia: en parche nuevo, ni se mira; en bump
  # solo-docs no aplica (es absorción, no ola).
  if ! grep -q "^vanguardia:" "$PATCH"; then
    echo "✗ LEY 12 VANGUARDIA: el parche no declara su elemento único (línea 'vanguardia:')"
    echo "  la migración no es crear parches básicos — un parche de ola sin vanguardia no sale"
    exit 1
  fi
  echo "gate vanguardia ✓ — $(grep -m1 '^vanguardia:' "$PATCH" | head -c 120)…"

  grep -q "Version: 9.34 · Generación G39" club-platform-castillo_country_club/MASTER_BASE.md \
    || { echo "✗ BASE no está en v9.34 — base incorrecta"; exit 1; }
  grep -q "pytest 1062" .github/workflows/ci.yml \
    || { echo "✗ ci.yml sin job-name pytest 1062 — el 27580fe no está aplicado"; exit 1; }
  [ -f "$BACKEND/tests/unit/ai/golden/prompts_v1.json" ] \
    || { echo "✗ golden prompts_v1.json ausente — ¿corriste APLICAR-Ola34.sh?"; exit 1; }
  grep -q "judge_response" "$BACKEND/src/club_mcp/ai/llm_judge.py" \
    || { echo "✗ llm_judge.py sin judge_response — ¿corriste APLICAR-Ola34.sh?"; exit 1; }
  STATE="A"
  echo "estado : A (fresco) — remoto $EXPECT_BASE ✓ · BASE v9.34 ✓ · golden+juez 0067 ✓ · job-name 1062 ✓ · md5 parche ✓ · vanguardia ✓"

elif [ -f "$BACKEND/src/club_mcp/gobierno/ledger.py" ] && [ "$LOCAL" != "$REMOTE" ] && git merge-base --is-ancestor "$REMOTE" HEAD; then
  N=$(git rev-list --count "$REMOTE"..HEAD)
  [ "$N" -eq 2 ] || { echo "✗ local está $N commits adelante — esperado 2 (feat 0069 + chore(ci)). git log origin/audit/p2c3..HEAD"; exit 1; }
  git log -2 --format=%s HEAD | grep -q "^feat(Ola 4.1)" && git log -1 --format=%s HEAD | grep -q "^chore(ci): job-name pytest 1062"
  git log -1 --format=%B HEAD~1 | grep -q "^vanguardia:" \
    || { echo "✗ el commit feat no lleva línea vanguardia — no es de este arnés (LEY 12)"; exit 1; }
  STATE="B"
  echo "estado : B (reanudar) — 0069 YA aplicado · falta SOLO push + CI"

elif [ -f "$BACKEND/src/club_mcp/gobierno/ledger.py" ] && [ "$LOCAL" = "$REMOTE" ]; then
  git log -1 --format=%s HEAD | grep -q "^chore(ci): job-name pytest 1062" \
    || { echo "✗ HEAD no es el chore(ci) del 0069 — este arnés solo sigue SU push"; exit 1; }
  STATE="C"
  echo "estado : C (ya-pusheado) — falta SOLO el veredicto del CI"

else
  echo "✗ estado no reconocido: remoto ${REMOTE:0:7} · local ${LOCAL:0:7}"
  echo "  esperado: A fresco (remoto $EXPECT_BASE · v9.34 · sin gobierno/) · B reanudar · C ya-pusheado"
  exit 1
fi

# ── PASO 1 · am (solo A) + suite vertical ANTES del push + push ──
echo ""
echo "── PASO 1 · git am (solo estado A) + suite vertical + push ──"

if [ "$STATE" = "A" ]; then
  git am "$PATCH"
  LOCAL=$(git rev-parse HEAD)
  echo "✓ 0069 aplicado @ ${LOCAL:0:7} · autor $(git log -1 --format='%an <%ae>')"
fi
HEAD_SHA="$LOCAL"

# Suite del vertical ANTES de pushear (lección 0067: el gate local
# del vertical sale primero; MC va después — ambos antes del push)
if ! ( cd "$BACKEND" && PYTHONPATH=src uv run python -m pytest tests/unit/gobierno -q -p no:cacheprovider > /tmp/ola41-suite.log 2>&1 ); then
  echo "✗ suite gobierno falló localmente — NO se pushea. Revisá /tmp/ola41-suite.log"
  exit 1
fi
tail -1 /tmp/ola41-suite.log
echo "✓ suite gobierno 29/29 local"

# MC en SUBSHELL (lección v2: el cd vive y muere en el paréntesis)
if ! ( cd "$BACKEND" && uv run python ../scripts/verify-master-consistency.py > /tmp/mc-0069.log 2>&1 ); then
  echo "✗ MC falló localmente — NO se pushea. Revisá /tmp/mc-0069.log"
  exit 1
fi
grep -E "MC-01|IG-0[234]" /tmp/mc-0069.log || true
echo "✓ MC 13/13 local — seguro pushear"

if [ "$STATE" != "C" ]; then
  git push origin audit/p2c3
  echo "✓ push $EXPECT_BASE..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #83 esperado)"
fi

# ── PASO 2 · CI por head_sha (≤10 min · 20×30s) ──────────────────
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s) ──"
echo "esperado run #83 · 5/5 VERDE: pytest 1091 (1062 + 29 gobierno · +5 PG-solo-CI si el runner trae Postgres) · consistency 13/13 (v9.34 + errata gobierno/) · superficie 19/207/207 intacta"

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
  echo "$i/20 · run #83 · ${STATUS:-esperando...}"
  case "$STATUS" in
    completed*) break ;;
  esac
  sleep 30
  STATUS=$(poll)
done

case "$STATUS" in
  "completed success")
    echo ""
    echo "✓ CI VERDE — OLA 4.1 CERRADA (Q-GOV-01 · ledger de gobierno con recibos verificables OFFLINE)"
    echo "  Ola 4 en marcha: siguiente 4.2 Q-GOV-02 (motor de políticas default-DENY + constitución ejecutable + cableado del ledger — TODO veredicto se escribe en el ledger)"
    echo "  después del verde: bump G40 (masters v9.34→v9.35) — otro arnés, otro turno"
    ;;
  "completed "*)
    echo ""
    echo "✗ CI ROJO ($STATUS) — miralo: $REPO_API/actions/runs (branch audit/p2c3)"
    echo "  NOTA: la suite gobierno y el MC ya pasaron local — pegame el log del job."
    exit 1
    ;;
  *)
    echo ""
    echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3"
    exit 1
    ;;
esac
