#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0089.sh · parche 0089 = feat(Ola6.4): Q-EV-02
# bundle v2 de evidencia de inteligencia — la familia con recibos
# (BASE c6d64af = Ola 6.3 Q-EV-01 · run #102 VERDE 5/5)
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo PÚBLICO real:
#   clon fresco de github @ c6d64af → git am OK (autor Z User <z@container>)
#   · colección pytest 1538→1568 (+30 suite familia) · MC 13/13 v9.40
#   · bundle v2 verificado por ejecución (familia completa con recibos
#   de época cerrada verificables con el algoritmo 4.1 · época abierta
#   = null con la doctrina 4.4 · familia parcial → fail-closed ·
#   inteligencia 19/207 + RAI 7 pilares con shas del canon VIVO ·
#   round-trip byte a byte · CLI del tercero checks 7+8 · v1 4.4
#   INTACTO retrocompatible) · superficie 19/207/207 INTACTA. El
#   parche viene PRE-COMPUESTO y PINeado por md5.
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

PARCHE_MD5='86b6d102f99881559c78514c6948a38e'
BASE='c6d64af148118fe9aefc65c2062fd04e5a492fcf'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS_ANTES='1538'
VTESTS='1568'
MOD='backend/src/club_mcp/gobierno/puerto_evidencia.py'
CLI='backend/src/club_mcp/gobierno/verificar_bundle.py'
TEST_FAM='backend/tests/unit/gobierno/test_puerto_evidencia_familia.py'
ADR='docs/decisions/ADR-0021-bundle-v2-familia-testificada.md'
REPORTE='docs/REPORTE-CIERRE-OLAS-5-6.md'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0089 · parche 0089 (feat(Ola6.4): Q-EV-02 — bundle v2 de evidencia de inteligencia · ADR-0021 · DV-003 evaluado · LEY 12 verificada en PASO 0) · v1 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (Ola 6.3 c6d64af · run #102 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0089-feat-Ola6.4-Q-EV-02-bundle-v2-familia-testificada.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0089 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS_ANTES" || fail "job-name sin pytest $VTESTS_ANTES (¿BASE inesperada?)"
printf '%s' "$YML" | grep -q "pytest $VTESTS" && fail "job-name ya dice pytest $VTESTS — estado inesperado (¿0089 ya aplicado?)"
ok "job-name pytest $VTESTS_ANTES en BASE → pasará a $VTESTS (+30 de la suite familia · colección real verificada en sandbox)"

grep -q "Version: 9.39" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.39 — estado inesperado"
[ -f "$CLUB/$TEST_FAM" ] && fail "test_puerto_evidencia_familia.py ya existe — estado inesperado (¿doble aplicación?)"
[ -f "$CLUB/$ADR" ] && fail "ADR-0021 ya existe — estado inesperado (¿doble aplicación?)"
[ -f "$CLUB/$REPORTE" ] && fail "REPORTE-CIERRE-OLAS-5-6.md ya existe — estado inesperado (¿doble aplicación?)"
ok "BASE v9.39 (masters G45) · suite familia, ADR-0021 y reporte ausentes → nacen con el parche"

# anclas de la era viva en el árbol (lo que este paso extiende)
for F in "$CLUB/backend/src/club_mcp/ai/model_registry.py" \
         "$CLUB/backend/src/club_mcp/ai/prompt_registry.py" \
         "$CLUB/backend/src/club_mcp/ai/red_team.py" \
         "$CLUB/backend/src/club_mcp/ai/evals_engine.py" \
         "$CLUB/backend/tests/unit/ai/golden/prompts_v1.json" \
         "$CLUB/backend/src/club_mcp/db/orm/llm_calls_orm.py" \
         "$CLUB/backend/src/club_mcp/gobierno/ledger.py" \
         "$CLUB/docs/decisions/ADR-0019-orquestador-atacante-paga.md" \
         "$CLUB/docs/decisions/ADR-0020-motor-evals-genealogia-sellada.md"; do
  [ -f "$F" ] || fail "ancla de la era viva ausente: $F"
done
ok "anclas de la era viva en el árbol (prompt_registry · golden 3.4 · llm_calls RV-1 · red_team v2 · evals v1 · ADR-0019 · ADR-0020 · ledger 4.1) ✓"

# el puerto existe en v1 (4.4) con su CLI — este paso los EXTiende, no los crea
grep -q 'FORMATO_BUNDLE = "gobierno-evidencia-v1"' "$CLUB/$MOD" || fail "el puerto no está en formato v1 (4.4) — BASE inesperada"
grep -q 'PUERTO_VERSION' "$CLUB/$MOD" && fail "PUERTO_VERSION ya existe — estado inesperado (¿0089 ya aplicado?)"
ok "puerto 4.4 vivo en formato v1 → nace PUERTO_VERSION=2 con el parche"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0089 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 v9.40 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del paso 6.4 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "9" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠9) — revertido"; }
ok "estructura: exactamente 9 archivos (ci.yml + puerto + CLI + suite + ADR-0021 + reporte + 3 masters)"

for F in "$CLUB/$MOD" "$CLUB/$CLI" "$CLUB/$TEST_FAM" "$CLUB/$ADR" "$CLUB/$REPORTE"; do
  [ -f "$F" ] || { git reset --hard -q "$BASE"; fail "artefacto del paso ausente: $F — revertido"; }
done
ok "artefactos 6.4: puerto_evidencia.py v2 + verificar_bundle.py checks 7+8 + suite familia + ADR-0021 + reporte de cierre ✓"

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name no quedó en pytest $VTESTS — revertido"; }
ok "job-name actualizado: pytest $VTESTS ($VTESTS_ANTES+30 · colección real verificada en sandbox)"

grep -q 'PUERTO_VERSION = 2' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "PUERTO_VERSION no quedó en 2 — revertido"; }
ok "PUERTO_VERSION v2 declarada (bump obligatorio en toda extensión)"

grep -q 'class VeredictoFamilia' "$CLUB/$MOD" && grep -q 'familia_veredictos' "$CLUB/$MOD" || { git reset --hard -q "$BASE"; fail "la familia de veredictos no vive en el puerto — revertido"; }
ok "familia testificada: VeredictoFamilia + componente familia_veredictos CON recibos"

grep -q 'gobierno-evidencia-v2' "$CLUB/$MOD" && grep -q 'gobierno-evidencia-v2' "$CLUB/$CLI" || { git reset --hard -q "$BASE"; fail "el formato v2 no vive en puerto y CLI — revertido"; }
ok "FORMATO_BUNDLE_V2 en puerto Y CLI standalone (la equivalencia que blinda la suite)"

grep -q 'Version: 9.40' "$CLUB/MASTER_BASE.md" && grep -q 'Version: 9.40' "$CLUB/MASTER_CHECKPOINT.md" && grep -q 'Version: 9.40' "$CLUB/MASTER_CHECKLIST.md" || { git reset --hard -q "$BASE"; fail "los masters no quedaron en v9.40 — revertido"; }
ok "masters v9.40 · Generación G46 (los TRES en el mismo parche)"

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -7

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #103 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #103 · 5/5 VERDE: pytest $VTESTS ($VTESTS_ANTES+30) · consistency 13/13 v9.40 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #103 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 6 COMPLETA CERRADA EN TIERRA · Q-EV-02 ✓"
        echo "  · EL BUNDLE DE EVIDENCIA DE INTELIGENCIA (elemento único):"
        echo "    los TRES veredictos de la familia (red_team ·"
        echo "    red_team_orquestado · evals) viajan en el MISMO bundle"
        echo "    con su resumen ejecutivo y su RECIBO de inclusión Merkle"
        echo "    de época cerrada, amarrados por acción+seq+hash al"
        echo "    ledger DENTRO del mismo artefacto, junto al registro de"
        echo "    la flota (19/207, sha del canon VIVO) y del RAI (7"
        echo "    pilares, sha vivo) bajo la MISMA raíz Merkle."
        echo "  · La cadena exportable queda COMPLETA: prompt → llamada →"
        echo "    veredicto → caso golden → métricas → familia → raíz —"
        echo "    un tercero la re-deriva offline con DOS archivos y UN"
        echo "    comando: REGISTRADA · ATACADA · MEDIDA · EXPORTABLE,"
        echo "    los cuatro con recibo (ADR-0021)."
        echo "  · Familia entera o no viaja: parcial/repetida = fail-closed"
        echo "    · época abierta = recibo null (doctrina 4.4 intacta) ·"
        echo "    formato v1 (4.4) INTACTO retrocompatible — las actas"
        echo "    viejas siguen calzando."
        echo "  · DV-003 evaluado y resuelto POR DECISIÓN: la CLI duplica"
        echo "    constantes a propósito (precio documentado de la"
        echo "    portabilidad H-11); el drift lo blinda el test, no el"
        echo "    build."
        echo "  · La ERA IaC CIERRA: reporte de cierre Olas 5-6 en el"
        echo "    árbol + masters v9.40 · G46. El merge a master (H-4)"
        echo "    queda en manos del propietario."
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1538→1568 · MC 13/13 v9.40"
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.40 · job-name $VTESTS"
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
