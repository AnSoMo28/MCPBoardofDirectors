#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-3.3-PROMPTS.sh · v2 (errata) · parche 0064 (Ola 3.3)
# Registry versionado de prompts — cierre de Q-LLM-03
#
# ERRATA v2 (post-run en MINGW64): la v1 volvía del MC local con
# `cd ../../..` — UN nivel de más (desde backend son 2, patrón G37).
# El push corría desde ~/Documents → "fatal: not a git repository".
# El git am y el MC 13/13 NO fallaron: el estado intermedio (parche
# aplicado · push pendiente) es RECUPERABLE — la v2 lo detecta y
# reanuda. NADA que deshacer, NUNCA re-am.
# ════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0064-feat-Ola3.3-vertical-prompt-registry-versionado.patch"
EXPECT_MD5="f5c6c7f879ccf5518a66fd5845fa2cd3"
EXPECT_BASE="9cdc841"   # punta = bump G37 (masters v9.32 · run #77 VERDE)
REPO_API="https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
BACKEND="club-platform-castillo_country_club/backend"
REGISTRY="$BACKEND/src/club_mcp/ai/prompt_registry.py"
PROMPTS="$BACKEND/src/club_mcp/ai/prompts.py"

echo "══ APLICAR-VERTICAL-3.3 · v2 (errata) · parche 0064 (Ola 3.3 · prompts versionados) ══"

# ── PASO 0 · preflight + máquina de estados (re-ejecutable) ──────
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
if [ "${REMOTE:0:7}" = "$EXPECT_BASE" ] && [ "$LOCAL" = "$REMOTE" ] && [ ! -f "$REGISTRY" ]; then
  # Estado A — fresco: base correcta, parche sin aplicar (camino original).
  # Anclas por LÍNEA EXACTA verificadas contra el árbol 9cdc841 (lección
  # G37-errata: el ancla se escribe CONTRA el árbol, no de memoria):
  grep -q "Version: 9.32 · Generación G37" club-platform-castillo_country_club/MASTER_BASE.md \
    || { echo "✗ BASE no está en v9.32 — base incorrecta"; exit 1; }
  [ -f "$PROMPTS" ] || { echo "✗ ai/prompts.py ausente — base incorrecta"; exit 1; }
  grep -q 'RAG_SYSTEM_PROMPT = """' "$BACKEND/src/club_mcp/rag/rag_service.py" \
    || { echo "✗ el duplicado RAG no está — árbol inesperado"; exit 1; }
  GOT_MD5=$(md5sum "$PATCH" | awk '{print $1}')
  [ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza ($GOT_MD5) — re-descargá"; exit 1; }
  STATE="A"
  echo "estado : A (fresco) — remoto $EXPECT_BASE ✓ · BASE v9.32 ✓ · registry ausente ✓ · RAG duplicado presente ✓ · md5 parche ✓"

elif [ -f "$REGISTRY" ] && [ "$LOCAL" != "$REMOTE" ] && git merge-base --is-ancestor "$REMOTE" HEAD; then
  # Estado B — reanudar: el am YA corrió (la v1 murió en el push)
  N=$(git rev-list --count "$REMOTE"..HEAD)
  [ "$N" -eq 1 ] || { echo "✗ local está $N commits adelante del remoto — esperado 1 (solo el 0064). Revisá git log origin/audit/p2c3..HEAD"; exit 1; }
  git diff --name-only "$REMOTE"..HEAD | grep -q "ai/prompt_registry.py" \
    || { echo "✗ el commit adelante no toca prompt_registry.py — no es el 0064"; exit 1; }
  STATE="B"
  echo "estado : B (reanudar) — 0064 YA aplicado @ ${LOCAL:0:7} (am ✓ · MC 13/13 ya pasó en la v1) · falta SOLO push + CI"

elif [ -f "$REGISTRY" ] && [ "$LOCAL" = "$REMOTE" ] && [ "${REMOTE:0:7}" != "$EXPECT_BASE" ]; then
  # Estado C — ya-pusheado: falta el veredicto del CI
  git log -1 --format=%s HEAD | grep -q "feat(Ola 3.3)" \
    || { echo "✗ HEAD no es el vertical 0064 — este arnés solo sigue SU push"; exit 1; }
  STATE="C"
  echo "estado : C (ya-pusheado) — remoto == local @ ${REMOTE:0:7} · falta SOLO el veredicto del CI"

else
  echo "✗ estado no reconocido: remoto ${REMOTE:0:7} · local ${LOCAL:0:7} · registry $([ -f "$REGISTRY" ] && echo presente || echo ausente)"
  echo "  esperado: A fresco (remoto $EXPECT_BASE · sin aplicar) · B reanudar (aplicado sin push) · C ya-pusheado"
  exit 1
fi

# ── PASO 1 · am (solo A) + MC local + push (A y B) ───────────────
echo ""
echo "── PASO 1 · git am (solo estado A) + MC local + push ──"

if [ "$STATE" = "A" ]; then
  git am "$PATCH"
  LOCAL=$(git rev-parse HEAD)
  echo "✓ 0064 aplicado @ ${LOCAL:0:7} · autor $(git log -1 --format='%an <%ae>')"
fi
HEAD_SHA="$LOCAL"

# verificación LOCAL antes del push (lección G36.1) — en SUBSHELL:
# el cd vive y muere dentro del paréntesis, el shell del script NUNCA
# sale de la raíz del repo (la errata de la v1, exactamente):
if ! ( cd "$BACKEND" && uv run python ../scripts/verify-master-consistency.py > /tmp/mc-0064.log 2>&1 ); then
  echo "✗ MC falló localmente — NO se pushea. Revisá /tmp/mc-0064.log"
  exit 1
fi
grep -E "IG-0[234]" /tmp/mc-0064.log || true
echo "✓ MC 13/13 local — seguro pushear"

if [ "$STATE" != "C" ]; then
  git push origin audit/p2c3
  echo "✓ push $EXPECT_BASE..${HEAD_SHA:0:7} audit/p2c3 -> audit/p2c3 (run #78 esperado)"
fi

# ── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s) ──
echo ""
echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #78 · 5/5 VERDE: consistency 13/13 + frontend + security + backend (pytest 990 CI = 983 local + 7 PG · persistencia 135 CI · ruff 1186 ≤ 1282 · mypy 721 ≤ 733)"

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
  echo "$i/20 · run #78 · ${STATUS:-esperando...}"
  case "$STATUS" in
    completed*) break ;;
  esac
  sleep 30
  STATUS=$(poll)
done

case "$STATUS" in
  "completed success")
    echo ""
    echo "✓ CI VERDE — VERTICAL Ola 3.3 CERRADO (Q-LLM-03 cerrado)"
    echo "  39 PromptSpec · render validado · dedupe RAG · ADR-0008 · suite 9"
    echo "  $REPO_API/actions/runs (branch audit/p2c3 · run #78)"
    ;;
  "completed "*)
    echo ""
    echo "✗ CI ROJO ($STATUS) — miralo: $REPO_API/actions/runs (branch audit/p2c3)"
    echo "  fix-forward sobre la punta (lección §8): parche bis + arnés, NUNCA force-push"
    exit 1
    ;;
  *)
    echo ""
    echo "✗ timeout 10 min sin conclusión — miralo vos: curl $REPO_API/actions/runs?branch=audit/p2c3"
    exit 1
    ;;
esac
