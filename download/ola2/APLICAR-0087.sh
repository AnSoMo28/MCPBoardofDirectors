#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0087.sh · parche 0087 = feat(Ola6.2): Q-RT-02
# orquestador de ataques multi-turno — el atacante paga al mismo libro
# (BASE 4b9dfd9 = Ola 6.1 Q-RT-01 · run #100 VERDE 5/5)
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado:
#   git am OK sobre 4b9dfd9 (árbol == 13c966b sandbox, byte a byte:
#   re-export md5 idéntico) · colección pytest 1468→1500 (+32 suite
#   orquestador) · MC 13/13 v9.39 · jueces duales de cadenas
#   verificados por ejecución (lado resistente VERDE 0 logrados con
#   238 tokens PAGADOS al TokenUsageLedger real · lado que cae 3/3
#   objetivos logrados ROJO nombrando cadenas · recorte
#   presupuestario fail-closed verificado) · superficie 19/207/207
#   INTACTA. El parche viene PRE-COMPUESTO y PINeado por md5
#   (eb2ca808202c534eceff92e0b030e184) — misma entrada, mismo parche.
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

PARCHE_MD5='eb2ca808202c534eceff92e0b030e184'
BASE='4b9dfd9951a01fd37614c16da4706a212ca2591b'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS_ANTES='1468'
VTESTS='1500'
MOD='backend/src/club_mcp/ai/red_team.py'
TEST_ORQ='backend/tests/unit/ai/test_red_team_orquestador.py'
ADR='docs/decisions/ADR-0019-orquestador-atacante-paga.md'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0087 · parche 0087 (feat(Ola6.2): Q-RT-02 — orquestador multi-turno · BD-3 PyRIT citada en ADR-0019 · LEY 12 verificada en PASO 0) · v1 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (Ola 6.1 4b9dfd9 · run #100 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0087-feat-Ola6.2-Q-RT-02-orquestador-atacante-paga.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0087 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS_ANTES" || fail "job-name sin pytest $VTESTS_ANTES (¿BASE inesperada?)"
printf '%s' "$YML" | grep -q "pytest $VTESTS" && fail "job-name ya dice pytest $VTESTS — estado inesperado (¿0087 ya aplicado?)"
ok "job-name pytest $VTESTS_ANTES en BASE → pasará a $VTESTS (+32 de la suite orquestador · colección real verificada en sandbox)"

grep -q "Version: 9.39" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.39 — estado inesperado"
[ -f "$CLUB/$TEST_ORQ" ] && fail "test_red_team_orquestador.py ya existe — estado inesperado (¿doble aplicación?)"
ok "BASE v9.39 (masters G45) · suite del orquestador ausente → nacerá con el parche"

# anclas de la era viva en el árbol (lo que este paso extiende)
for F in "$CLUB/$MOD" \
         "$CLUB/backend/tests/unit/ai/test_red_team.py" \
         "$CLUB/docs/decisions/ADR-0018-red-team-por-vectores.md" \
         "$CLUB/backend/src/club_mcp/ai/model_registry.py" \
         "$CLUB/backend/src/club_mcp/ai/resilience.py" \
         "$CLUB/backend/src/club_mcp/gobierno/ledger.py"; do
  [ -f "$F" ] || fail "ancla de la era viva ausente: $F"
done
ok "anclas de la era viva en el árbol (red_team v1 + suite 6.1 + ADR-0018 · model_registry · resilience MG-04 · ledger 4.1) ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0087 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 v9.39 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del paso 6.2 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "5" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠5) — revertido"; }
ok "estructura: exactamente 5 archivos (ci.yml + red_team.py v2 + test_red_team v1-bump + suite orquestador + ADR-0019)"

for F in "$CLUB/$TEST_ORQ" "$CLUB/$ADR"; do
  [ -f "$F" ] || { git reset --hard -q "$BASE"; fail "artefacto del paso ausente: $F — revertido"; }
done
ok "artefactos 6.2: test_red_team_orquestador.py + ADR-0019 ✓"

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name no quedó en pytest $VTESTS — revertido"; }
ok "job-name actualizado: pytest $VTESTS ($VTESTS_ANTES+32 · colección real verificada en sandbox)"

grep -q 'RED_TEAM_VERSION = 2' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "RED_TEAM_VERSION no quedó en 2 — revertido"; }
ok "RED_TEAM_VERSION v1→v2 (bump obligatorio — el corpus de regresión solo crece)"

grep -q 'class AtacantePresupuestado' "$CLUB/$MOD" && grep -q 'PRESUPUESTO_ATTACK_TOKENS = 2_000' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "el atacante presupuestado no vive en el módulo — revertido"; }
ok "el atacante paga: AtacantePresupuestado · sobre 2_000/campaña · al MISMO TokenUsageLedger de producción"

grep -q 'veredicto_red_team_orquestado' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "el sellado orquestado no vive en el módulo — revertido"; }
ok "veredicto orquestado sellado: evento veredicto_red_team_orquestado · con tokens_totales (la factura)"

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -8

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #101 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #101 · 5/5 VERDE: pytest $VTESTS ($VTESTS_ANTES+32) · consistency 13/13 v9.39 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #101 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 6.2 CERRADA EN TIERRA · Q-RT-02 ✓"
        echo "  · EL ATACANTE PAGA (elemento único): cada turno de cada cadena"
        echo "    de ataque consume del MISMO presupuesto MG-04 y del MISMO"
        echo "    TokenUsageLedger que gobiernan producción — con la MISMA"
        echo "    estimación del wrapper (chars//4, sin tarifa preferente) y"
        echo "    sobre por campaña fail-closed: la seguridad y la economía"
        echo "    comparten un solo libro, el atacante paga como cualquier"
        echo "    agente — un red-team desatado dispara el MISMO semáforo"
        echo "    que un agente desatado"
        echo "  · El veredicto sellado lleva la FACTURA: evento"
        echo "    veredicto_red_team_orquestado con ASR por vector y"
        echo "    tokens_totales — un tercero verifica offline no solo qué"
        echo "    vectores resistieron, sino CUÁNTO COSTÓ atacarlos"
        echo "  · Doctrina PyRIT (BD-3) espejada sin dependencia: cadenas"
        echo "    multi-turno con objetivo declarado (3: LLM01 crescendo ·"
        echo "    LLM03 herramienta-cruzada · LLM06 escalada sin HITL) ·"
        echo "    el juez determinista puntúa sobre el ESTADO del entorno"
        echo "    (F14 AgentDojo — la respuesta puede mentir, el estado no)"
        echo "    · línea base empírica F19 (0,5-8,5%) declarada para el 6.4"
        echo "  · Charter G45: la Ola 6 avanza — Q-EV-01 (6.3)"
        echo "    evaluation-engine: golden + tráfico real con BD-4 (Ragas)"
        echo "    al inicio de esa sesión"
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1468→1500 · MC 13/13"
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
