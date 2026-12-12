#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0081.sh · parche 0081 = feat(Ola5.1): Q-IAC-01
# ai.manifest + AI Guardian — el registro de agentes como hecho del gobierno
# (BASE 4645ed0 = bump G43 masters v9.38 · run #94 VERDE 5/5)
#
# v5 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado:
#   git am OK sobre 4645ed0 · pytest 1304 passed + 8 skipped = 1312
#   colectados (1276 + 36 de la suite manifest_flota) · MC 13/13 v9.38
#   exit 0 · arranque real build_runtime VERDE «AI Guardian: flota VERDE —
#   19 agentes · 207 tools · manifest v1» · ruff 1233 ≤ baseline 1282
#   (archivos nuevos en 0). El parche viene PRE-COMPUESTO y PINeado por
#   md5 (ce928311d34308e35306f8ec5e106490) — misma entrada, mismo parche.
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

PARCHE_MD5='ce928311d34308e35306f8ec5e106490'
BASE='4645ed0fcb9d0427314bc76fff117598eb159cb7'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS_OLD='1276'
VTESTS_NEW='1312'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0081 · parche 0081 (feat(Ola5.1): Q-IAC-01 — ai.manifest + AI Guardian · charter G44 §5.5 paso 5.1 · LEY 12 verificada en PASO 0) · v5 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (bump G43 4645ed0 · run #94 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0081-feat-Ola5.1-Q-IAC-01-ai-manifest-guardian.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0081 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS_OLD" || fail "job-name sin pytest $VTESTS_OLD (¿0081 ya aplicado o BASE inesperado?)"
printf '%s' "$YML" | grep -q "pytest $VTESTS_NEW" && fail "job-name ya dice pytest $VTESTS_NEW — estado inesperado (¿doble aplicación?)"
ok "job-name pytest $VTESTS_OLD en BASE → pasará a $VTESTS_NEW (+36 de la suite manifest_flota)"

grep -q "Version: 9.38 · Generación G43" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.38 — estado inesperado (¿run #94 confirmado?)"
[ -f "$CLUB/backend/alembic/versions/0023_llm_calls_prompt_evidence.py" ] || fail "ancla del 0078 ausente (alembic 0023)"
[ -f "$CLUB/backend/tests/unit/rag/test_hybrid_rrf_determinism.py" ] || fail "ancla del 0079 ausente (suite RV-2)"
ok "BASE v9.38 (run #94) + anclas 0078/0079 en el árbol ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0081 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del 5.1 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "6" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠6) — revertido"; }
ok "estructura: exactamente 6 archivos"

for F in "$CLUB/backend/src/club_mcp/ai/manifest.py" \
         "$CLUB/backend/src/club_mcp/ai/guardian.py" \
         "$CLUB/backend/tests/unit/ai/test_manifest_flota.py" \
         "$CLUB/docs/decisions/ADR-0014-ai-manifest-guardian.md"; do
  [ -f "$F" ] || { git reset --hard -q "$BASE"; fail "artefacto del 5.1 ausente: $F — revertido"; }
done
ok 'artefactos 5.1: manifest.py + guardian.py + test_manifest_flota.py + ADR-0014 ✓'

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS_NEW" || { git reset --hard -q "$BASE"; fail "job-name no pasó a pytest $VTESTS_NEW — revertido"; }
ok "job-name actualizado: pytest $VTESTS_NEW (1276+36 · colección real verificada en sandbox)"

grep -q 'verificar_flota(agentes=agents)' "$CLUB/backend/src/club_mcp/bootstrap.py" || { git reset --hard -q "$BASE"; fail 'el guardian NO está cableado en bootstrap — revertido'; }
ok 'cableado: bootstrap llama verificar_flota tras instanciar la flota (punto de composición ADR-0014 §5)'

grep -q 'MANIFEST_VERSION = 1' "$CLUB/backend/src/club_mcp/ai/manifest.py" || { git reset --hard -q "$BASE"; fail 'MANIFEST_VERSION ausente — revertido'; }
ok "manifest v1 declarado (bump obligatorio en todo edit — el guardian nombra el diff)"

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -8

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #95 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #95 · 5/5 VERDE: pytest $VTESTS_NEW (1276+36) · consistency 13/13 v9.38 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #95 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 5.1 CERRADA EN TIERRA · Q-IAC-01 ✓"
        echo "  · El registro de agentes es un HECHO DEL GOBIERNO: manifest v1 con"
        echo "    sha256 + veredicto veredicto_flota sellable al ledger de Ola 4"
        echo "    (nadie abre un segundo libro — hereda cadena + Merkle + bundle)"
        echo "  · Línea de falla INDIVIDUAL: editar una entrada sin bump de"
        echo "    MANIFEST_VERSION falla NOMBRANDO agente+campo+tool (incluida la"
        echo "    mutación silenciosa de un approval level)"
        echo "  · default-DENY: agente fantasma no existe para el gobierno · agente"
        echo "    del manifest ausente = censo que miente · fail-closed en Spec"
        echo "  · Taxonomía F35 formalizada: 6 agente_llm / 13 workflow_datos"
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1276→1312 · MC 13/13"
        echo "  · LO SIGUIENTE: Ola 5.2 (Q-IAC-02) — pinning de modelos +"
        echo "    presupuesto por request + promoción como veredicto sellado"
        echo "    (búsqueda dirigida #7 MLflow al inicio de esa sesión)"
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
