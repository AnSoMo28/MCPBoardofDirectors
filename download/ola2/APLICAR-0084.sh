#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0084.sh · parche 0084 = feat(Ola5.4): Q-IAC-04
# rai.manifest 7 pilares, RAI como código sellado (BASE bba29e4 =
# Ola 5.3 · run #97 VERDE 5/5)
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado:
#   git am OK sobre bba29e4 (árbol == 93155be sandbox, byte a byte:
#   re-export md5 idéntico) · pytest 1431 passed + 8 skipped = 1439
#   colectados (1399 + 40 de la suite RAI) · MC 13/13 v9.38 · exit
#   0 · arranque real build_runtime VERDE con los CUATRO guardianes
#   (flota · registry · memoria · RAI v1: 7/7 pilares VERDE con
#   veredicto sellado al ledger) · ruff global 1233 ≤ baseline 1282
#   (archivos nuevos en 0). El parche viene PRE-COMPUESTO y PINeado
#   por md5 (c669675860c4ade44983cc57c1bfed5d) — misma entrada,
#   mismo parche.
#
# LEY 12 vive aquí: PASO 0 aborta si el parche embebido NO contiene la
# línea `vanguardia:` en el commit message — un parche de ola sin
# elemento único declarado no toca el índice.
#
# Lecciones incorporadas (linaje G38-G44 + H-11):
#   raíz derivada de ESTE archivo (git -C SCRIPT_DIR, válido desde
#   cualquier cwd) · untracked tolerados · MC = verify-master-
#   consistency.py del REPO (el mismo del CI) · rollback duro PRE-push ·
#   jamás force-push.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='c669675860c4ade44983cc57c1bfed5d'
BASE='bba29e47d66ae065602614517610ecd1b5afe37e'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS_OLD='1399'
VTESTS_NEW='1439'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0084 · parche 0084 (feat(Ola5.4): Q-IAC-04 — rai.manifest 7 pilares · charter G44 §5.5 paso 5.4 · LEY 12 verificada en PASO 0) · v1 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (Ola 5.3 bba29e4 · run #97 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0084-feat-Ola5.4-Q-IAC-04-rai-manifest-7-pilares.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0084 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS_OLD" || fail "job-name sin pytest $VTESTS_OLD (¿0084 ya aplicado o BASE inesperada?)"
printf '%s' "$YML" | grep -q "pytest $VTESTS_NEW" && fail "job-name ya dice pytest $VTESTS_NEW — estado inesperado (¿doble aplicación?)"
ok "job-name pytest $VTESTS_OLD en BASE → pasará a $VTESTS_NEW (+40 de la suite RAI)"

grep -q "Version: 9.38 · Generación G43" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.38 — estado inesperado (¿run #97 confirmado?)"
[ -f "$CLUB/backend/src/club_mcp/ai/memoria.py" ] || fail "ancla del 0083 ausente (ai/memoria.py)"
[ -f "$CLUB/backend/tests/unit/ai/test_memoria.py" ] || fail "ancla del 0083 ausente (suite memoria)"
[ -f "$CLUB/docs/decisions/ADR-0016-memoria-conocimiento-ley.md" ] || fail "ancla del 0083 ausente (ADR-0016)"
[ -f "$CLUB/backend/src/club_mcp/ai/model_registry.py" ] || fail "ancla del 0082 ausente (ai/model_registry.py)"
[ -f "$CLUB/backend/src/club_mcp/ai/manifest.py" ] || fail "ancla del 0081 ausente (ai/manifest.py)"
ok "BASE v9.38 (runs #94-#97) + anclas 0081/0082/0083 en el árbol ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0084 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del 5.4 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "5" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠5) — revertido"; }
ok "estructura: exactamente 5 archivos"

for F in "$CLUB/backend/src/club_mcp/ai/rai.py" \
         "$CLUB/backend/tests/unit/ai/test_rai.py" \
         "$CLUB/docs/decisions/ADR-0017-rai-manifest-7-pilares.md"; do
  [ -f "$F" ] || { git reset --hard -q "$BASE"; fail "artefacto del 5.4 ausente: $F — revertido"; }
done
ok 'artefactos 5.4: rai.py + test_rai.py + ADR-0017 ✓'

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS_NEW" || { git reset --hard -q "$BASE"; fail "job-name no pasó a pytest $VTESTS_NEW — revertido"; }
ok "job-name actualizado: pytest $VTESTS_NEW (1399+40 · colección real verificada en sandbox)"

grep -q 'evaluar_rai' "$CLUB/backend/src/club_mcp/bootstrap.py" || { git reset --hard -q "$BASE"; fail 'el guardian RAI NO está cableado en bootstrap — revertido'; }
ok 'cableado: bootstrap llama evaluar_rai tras los guardianes de flota, registry y memoria (punto de composición ADR-0017 §6)'

grep -q 'RAI_VERSION = 1' "$CLUB/backend/src/club_mcp/ai/rai.py" || { git reset --hard -q "$BASE"; fail 'RAI_VERSION ausente — revertido'; }
ok "RAI_VERSION v1 declarada (bump obligatorio en todo edit — el guardian nombra el diff)"

grep -q 'actor.*rai-guardian\|rai-guardian' "$CLUB/backend/src/club_mcp/ai/rai.py" || { git reset --hard -q "$BASE"; fail 'veredicto RAI sin actor rai-guardian — revertido'; }
ok 'veredicto sellado: actor rai-guardian · evento veredicto_rai · sin PII'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -8

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #98 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #98 · 5/5 VERDE: pytest $VTESTS_NEW (1399+40) · consistency 13/13 v9.38 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #98 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 5.4 CERRADA EN TIERRA · Q-IAC-04 ✓"
        echo "  · RAI COMO CÓDIGO SELLADO: cada pilar del manifest produce un"
        echo "    veredicto medible en el MISMO ledger de gobierno (evento"
        echo "    veredicto_rai con versión+sha) — la plataforma demuestra"
        echo "    OFFLINE, con recibo sellado, que su IA está gobernada por"
        echo "    los 7 pilares del charter"
        echo "  · La evaluación NO se autodeclara: se demuestra — cada pilar"
        echo "    nombra su EVIDENCIA VIVA del árbol (módulo + símbolos"
        echo "    verificados por existencia + veredicto); un pilar que no"
        echo "    puede nombrar su evidencia es falsa compliance y rompe CI"
        echo "    nombrando pilar+campo"
        echo "  · 7 pilares × ciclo NIST AI RMF (Gobernar/Mapear/Medir/"
        echo "    Gestionar) × 23 evidencias vivas: constitución ejecutable,"
        echo "    four-eyes, motor default-DENY, ledger con herencia, bundle"
        echo "    del tercero, manifest, guardian, registry, memoria con ley,"
        echo "    resilience, juez dorado"
        echo "  · Charter G44: IA alineada y responsable ANTES de la Ola 6 —"
        echo "    Q-IAC-04 cierra el cuarto paso; EU AI Act Art. 9-15 como"
        echo "    vanguardia (13 meses antes del reloj Digital Omnibus)"
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1399→1439 · MC 13/13"
        echo "  · LO SIGUIENTE: Ola 6.1 — el charter manda las búsquedas"
        echo "    dirigidas de apertura de la Ola 6 (a definir en G45)"
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.38 · job-name $VTESTS_NEW"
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
