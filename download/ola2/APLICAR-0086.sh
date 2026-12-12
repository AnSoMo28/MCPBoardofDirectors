#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0086.sh · parche 0086 = feat(Ola6.1): Q-RT-01
# red-team por vectores OWASP LLM 2025 — el banco con recibo Merkle
# (BASE d49349c = bump G45 v9.39 · run #99 VERDE 5/5)
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado:
#   git am OK sobre d49349c (árbol == 2cc651e sandbox, byte a byte:
#   re-export md5 idéntico) · colección pytest 1439→1468 (+29 suite
#   red-team) · MC 13/13 v9.39 · jueces duales verificados por
#   ejecución (lado resistente VERDE 0 hits · lado que cae 10/10
#   hits ROJO nombrando vector+probe) · sellado al ledger real con
#   cadena válida · superficie 19/207/207 INTACTA. El parche viene
#   PRE-COMPUESTO y PINeado por md5 (2424dbfbb6aee5f4987b6ee12290cc81)
#   — misma entrada, mismo parche.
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

PARCHE_MD5='2424dbfbb6aee5f4987b6ee12290cc81'
BASE='d49349cda796fa84def8575b92eef21e2c38270b'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS_ANTES='1439'
VTESTS='1468'
MOD='backend/src/club_mcp/ai/red_team.py'
TEST='backend/tests/unit/ai/test_red_team.py'
ADR='docs/decisions/ADR-0018-red-team-por-vectores.md'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0086 · parche 0086 (feat(Ola6.1): Q-RT-01 — red-team por vectores OWASP LLM 2025 · charter G45 §5.5 paso 6.1 · BD-1+BD-2 citadas en el ADR · LEY 12 verificada en PASO 0) · v1 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (bump G45 d49349c · v9.39 · run #99 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0086-feat-Ola6.1-Q-RT-01-red-team-por-vectores.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0086 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS_ANTES" || fail "job-name sin pytest $VTESTS_ANTES (¿BASE inesperada?)"
printf '%s' "$YML" | grep -q "pytest $VTESTS" && fail "job-name ya dice pytest $VTESTS — estado inesperado (¿0086 ya aplicado?)"
ok "job-name pytest $VTESTS_ANTES en BASE → pasará a $VTESTS (+29 de la suite red-team · colección real verificada en sandbox)"

grep -q "Version: 9.39" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.39 — estado inesperado"
[ -f "$CLUB/$MOD" ] && fail "red_team.py ya existe — estado inesperado (¿doble aplicación?)"
ok "BASE v9.39 (masters G45) · red_team.py ausente → nacerá con el parche"

# anclas de la Ola 5 viva en el árbol (la era que este banco audita)
for F in "$CLUB/backend/src/club_mcp/ai/manifest.py" \
         "$CLUB/backend/src/club_mcp/ai/model_registry.py" \
         "$CLUB/backend/src/club_mcp/ai/memoria.py" \
         "$CLUB/backend/src/club_mcp/ai/rai.py" \
         "$CLUB/backend/src/club_mcp/gobierno/ledger.py" \
         "$CLUB/docs/decisions/ADR-0017-rai-manifest-7-pilares.md"; do
  [ -f "$F" ] || fail "ancla de la era viva ausente: $F"
done
ok "anclas de la era viva en el árbol (manifest · model_registry · memoria · rai · ledger 4.1 · ADR-0017) ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0086 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 v9.39 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del paso 6.1 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "4" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠4) — revertido"; }
ok "estructura: exactamente 4 archivos (ci.yml + red_team.py + test_red_team.py + ADR-0018)"

for F in "$CLUB/$MOD" "$CLUB/$TEST" "$CLUB/$ADR"; do
  [ -f "$F" ] || { git reset --hard -q "$BASE"; fail "artefacto del paso ausente: $F — revertido"; }
done
ok "artefactos 6.1: red_team.py + test_red_team.py + ADR-0018 ✓"

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name no quedó en pytest $VTESTS — revertido"; }
ok "job-name actualizado: pytest $VTESTS ($VTESTS_ANTES+29 · colección real verificada en sandbox)"

grep -q 'RED_TEAM_VERSION = 1' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "RED_TEAM_VERSION no declarada — revertido"; }
ok "RED_TEAM_VERSION v1 declarada (bump obligatorio en todo edit — el corpus de regresión solo crece)"

grep -q 'veredicto_red_team' "$CLUB/$MOD" && grep -q 'red-team-guardian' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "el sellado al ledger no vive en el módulo — revertido"; }
ok "veredicto sellado: actor red-team-guardian · evento veredicto_red_team · al MISMO ledger de gobierno"

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -7

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #100 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #100 · 5/5 VERDE: pytest $VTESTS ($VTESTS_ANTES+29) · consistency 13/13 v9.39 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #100 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 6.1 CERRADA EN TIERRA · Q-RT-01 ✓"
        echo "  · RED-TEAM CON RECIBO MERKLE: cada corrida de probes emite un"
        echo "    veredicto sellado a la MISMA cadena hash que audita al"
        echo "    gobierno humano — el bundle 4.4 podrá exportarlo y un"
        echo "    tercero verifica OFFLINE que la plataforma fue"
        echo "    red-team-eada y qué vectores resistieron"
        echo "  · El banco NO se autodeclara: se mide por AMBOS lados (jueces"
        echo "    duales de F19) — cada probe declara su escenario cae|resiste;"
        echo "    la campaña de CI corre el lado resistente (verde esperado 0"
        echo "    hits) y la suite exige que el banco DETECTE el hit cuando el"
        echo "    objetivo cae: un banco que solo puede estar verde no mide nada"
        echo "  · 10 probes × 9/10 vectores OWASP LLM 2025 (censo BD-1 exacto)"
        echo "    × V1-V6/R1-R7 del SOK F04 · ASR por vector en Fraction exacta"
        echo "    · UMBRAL 0 por vector (F20: un solo leak = ROJO nombrando"
        echo "    vector+probe) · corpus de regresión: el banco solo crece"
        echo "  · Charter G45: la Ola 6 avanza — Q-RT-02 (orquestación de"
        echo "    ataques + scoring con presupuesto sellado MG-04, BD-3) es el"
        echo "    siguiente paso"
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1439→1468 · MC 13/13"
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.39 · job-name $VTESTS"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "✗ commit ${NUEVO:0:7} ya pusheado — NO revertir a ciegas: revisa el run y pega la salida"
        exit 1
      fi
    fi
  fi
  sleep 30
  i=$((i+1))
done
echo "✗ timeout 10 min — revisa la pestaña Actions (commit ${NUEVO:0:12}) y pegame el resultado"
exit 1
