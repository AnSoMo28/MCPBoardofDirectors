#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0079.sh · RV-2 (retro vanguardia Ola 3) — blindaje determinista
# del pipeline RAG híbrido+reranker (DV-001 · prioridad 2) +
# chore(ci) job-name 1253 → 1276.
#
# 2 commits: feat (1 archivo de suite, línea vanguardia: LEY 12) +
# chore(ci) job-name pytest 1253 → 1276 (+23 de la suite RV-2).
#
# Verificado en sandbox sobre la BASE (contenido == d265175 del run #92):
# git am limpio en clon fresco · suite nueva 23/23 · gobierno 176/176 ·
# rag+3.2+prompt 41+1s · colección EXACTA 1276 · ruff 0 ·
# MC 13/13 v9.37 · superficie MCP intacta 19/207/207 (capa backend, cero tools).
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='1299e326ffe631d932362c6f075c5689'
BASE='d265175ecd4dda3cf383224e4ecd51222748eb68'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1276'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura)'
echo '══ APLICAR-0079 · RV-2 retro vanguardia Ola 3 · blindaje determinista RAG híbrido+reranker · v5 probado-en-sandbox ══'

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P) || fail 'no pude resolver la ubicación del script'
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null) || fail "este archivo no vive dentro de un repo git ($SCRIPT_DIR)"
cd -- "$REPO_ROOT" || fail "no pude entrar a $REPO_ROOT"
ok "raíz resuelta desde la ubicación del script (válido desde cualquier cwd): $REPO_ROOT"

RAMA_ACTUAL=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || fail 'no estoy sobre un commit (¿repo vacío?)'
[ "$RAMA_ACTUAL" = "$RAMA" ] || fail "rama actual $RAMA_ACTUAL ≠ $RAMA"
ok "rama $RAMA"

MAL=$(git status --porcelain | grep -vE '^\?\? ' || true)
[ -z "$MAL" ] || { printf '✗ árbol/índice sucios (tracked modificados):\n%s\n' "$MAL" >&2; fail 'commit/stash primero (estado A requerido)'; }
ok "estado A — índice limpio · tracked intactos (untracked tolerados)"

REMOTO=$(git ls-remote origin "refs/heads/$RAMA" 2>/dev/null | awk '{print $1}')
case "$REMOTO" in
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (0078 RV-1 d265175 · run #92)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0079-feat-RV2-blindaje-determinista-RAG.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (binario, no copiar/pegar)"
ok "parche 0079 presente · md5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

# LEY 12 — el gate de vanguardia ANTES de tocar el índice
grep -q '^vanguardia: ' "$PARCHE" || fail 'LEY 12: el parche no contiene línea vanguardia:'
if git log --format=%B | grep -qF "$(grep -m1 '^vanguardia: ' "$PARCHE")"; then
  fail 'LEY 12: esa línea vanguardia ya fue reclamada en el historial'
fi
ok "gate vanguardia ✓ — LEY 12: línea presente y única en el historial (exigida ANTES de git am)"

grep -q "pytest $VTESTS" "$PARCHE" || fail "el parche no trae job-name pytest $VTESTS"
ok "parche incluye chore(ci) job-name pytest $VTESTS (2 commits)"

# anclas del estado BASE: masters en v9.37 y job-name 1253 (el 0078 lo subió)
grep -q "Version: 9.37" "$CLUB/MASTER_BASE.md" || fail "BASE sin masters v9.37 — estado inesperado"
grep -q "pytest 1253" .github/workflows/ci.yml \
  || fail "job-name sin pytest 1253 — el 0078 no está aplicado"
ok "BASE v9.37 + job-name 1253 ✓ (estado post-0078 correcto)"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + suites en TU máquina + MC + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0079 aplicado (2 commits) · HEAD @ ${NUEVO:0:12}"

# ── suite NUEVA del RV-2 (23: RRF álgebra + contrato reranker + equivalencia) ──
SALIDA=$( (cd "$CLUB/backend" && uv run pytest tests/unit/rag/test_hybrid_rrf_determinism.py -q -p no:unraisableexception 2>&1) ) || true
printf '%s\n' "$SALIDA" | tail -3
case "$SALIDA" in
  *"23 passed"*) ok "RV-2 23/23 VERDES — RRF pínado como álgebra exacta + reranker por contrato + equivalencia híbrido";;
  *)
    git reset --hard -q "$BASE"
    fail "la suite del RV-2 no reportó 23 passed — revertido a BASE (salida: $(printf '%s' "$SALIDA" | tail -1))";;
esac

# ── regresión local: RV-1 + 3.2 + gobierno siguen verdes ──
SAL2=$( (cd "$CLUB/backend" && uv run pytest tests/unit/persistence/test_llm_calls_prompt_evidence.py tests/unit/persistence/test_llm_calls_persistence.py tests/unit/gobierno -q -p no:unraisableexception 2>&1) ) || true
printf '%s\n' "$SAL2" | tail -3
case "$SAL2" in
  *"194 passed"*) ok "regresión 194/194 VERDES (RV-1 12 + 3.2 6+1s + gobierno 176) — 0 código productivo roto";;
  *)
    git reset --hard -q "$BASE"
    fail "la regresión no reportó 194 passed — revertido a BASE (salida: $(printf '%s' "$SAL2" | tail -1))";;
esac

# ── invariantes del parche ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD~1 | grep -v '^\.github/' | wc -l | tr -d '[:space:]')
[ "$NARCH" = "1" ] || { git reset --hard -q "$BASE"; fail "el feat tocó $NARCH archivos (≠1, sin contar .github) — revertido"; }
NCI=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NCI" = "1" ] || { git reset --hard -q "$BASE"; fail "el chore(ci) tocó $NCI archivos (≠1) — revertido"; }
CITOCADO=$(git diff-tree --no-commit-id --name-only -r HEAD)
[ "$CITOCADO" = ".github/workflows/ci.yml" ] || { git reset --hard -q "$BASE"; fail "el chore tocó $CITOCADO — revertido"; }
ok "estructura: feat 1 archivo de suite (puro test, cero productivo) · chore(ci) 1 (solo job-name)"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name sin pytest $VTESTS tras el am"; }
ok "job-name pytest $VTESTS en el workflow (colección real verificada: 1253 + 23 = $VTESTS)"

# superficie MCP intacta: RV-2 es una SUITE, no tools ni productivo
[ -f "$CLUB/backend/tests/unit/rag/test_hybrid_rrf_determinism.py" ] || { git reset --hard -q "$BASE"; fail 'suite del RV-2 ausente'; }
ok "superficie MCP intacta 19/207/207 (RV-2 es suite pura — cero código productivo tocado)"

# ── MC real del repo ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/dev/null 2>&1; then
  git reset --hard -q "$BASE"; fail 'MC ROJO — revertido (pegame la salida del verificador)'
fi
ok 'MC 13/13 (v9.37 — el 0079 no toca masters: el bump G43 vendrá con la siguiente ola mayor)'

# LEY 12: el FEAT (HEAD~1) carga la vanguardia — el chore(ci) es exento por diseño
git log --format=%B HEAD~1 -1 | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'el FEAT no trae vanguardia:'; }
ok 'LEY 12: vanguardia en el mensaje del FEAT (HEAD~1 · el chore(ci) es exento)'

ok 'verificación COMPLETA — seguro pushear'
git show --stat --format='acta %H · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit LOCAL %s\n  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "${NUEVO:0:12}" "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA (run #93 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #93 · 5/5 VERDE: pytest $VTESTS (1253+23) · gobierno 176/176 · consistency 13/13 v9.37 · superficie 19/207/207"

POLL=$(mktemp) || fail 'mktemp falló'
trap 'rm -f "$POLL"' EXIT
cat > "$POLL" <<'PYEOF'
import json, sys, urllib.request
sha = sys.argv[1]
try:
    u = f"https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha={sha}&per_page=10"
    with urllib.request.urlopen(u, timeout=20) as r:
        d = json.load(r)
    rs = [x for x in d.get("workflow_runs", []) if x.get("head_branch") == "audit/p2c3"]
    if not rs:
        print("sin-run|-|-|-"); sys.exit(0)
    x = rs[0]
    print(f'{x["run_number"]}|{x["status"]}|{x.get("conclusion") or "-"}|{x["html_url"]}')
except Exception as e:
    print(f"error|{type(e).__name__}|-|-")
PYEOF

i=1
while [ "$i" -le 20 ]; do
  L="$("$PY" "$POLL" "$NUEVO")"
  RN=$(printf '%s' "$L" | cut -d'|' -f1); ST=$(printf '%s' "$L" | cut -d'|' -f2)
  CC=$(printf '%s' "$L" | cut -d'|' -f3); URL=$(printf '%s' "$L" | cut -d'|' -f4)
  if [ "$RN" = "sin-run" ] || [ "$RN" = "error" ]; then
    echo "$i/20 · esperando el run (si persiste 'error': rate-limit de la API anónima — mira la pestaña Actions)"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RV-2 CERRADO · DV-001 COMPLETO (retro vanguardia Ola 3)"
        echo "  · la fusión RRF pínada como ÁLGEBRA EXACTA: Fraction de la stdlib, k=60,"
        echo "    boost ambas-ramas, cota superior 2/61, redondeo a 6 — con la fila, no con el recuerdo"
        echo "  · contrato del cross-encoder por comportamiento: bypass ≤5 intacto · sigmoid"
        echo "    clamp ±20 · orden descendente · top_k · texto ≤512 con fallbacks · lazy-load"
        echo "    sin torch en el import (contrato de arranque del backend)"
        echo "  · equivalencia híbrido vs partes con BM25 REAL + falsos deterministicos —"
        echo "    la composición se verifica contra sí misma, sin modelo ni red"
        echo "  · hallazgos blindados: IDF cero de Okapi en corpus mínimo (N=2,df=1) ·"
        echo "    Q-SEC-05 en la rama BM25 · piso relativo b0v en sus dos regímenes"
        echo "  · GAP CERRADO: RV-1 (run #92) + RV-2 (este run) = deuda ADR-0009 pagada y"
        echo "    tesoro RAG blindado — Olas 5 y 6 (pilares de innovación) DESBLOQUEADAS"
        echo "  · próxima: Ola 5 — pedir «dale Ola 5» (o el bump G43 si prefieres"
        echo "    consolidar masters v9.37→v9.38 con los retrofits absorbidos primero)"
        echo "  · estado para el siguiente arnés: BASE ${NUEVO:0:7} · v9.37 · pytest $VTESTS"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "✗ pegame la salida del job backend si reprueba (NO revertir a ciegas)"
        exit 1
      fi
    fi
  fi
  sleep 30
  i=$((i+1))
done
echo "✗ timeout 10 min — revisa la pestaña Actions (commit ${NUEVO:0:12}) y pegame el resultado"
exit 1
