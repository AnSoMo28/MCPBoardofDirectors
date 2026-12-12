#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-Ola34 · parche 0067 (Ola 3.4 — golden set + LLM-as-judge ·
# Q-LLM-04) sobre la punta 66e73de (G38 · run #80 VERDE).
#
# Patrón v2: MC en SUBSHELL + estados A/B/C + cero heredocs
# (lección del crash MINGW64). Post-verde, el bump G39 es OTRO
# arnés — orden de casa: primero el run #81 VERDE, después masters.
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0067-feat-Ola3.4-golden-judge-Q-LLM-04.patch"
EXPECT_MD5="85d48f61bea452fe15f6dbad3b1f9be0"
EXPECT_BASE="66e73de"   # punta = G38 cerrado (run #80 VERDE)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
BACKEND="club-platform-castillo_country_club/backend"

echo "══ APLICAR-Ola34 · parche 0067 (Ola 3.4 · Q-LLM-04: golden set + LLM-as-judge) ══"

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
if [ "${REMOTE:0:7}" = "$EXPECT_BASE" ] && [ "$LOCAL" = "$REMOTE" ] && [ "${#LOCAL}" -ge 7 ]; then
  GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
  [ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
  grep -q "Version: 9.33 · Generación G38" club-platform-castillo_country_club/MASTER_BASE.md \
    || { echo "✗ BASE no está en v9.33 — base incorrecta"; exit 1; }
  grep -q '"rag": _spec' club-platform-castillo_country_club/backend/src/club_mcp/ai/prompt_registry.py \
    || { echo "✗ prompt_registry sin entrada 'rag' — ¿estás en la rama correcta?"; exit 1; }
  STATE="A"
  echo "estado : A (fresco) — remoto $EXPECT_BASE ✓ · BASE v9.33 ✓ · registry con 'rag' ✓ · md5 parche ✓"

elif grep -q "feat(Ola 3.4): vertical golden set" <(git log -3 --format=%s) && [ "$LOCAL" != "$REMOTE" ] && git merge-base --is-ancestor "$REMOTE" HEAD; then
  N=$(git rev-list --count "$REMOTE"..HEAD)
  [ "$N" -le 2 ] || { echo "✗ local está $N commits adelante — esperado ≤2 (vertical + job-name). git log origin/audit/p2c3..HEAD"; exit 1; }
  STATE="B"
  echo "estado : B (reanudar) — 0067 YA aplicado ($N commit(s)) · falta SOLO push + CI"

elif grep -q "feat(Ola 3.4): vertical golden set" <(git log -3 --format=%s) && [ "$LOCAL" = "$REMOTE" ]; then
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
  echo "✓ 0067 aplicado @ ${LOCAL:0:7} · autor $(git log -1 --format='%an <%ae>')"
fi
HEAD_SHA="$LOCAL"

# MC en SUBSHELL (lección v2: el cd vive y muere en el paréntesis)
if ! ( cd "$BACKEND" && uv run python ../scripts/verify-master-consistency.py > /tmp/mc-0067.log 2>&1 ); then
  echo "✗ MC falló localmente — NO se pushea. Revisá /tmp/mc-0067.log"
  exit 1
fi
grep -E "MC-01|IG-0[12]" /tmp/mc-0067.log || true
echo "✓ MC 13/13 local — seguro pushear"

# Suite nueva ANTES de pushear: el gate del vertical corre en 15s sin deps
if ! ( cd "$BACKEND" && uv run pytest tests/unit/ai/test_llm_judge.py tests/unit/ai/test_golden_prompts.py tests/unit/ai/test_prompt_registry.py -q -p no:unraisableexception > /tmp/suite-0067.log 2>&1 ); then
  echo "✗ la suite del vertical falló localmente — NO se pushea. Revisá /tmp/suite-0067.log"
  exit 1
fi
tail -1 /tmp/suite-0067.log
echo "✓ suite vertical VERDE local — seguro pushear"

if [ "$STATE" != "C" ]; then
  git push origin audit/p2c3
  echo "✓ push $EXPECT_BASE..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #81 esperado)"
fi

# ── PASO 2 · CI por head_sha (≤10 min · 20×30s) ──────────────────
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s) ──"
echo "esperado run #81 · 5/5 VERDE: pytest 1062 (990 + 72 del vertical · 1 integration skipped sin key) · consistency 13/13 (masters siguen v9.33 — el bump G39 va DESPUÉS del verde)"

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
  echo "$i/20 · run #81 · ${STATUS:-esperando...}"
  case "$STATUS" in
    completed*) break ;;
  esac
  sleep 30
  STATUS=$(poll)
done

case "$STATUS" in
  "completed success")
    echo ""
    echo "✓ CI VERDE — OLA 3.4 CERRADA (Q-LLM-04 CERRADO DEL TODO)"
    echo "  registry 41 specs · golden 41 pins + 22 render-hash · juez hard-gate + LLM aditivo"
    echo "  siguiente: pedí el bump G39 (masters v9.34 absorben Ola 3.4) — OTRO arnés, tras el verde"
    ;;
  "completed "*)
    echo ""
    echo "✗ CI ROJO ($STATUS) — miralo: $REPO_API/actions/runs (branch audit/p2c3)"
    echo "  NOTA: MC y suite del vertical ya pasaron localmente — pegame el log del job que falló."
    exit 1
    ;;
  *)
    echo ""
    echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3"
    exit 1
    ;;
esac
