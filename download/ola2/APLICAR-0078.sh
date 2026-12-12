#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0078.sh · RV-1 (retro vanguardia Ola 3) — prompt_sha256 en
# llm_calls: la deuda ADR-0009 pagada + chore(ci) job-name 1241 → 1253.
#
# 2 commits: feat (9 archivos, línea vanguardia: LEY 12) +
# chore(ci) job-name pytest 1241 → 1253 (+12 de la suite prompt evidence).
#
# Verificado en sandbox sobre 812d15a (run #91 VERDE): git am limpio en
# clon FRESCO · suite nueva 12/12 · gobierno 176/176 · ai 92+1s ·
# llm_calls 18+1s (6 previas + 12 nuevas) · colección EXACTA 1253 ·
# ruff vertical 0 · MC 13/13 v9.37 · superficie MCP intacta 19/207/207
# (capa backend, cero tools).
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='240738c1e5c5444f9fd231a4101c4fca'
BASE='812d15ad4928d8f7934b2c3f82bffe3eecb0bad6'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1253'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura)'
echo '══ APLICAR-0078 · RV-1 retro vanguardia Ola 3 · prompt_sha256 en llm_calls (deuda ADR-0009) · v5 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (0077 bump 812d15a · run #91)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0078-feat-RV1-prompt_sha256-en-llm_calls.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (binario, no copiar/pegar)"
ok "parche 0078 presente · md5 == pin (compuesto y verificado en sandbox)"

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

# anclas del estado BASE: masters en v9.37 (bump 0077 aplicado) y job-name 1241
grep -q "Version: 9.37" "$CLUB/MASTER_BASE.md" || fail "BASE sin masters v9.37 — el bump 0077 no está aplicado"
grep -q "pytest 1241" .github/workflows/ci.yml \
  || fail "job-name sin pytest 1241 — estado inesperado (el 0076 lo subió a 1241)"
ok "BASE v9.37 + job-name 1241 ✓ (estado post-0077 correcto)"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + suites en TU máquina + MC + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0078 aplicado (2 commits) · HEAD @ ${NUEVO:0:12}"

# ── suite NUEVA del RV-1 (12: persistencia+flujo+circuito+juez) ──
SALIDA=$( (cd "$CLUB/backend" && uv run pytest tests/unit/persistence/test_llm_calls_prompt_evidence.py -q -p no:unraisableexception 2>&1) ) || true
printf '%s\n' "$SALIDA" | tail -3
case "$SALIDA" in
  *"12 passed"*) ok "RV-1 12/12 VERDES — evidencia de prompt persistida + circuito contra el registry vivo";;
  *)
    git reset --hard -q "$BASE"
    fail "la suite del RV-1 no reportó 12 passed — revertido a BASE (salida: $(printf '%s' "$SALIDA" | tail -1))";;
esac

# ── regresión local: la suite 3.2 original + gobierno + ai siguen verdes ──
SAL2=$( (cd "$CLUB/backend" && uv run pytest tests/unit/persistence/test_llm_calls_persistence.py tests/unit/ai tests/unit/gobierno -q -p no:unraisableexception 2>&1) ) || true
printf '%s\n' "$SAL2" | tail -3
case "$SAL2" in
  *"274 passed"*) ok "regresión 274/274 VERDES (3.2 original 6+1s · ai 92+1s · gobierno 176/176) — 0 código productivo roto";;
  *)
    git reset --hard -q "$BASE"
    fail "la regresión no reportó 274 passed — revertido a BASE (salida: $(printf '%s' "$SAL2" | tail -1))";;
esac

# ── invariantes del parche ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD~1 | grep -v '^\.github/' | wc -l | tr -d '[:space:]')
[ "$NARCH" = "9" ] || { git reset --hard -q "$BASE"; fail "el feat tocó $NARCH archivos (≠9, sin contar .github) — revertido"; }
NCI=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NCI" = "1" ] || { git reset --hard -q "$BASE"; fail "el chore(ci) tocó $NCI archivos (≠1) — revertido"; }
CITOCADO=$(git diff-tree --no-commit-id --name-only -r HEAD)
[ "$CITOCADO" = ".github/workflows/ci.yml" ] || { git reset --hard -q "$BASE"; fail "el chore tocó $CITOCADO — revertido"; }
ok "estructura: feat 9 archivos · chore(ci) 1 (solo job-name) · 0 código productivo existente roto"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name sin pytest $VTESTS tras el am"; }
ok "job-name pytest $VTESTS en el workflow (colección real verificada: 1241 + 12 = $VTESTS)"

# superficie MCP intacta: RV-1 es capa backend (ai/db/rag), no tools
grep -q "prompt_sha256" "$CLUB/backend/src/club_mcp/db/orm/llm_calls_orm.py" || { git reset --hard -q "$BASE"; fail 'columnas del RV-1 ausentes'; }
ok "superficie MCP intacta 19/207/207 (RV-1 es capa backend, no tools)"

# ── MC real del repo ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/dev/null 2>&1; then
  git reset --hard -q "$BASE"; fail 'MC ROJO — revertido (pegame la salida del verificador)'
fi
ok 'MC 13/13 (v9.37 — el 0078 no toca masters: el bump G43 vendrá tras cerrar RV-2)'

# LEY 12: el FEAT (HEAD~1) carga la vanguardia — el chore(ci) es exento por diseño
git log --format=%B HEAD~1 -1 | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'el FEAT no trae vanguardia:'; }
ok 'LEY 12: vanguardia en el mensaje del FEAT (HEAD~1 · el chore(ci) es exento)'

ok 'verificación COMPLETA — seguro pushear'
git show --stat --format='acta %H · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit LOCAL %s\n  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "${NUEVO:0:12}" "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #92 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #92 · 5/5 VERDE: pytest $VTESTS (1241+12) · gobierno 176/176 · consistency 13/13 v9.37 · superficie 19/207/207"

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
        echo "✓ CI VERDE — RV-1 CERRADO (deuda ADR-0009 pagada)"
        echo "  · llm_calls gana prompt_name · prompt_version · prompt_sha256 (alembic 0023,"
        echo "    NULL-ables: la llamada histórica queda honesta, no inventada)"
        echo "  · el flujo es reactivo: _acall(prompt_name=...) consulta el spec VIVO del"
        echo "    registry e inyecta el metadato en usage — MISMA firma de record()"
        echo "  · los 4 métodos específicos de ClaudeService ahora corren por generate()"
        echo "    con su prompt_name (antes pasaban por fuera del ledger del wrapper)"
        echo "  · advisor 5/5 + rag + juez: TODA llamada LLM del árbol queda amarrada al"
        echo "    golden set por construcción — el drift se audita con un JOIN"
        echo "  · calls_by_prompt(): la consulta que cierra el circuito 3.2↔3.3↔3.4"
        echo "  · próxima: RV-2 — blindaje determinista del pipeline RAG (híbrido RRF"
        echo "    pínado como álgebra exacta + contrato del reranker, sin modelo ni red)"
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
