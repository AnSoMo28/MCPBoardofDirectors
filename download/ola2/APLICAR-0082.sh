#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0082.sh · parche 0082 = feat(Ola5.2): Q-IAC-02
# model registry + presupuesto por request — la promoción de modelo
# como acto de gobierno (BASE 4bdece4 = Ola 5.1 · run #95 VERDE 5/5)
#
# v5 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado:
#   git am OK sobre 4bdece4 · pytest 1333 passed + 8 skipped = 1341
#   colectados (1312 + 29 de la suite model_registry) · MC 13/13 v9.38
#   exit 0 · arranque real build_runtime VERDE «AI Guardian: flota
#   VERDE — 19 agentes · 207 tools · manifest v1» + «AI Guardian
#   (modelos v1): registry VERDE — pins gobernados · flota LLM
#   amarrada» · ruff global 1228 ≤ baseline 1282 (archivos nuevos
#   en 0). El parche viene PRE-COMPUESTO y PINeado por md5
#   (73e9b0cc6f4c40791f36ec36be1cc3fa) — misma entrada, mismo parche.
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

PARCHE_MD5='73e9b0cc6f4c40791f36ec36be1cc3fa'
BASE='4bdece40d79c0f3f969bad2e59091a6523a36220'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS_OLD='1312'
VTESTS_NEW='1341'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0082 · parche 0082 (feat(Ola5.2): Q-IAC-02 — model registry + presupuesto por request · charter G44 §5.5 paso 5.2 · LEY 12 verificada en PASO 0) · v5 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (Ola 5.1 4bdece4 · run #95 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0082-feat-Ola5.2-Q-IAC-02-model-registry-presupuesto-request.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0082 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS_OLD" || fail "job-name sin pytest $VTESTS_OLD (¿0082 ya aplicado o BASE inesperada?)"
printf '%s' "$YML" | grep -q "pytest $VTESTS_NEW" && fail "job-name ya dice pytest $VTESTS_NEW — estado inesperado (¿doble aplicación?)"
ok "job-name pytest $VTESTS_OLD en BASE → pasará a $VTESTS_NEW (+29 de la suite model_registry)"

grep -q "Version: 9.38 · Generación G43" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.38 — estado inesperado (¿run #94/#95 confirmados?)"
[ -f "$CLUB/backend/src/club_mcp/ai/manifest.py" ] || fail "ancla del 0081 ausente (ai/manifest.py)"
[ -f "$CLUB/backend/src/club_mcp/ai/guardian.py" ] || fail "ancla del 0081 ausente (ai/guardian.py)"
[ -f "$CLUB/backend/tests/unit/ai/test_manifest_flota.py" ] || fail "ancla del 0081 ausente (suite manifest_flota)"
ok "BASE v9.38 (runs #94/#95) + anclas 0081 en el árbol ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0082 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del 5.2 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "6" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠6) — revertido"; }
ok "estructura: exactamente 6 archivos"

for F in "$CLUB/backend/src/club_mcp/ai/model_registry.py" \
         "$CLUB/backend/tests/unit/ai/test_model_registry.py" \
         "$CLUB/docs/decisions/ADR-0015-model-registry-pinning-presupuesto.md"; do
  [ -f "$F" ] || { git reset --hard -q "$BASE"; fail "artefacto del 5.2 ausente: $F — revertido"; }
done
ok 'artefactos 5.2: model_registry.py + test_model_registry.py + ADR-0015 ✓'

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS_NEW" || { git reset --hard -q "$BASE"; fail "job-name no pasó a pytest $VTESTS_NEW — revertido"; }
ok "job-name actualizado: pytest $VTESTS_NEW (1312+29 · colección real verificada en sandbox)"

grep -q 'verificar_registry()' "$CLUB/backend/src/club_mcp/bootstrap.py" || { git reset --hard -q "$BASE"; fail 'el guardian del registry NO está cableado en bootstrap — revertido'; }
ok 'cableado: bootstrap llama verificar_registry tras el guardian de flota (punto de composición ADR-0015 §6)'

grep -q 'REGISTRY_VERSION = 1' "$CLUB/backend/src/club_mcp/ai/model_registry.py" || { git reset --hard -q "$BASE"; fail 'REGISTRY_VERSION ausente — revertido'; }
ok "registry v1 declarado (bump obligatorio en todo edit — el guardian nombra el diff)"

grep -q 'budget_request_excedido' "$CLUB/backend/src/club_mcp/ai/resilience.py" || { git reset --hard -q "$BASE"; fail 'MG-04 ausente en _acall (budget_request_excedido) — revertido'; }
ok 'MG-04 en el flujo reactivo: _acall consulta el sobre del pin ANTES del SDK'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -8

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #96 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #96 · 5/5 VERDE: pytest $VTESTS_NEW (1312+29) · consistency 13/13 v9.38 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #96 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 5.2 CERRADA EN TIERRA · Q-IAC-02 ✓"
        echo "  · La promoción de modelo es un ACTO DE GOBIERNO: canary→default"
        echo "    exige golden VERDE adjunto + four-eyes (umbral 0 USD) y sella"
        echo "    veredicto promocion_modelo al ledger de Ola 4 — nadie abre un"
        echo "    segundo libro (hereda cadena + Merkle + bundle)"
        echo "  · El pin como primitiva regulatoria (MLflow #7): identificadores"
        echo "    INMUTABLES · latest/stable/prod VETADOS · resolver() = el"
        echo "    @champion · default-DENY para el modelo no registrado"
        echo "  · MG-04 presupuesto por request: _acall rechaza ANTES del SDK"
        echo "    nombrando pin+límite · contrato RV-1 de usage byte a byte"
        echo "  · Línea de falla individual EXTENDIDA: pin huérfano · agente"
        echo "    sobre deprecated · JOIN agente↔modelo que miente — todo falla"
        echo "    NOMBRANDO pin+campo sin bump de REGISTRY_VERSION"
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1312→1341 · MC 13/13"
        echo "  · LO SIGUIENTE: Ola 5.3 (Q-IAC-03) — memorias y conocimiento con"
        echo "    ley: MEM-01..03 + KG-01..03 + búsqueda dirigida #13 Presidio"
        echo "    al inicio de esa sesión"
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
