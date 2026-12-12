#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0083.sh · parche 0083 = feat(Ola5.3): Q-IAC-03
# memorias y conocimiento con ley — la memoria del error como
# ciudadana del ledger (BASE e776b29 = Ola 5.2 · run #96 VERDE 5/5)
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado:
#   git am OK sobre e776b29 (árbol == 1c79793 sandbox) · pytest 1391
#   passed + 8 skipped = 1399 colectados (1341 + 58 de la suite
#   memoria) · MC 13/13 v9.38 · exit 0 · arranque real build_runtime
#   VERDE con los TRES guardianes («flota VERDE — 19 agentes · 207
#   tools · manifest v1» + «modelos v1: registry VERDE» + «memoria
#   v1: política VERDE — 8 clases de conocimiento con ley · PII
#   vetada · linaje obligatorio») · ruff global 1228 ≤ baseline 1282
#   (archivos nuevos en 0). El parche viene PRE-COMPUESTO y PINeado
#   por md5 (7519b7f472a6442074292837487223fe) — misma entrada, mismo
#   parche.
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

PARCHE_MD5='7519b7f472a6442074292837487223fe'
BASE='e776b297ca2c4a6ababaec18beb777c5ef395fbf'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS_OLD='1341'
VTESTS_NEW='1399'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0083 · parche 0083 (feat(Ola5.3): Q-IAC-03 — memorias y conocimiento con ley · charter G44 §5.5 paso 5.3 · LEY 12 verificada en PASO 0) · v1 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (Ola 5.2 e776b29 · run #96 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0083-feat-Ola5.3-Q-IAC-03-memorias-conocimiento-ley.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0083 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS_OLD" || fail "job-name sin pytest $VTESTS_OLD (¿0083 ya aplicado o BASE inesperada?)"
printf '%s' "$YML" | grep -q "pytest $VTESTS_NEW" && fail "job-name ya dice pytest $VTESTS_NEW — estado inesperado (¿doble aplicación?)"
ok "job-name pytest $VTESTS_OLD en BASE → pasará a $VTESTS_NEW (+58 de la suite memoria)"

grep -q "Version: 9.38 · Generación G43" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.38 — estado inesperado (¿run #94/#95 confirmados?)"
[ -f "$CLUB/backend/src/club_mcp/ai/model_registry.py" ] || fail "ancla del 0082 ausente (ai/model_registry.py)"
[ -f "$CLUB/backend/tests/unit/ai/test_model_registry.py" ] || fail "ancla del 0082 ausente (suite model_registry)"
[ -f "$CLUB/docs/decisions/ADR-0015-model-registry-pinning-presupuesto.md" ] || fail "ancla del 0082 ausente (ADR-0015)"
[ -f "$CLUB/backend/src/club_mcp/ai/manifest.py" ] || fail "ancla del 0081 ausente (ai/manifest.py)"
ok "BASE v9.38 (runs #94-#96) + anclas 0081/0082 en el árbol ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0083 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del 5.3 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "5" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠5) — revertido"; }
ok "estructura: exactamente 5 archivos"

for F in "$CLUB/backend/src/club_mcp/ai/memoria.py" \
         "$CLUB/backend/tests/unit/ai/test_memoria.py" \
         "$CLUB/docs/decisions/ADR-0016-memoria-conocimiento-ley.md"; do
  [ -f "$F" ] || { git reset --hard -q "$BASE"; fail "artefacto del 5.3 ausente: $F — revertido"; }
done
ok 'artefactos 5.3: memoria.py + test_memoria.py + ADR-0016 ✓'

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS_NEW" || { git reset --hard -q "$BASE"; fail "job-name no pasó a pytest $VTESTS_NEW — revertido"; }
ok "job-name actualizado: pytest $VTESTS_NEW (1341+58 · colección real verificada en sandbox)"

grep -q 'verificar_memoria()' "$CLUB/backend/src/club_mcp/bootstrap.py" || { git reset --hard -q "$BASE"; fail 'el guardian de memoria NO está cableado en bootstrap — revertido'; }
ok 'cableado: bootstrap llama verificar_memoria tras los guardianes de flota y registry (punto de composición ADR-0016 §6)'

grep -q 'MEMORIA_VERSION = 1' "$CLUB/backend/src/club_mcp/ai/memoria.py" || { git reset --hard -q "$BASE"; fail 'MEMORIA_VERSION ausente — revertido'; }
grep -q 'KG_VERSION = 1' "$CLUB/backend/src/club_mcp/ai/memoria.py" || { git reset --hard -q "$BASE"; fail 'KG_VERSION ausente — revertido'; }
ok "política de memoria v1 + política KG v1 declaradas (bump obligatorio en todo edit — el guardian nombra el diff)"

grep -q 'AUTOR_ARNES' "$CLUB/backend/src/club_mcp/ai/memoria.py" || { git reset --hard -q "$BASE"; fail 'MEM-03 sin autores restringidos — revertido'; }
ok 'MEM-03: solo el arnés/veredicto escribe la memoria del error (F03 — la falsa reflexión como vector)'

grep -q 'UY_CEDULA' "$CLUB/backend/src/club_mcp/ai/memoria.py" || { git reset --hard -q "$BASE"; fail 'detector PII sin reconocedores UY — revertido'; }
ok 'MEM-02: detector PII determinista con reconocedores del contexto uruguayo (doctrina Presidio #13, sin dependencia)'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -8

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #97 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #97 · 5/5 VERDE: pytest $VTESTS_NEW (1341+58) · consistency 13/13 v9.38 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #97 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 5.3 CERRADA EN TIERRA · Q-IAC-03 ✓"
        echo "  · La memoria del error es CIUDADANA DEL LEDGER: cada lección"
        echo "    lleva autor (arnés/veredicto, JAMÁS el agente) + época + hash"
        echo "    del evento fuente; sin linaje verificable NO entra al"
        echo "    contexto (default-DENY aplicado a la memoria)"
        echo "  · MEM-02 PII prohibida en memoria permanente: detector"
        echo "    determinista (doctrina Presidio #13) con reconocedores UY"
        echo "    (cédula · RUT · +598) · rechazo fail-closed nombrando"
        echo "    entidad+span · redacción NO reversible"
        echo "  · Capas con TTL (F38 MemGPT): trabajo/episódica/error con"
        echo "    presupuesto de caracteres · expiración perezosa por último"
        echo "    acceso — la memoria sirve a la tarea, no la desplaza"
        echo "  · KG con ley: las 8 categorías VIVAS del RAG con nivel mínimo"
        echo "    + retención declarados (POLITICA_KG v1) — legal confidential"
        echo "    · hr/compliance restricted · categoría sin ley = fallo CI"
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1341→1399 · MC 13/13"
        echo "  · LO SIGUIENTE: Ola 5.4 (Q-IAC-04) — rai.manifest 7 pilares +"
        echo "    evaluación de gobernanza de IA, búsquedas dirigidas #15 EU"
        echo "    AI Act + #24 GenAI-PII al inicio de esa sesión"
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
