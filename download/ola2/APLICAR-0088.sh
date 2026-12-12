#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0088.sh · parche 0088 = feat(Ola6.3): Q-EV-01
# motor de evaluación — el golden con genealogía sellada (DV-005)
# (BASE 673617e = Ola 6.2 Q-RT-02 · run #101 VERDE 5/5)
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo PÚBLICO real:
#   clon fresco de github @ 673617e → git am OK (autor Z User <z@container>)
#   · colección pytest 1500→1538 (+38 suite evals_engine) · MC 13/13 v9.39
#   · jueces duales verificados por ejecución (corpus v1 → EVALS VERDE
#   con genealogía 3/3 · faithfulness 100% · precision 94,4% · nDCG@5
#   98,65% · anotador mentiroso → ROJO nombrándolo · genealogía huérfana
#   tumba) · superficie 19/207/207 INTACTA. El parche viene
#   PRE-COMPUESTO y PINeado por md5 (352b1f07ebcf952cc486ac827549cc7c).
#
# LEY 12 vive aquí: PASO 0 aborta si el parche embebido NO contiene la
# línea `vanguardia:` en el commit message — un parche de ola sin
# elemento único declarado no toca el índice.
#
# Lecciones incorporadas (linaje G38-G45 + H-11):
#   raíz derivada de ESTE archivo (git -C SCRIPT_DIR, válido desde
#   cualquier cwd) · untracked tolerados · MC = verify-master-
#   consistency.py del REPO (el mismo del CI) · rollback duro PRE-push ·
#   jamás force-push.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='352b1f07ebcf952cc486ac827549cc7c'
BASE='673617e6b2140a2e99309058207adaf51945e069'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS_ANTES='1500'
VTESTS='1538'
MOD='backend/src/club_mcp/ai/evals_engine.py'
TEST_EV='backend/tests/unit/ai/test_evals_engine.py'
ADR='docs/decisions/ADR-0020-motor-evals-genealogia-sellada.md'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0088 · parche 0088 (feat(Ola6.3): Q-EV-01 — motor de evaluación · BD-4 Ragas citada en ADR-0020 · LEY 12 verificada en PASO 0) · v1 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (Ola 6.2 673617e · run #101 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0088-feat-Ola6.3-Q-EV-01-motor-evals-genealogia-sellada.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0088 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS_ANTES" || fail "job-name sin pytest $VTESTS_ANTES (¿BASE inesperada?)"
printf '%s' "$YML" | grep -q "pytest $VTESTS" && fail "job-name ya dice pytest $VTESTS — estado inesperado (¿0088 ya aplicado?)"
ok "job-name pytest $VTESTS_ANTES en BASE → pasará a $VTESTS (+38 de la suite evals_engine · colección real verificada en sandbox)"

grep -q "Version: 9.39" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.39 — estado inesperado"
[ -f "$CLUB/$TEST_EV" ] && fail "test_evals_engine.py ya existe — estado inesperado (¿doble aplicación?)"
[ -f "$CLUB/$MOD" ] && fail "evals_engine.py ya existe — estado inesperado (¿doble aplicación?)"
ok "BASE v9.39 (masters G45) · motor y suite de evals ausentes → nacen con el parche"

# anclas de la era viva en el árbol (lo que este paso extiende)
for F in "$CLUB/backend/src/club_mcp/ai/model_registry.py" \
         "$CLUB/backend/src/club_mcp/ai/prompt_registry.py" \
         "$CLUB/backend/src/club_mcp/ai/red_team.py" \
         "$CLUB/backend/tests/unit/ai/golden/prompts_v1.json" \
         "$CLUB/backend/src/club_mcp/db/orm/llm_calls_orm.py" \
         "$CLUB/backend/src/club_mcp/gobierno/ledger.py" \
         "$CLUB/docs/decisions/ADR-0019-orquestador-atacante-paga.md"; do
  [ -f "$F" ] || fail "ancla de la era viva ausente: $F"
done
ok "anclas de la era viva en el árbol (prompt_registry · golden 3.4 · llm_calls RV-1 · red_team v2 · ADR-0019 · ledger 4.1) ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0088 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 v9.39 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del paso 6.3 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "4" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠4) — revertido"; }
ok "estructura: exactamente 4 archivos (ci.yml + evals_engine.py + suite + ADR-0020)"

for F in "$CLUB/$MOD" "$CLUB/$TEST_EV" "$CLUB/$ADR"; do
  [ -f "$F" ] || { git reset --hard -q "$BASE"; fail "artefacto del paso ausente: $F — revertido"; }
done
ok "artefactos 6.3: evals_engine.py + test_evals_engine.py + ADR-0020 ✓"

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name no quedó en pytest $VTESTS — revertido"; }
ok "job-name actualizado: pytest $VTESTS ($VTESTS_ANTES+38 · colección real verificada en sandbox)"

grep -q 'EVALS_VERSION = 1' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "EVALS_VERSION no quedó en 1 — revertido"; }
ok "EVALS_VERSION v1 declarada (bump obligatorio en todo edit — el corpus solo crece)"

grep -q 'class GenealogíaCaso' "$CLUB/$MOD" && grep -q 'verificar_genealogia_caso' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "la genealogía sellada no vive en el módulo — revertido"; }
ok "genealogía sellada: GenealogíaCaso + verificación contra el registry vivo (DV-005)"

grep -q 'ACCION_VEREDICTO_EVALS = "veredicto_evals"' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "el sellado de evals no vive en el módulo — revertido"; }
ok "veredicto sellado: evento veredicto_evals (tercer veredicto de la familia) al MISMO ledger"

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -7

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #102 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #102 · 5/5 VERDE: pytest $VTESTS ($VTESTS_ANTES+38) · consistency 13/13 v9.39 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #102 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 6.3 CERRADA EN TIERRA · Q-EV-01 ✓"
        echo "  · EL GOLDEN CON GENEALOGÍA SELLADA (elemento único): cada caso"
        echo "    del golden de RESPUESTAS nace del tráfico real de llm_calls"
        echo "    con linaje completo (call_id + prompt_sha256 RV-1 que vive"
        echo "    en el PROMPT_REGISTRY + aprobador + hash del veredicto que"
        echo "    lo aprobó) — el dataset de evaluación es un SUBGRAFO"
        echo "    VERIFICABLE del ledger, y el motor verifica el linaje contra"
        echo "    el registry VIVO: si el prompt del que nació un caso ya no"
        echo "    corre, la genealogía queda huérfana y el veredicto tumba."
        echo "    DV-005 CERRADO."
        echo "  · Un eval set que solo dice 'está bien' es la fe; este es el"
        echo "    recibo: caso ↔ llamada ↔ prompt ↔ veredicto, verificable"
        echo "    offline por un tercero con la raíz Merkle"
        echo "  · Doctrina Ragas (BD-4) espejada sin dependencia: juez de"
        echo "    faithfulness por inferencia léxica sobre claims atómicos"
        echo "    anotados (el anotador mentiroso es EXPUESTO) · context"
        echo "    precision = AP · nDCG@5 con Fraction exacta · pisos duros"
        echo "    (85/70/70) · reflexión verbal F46 en cada métrica"
        echo "  · Veredicto sellado al MISMO ledger: tercer evento de la"
        echo "    familia (red_team · red_team_orquestado · evals) — el 6.4"
        echo "    exportará los tres en el bundle de evidencia"
        echo "  · Charter G45: la Ola 6 avanza — Q-EV-02 (6.4) reporte de"
        echo "    cierre + puerto de evidencia extendido + bump G46"
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1500→1538 · MC 13/13"
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.39 · job-name $VTESTS"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "✗ commit ${NUEVO:0:12} ya pusheado — NO revertir a ciegas: revisa el run y pega la salida"
        exit 1
      fi
    fi
  fi
  sleep 30
  i=$((i+1))
done
echo "✗ timeout 10 min — revisa la pestaña Actions (commit ${NUEVO:0:12}) y pegame el resultado"
exit 1
