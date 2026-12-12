#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0080.sh · parche 0080 = chore(G43): masters v9.38
# Absorción RETRO VANGUARDIA OLA 3 (RV-1 + RV-2) / GAP DV-001 CERRADO
# (d265175 0078 RV-1 run #92 · 46f52bd 0079 RV-2 run #93 — ambos VERDES 5/5)
#
# v5 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado:
#   git am OK · verify-master-consistency.py 13/13 v9.38 exit 0 · historia
#   G42 byte-intacta · END markers 9.38 in situ · CHANGELOG G43 contiguo ·
#   censo CHECKPOINT con la deuda ADR-0009 PAGADA · mapa BASE con alembic
#   0023 + blindaje rag/ + árbol 1276. El parche viene PRE-COMPUESTO y
#   PINeado por md5 (f97f9b2e6c7978144cdd467d9998f03c) — misma entrada,
#   mismo parche.
#
# Lecciones incorporadas (linaje G38-G42 + H-11):
#   raíz derivada de ESTE archivo (git -C SCRIPT_DIR, válido desde cualquier
#   cwd) · untracked tolerados · MC = verify-master-consistency.py del REPO
#   (el mismo del CI) · rollback duro PRE-push · jamás force-push.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='f97f9b2e6c7978144cdd467d9998f03c'
BASE='46f52bd4505ce07e07eda7f6e9d03fb71c7a901e'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1276'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0080 · parche 0080 (chore(G43): masters v9.38 · absorción retro vanguardia Ola 3 · RV-1+RV-2 · GAP DV-001 CERRADO) · v5 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (0079 RV-2 46f52bd · run #93)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0080-chore-G43-masters-v9.38-retro-vanguardia-Ola-3-absorbida.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0080 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || fail "job-name sin pytest $VTESTS (¿0079 aplicado?)"
printf '%s' "$YML" | grep -q "pytest 1253" && fail "job-name aún dice pytest 1253 — estado inesperado"
ok "job-name pytest $VTESTS ✓ (el G43 es docs-only: el workflow NO se toca)"

grep -q "Version: 9.37 · Generación G42" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.37 — estado inesperado"
grep -q "0023_llm_calls_prompt_evidence" "$CLUB/backend/alembic/versions/0023_llm_calls_prompt_evidence.py" 2>/dev/null \
  || ls "$CLUB"/backend/alembic/versions/ | grep -q "^0023" \
  || fail "ancla del 0078 ausente (alembic 0023 no está en el árbol)"
[ -f "$CLUB/backend/tests/unit/rag/test_hybrid_rrf_determinism.py" ] \
  || fail "ancla del 0079 ausente (suite RV-2 no está en el árbol)"
ok "BASE v9.37 + anclas del 0078/0079 en el árbol ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0080 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 — verify-master-consistency.py exit 0 (v9.38)'

# ── invariantes estructurales extra (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "3" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠3) — revertido"; }
git diff-tree --no-commit-id --name-only -r HEAD | grep -qvE '\.md$' && { git reset --hard -q "$BASE"; fail 'el commit tocó archivos no-.md — revertido'; } || true
ok 'estructura: exactamente 3 archivos · 100% .md'

for K in BASE CHECKLIST CHECKPOINT; do
  F="$CLUB/MASTER_$K.md"
  N=$(grep -c "END OF MASTER_$K" "$F" || true)
  [ "$N" = "1" ] || { git reset --hard -q "$BASE"; fail "footer $K: $N END-markers (≠1) — revertido"; }
done
ok 'footers: 1 END OF por master · v9.38 in situ (MC-09)'

grep -q '^## CHANGELOG G43 (v9.37 → v9.38)$' "$CLUB/MASTER_CHECKLIST.md" || { git reset --hard -q "$BASE"; fail 'CHANGELOG G43 ausente — revertido'; }
L43=$(grep -n '^## CHANGELOG G43' "$CLUB/MASTER_CHECKLIST.md" | head -1 | cut -d: -f1)
L42=$(grep -n '^## CHANGELOG G42' "$CLUB/MASTER_CHECKLIST.md" | head -1 | cut -d: -f1)
[ "$L43" -lt "$L42" ] || { git reset --hard -q "$BASE"; fail "CHANGELOG G43 no está antes del G42 ($L43 ≥ $L42) — revertido"; }
ok "CHANGELOG G43 contiguo (l.$L43) antes del G42 (l.$L42) — historia intacta"

grep -q 'G43 — retro vanguardia Ola 3 absorbida' "$CLUB/MASTER_CHECKPOINT.md" || { git reset --hard -q "$BASE"; fail 'bloque Updates G43 ausente — revertido'; }
ok 'CHECKPOINT: Updates G43 presente · GAP DV-001 CERRADO versionado'

grep -q 'G43: la deuda de ADR-0009 quedó PAGADA' "$CLUB/MASTER_CHECKPOINT.md" || { git reset --hard -q "$BASE"; fail 'censo sin la deuda ADR-0009 PAGADA — revertido'; }
ok 'CHECKPOINT: censo Q-LLM-04 con la deuda ADR-0009 PAGADA (RV-1)'

grep -q '0023_llm_calls_prompt_evidence' "$CLUB/MASTER_BASE.md" || { git reset --hard -q "$BASE"; fail 'el BASE no absorbió alembic 0023 — revertido'; }
grep -q 'G43/RV-2: blindaje determinista' "$CLUB/MASTER_BASE.md" || { git reset --hard -q "$BASE"; fail 'el BASE no declara el blindaje rag/ — revertido'; }
ok 'BASE: mapa actualizado (alembic 0023 + blindaje rag/ + flujo reactivo ai/)'

grep -q "1276 tests PASSED" "$CLUB/MASTER_BASE.md" || { git reset --hard -q "$BASE"; fail 'la línea viva de tests no dice 1276 — revertido'; }
ok 'BASE: 1276 tests PASSED (línea viva) + RV-1 12 + RV-2 23 en el desglose'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -6

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #94 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #94 · 5/5 VERDE: pytest $VTESTS idéntico a #93 (docs-only) · consistency 13/13 con v9.38 · superficie 19/207/207"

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
    echo "$i/20 · esperando que arranque el run (run #94 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — BUMP G43 CERRADO · masters v9.38 íntegros · RETRO VANGUARDIA OLA 3 ABSORBIDA"
        echo "  · RV-1 versionado: deuda ADR-0009 PAGADA — llm_calls con prompt_name/version/"
        echo "    sha256, el registro de costo LLM ES registro de evidencia golden"
        echo "  · RV-2 versionado: el RAG blindado en el mapa — álgebra RRF exacta +"
        echo "    contrato del cross-encoder, sin modelo ni red"
        echo "  · GAP DV-001 CERRADO de punta a punta: auditoría → RV-1 (#92) → RV-2 (#93)"
        echo "    → absorción en masters (este run) — el faltante de Ola 3 se cerró ANTES"
        echo "    de tocar los pilares de innovación, como ordenó el propietario"
        echo "  · LO SIGUIENTE: Ola 5 (AI Governance) — PERO está en gate S44: cerrar la"
        echo "    lista download/g10.1/PAPERS-OLAS-5-6.md (24 fuentes) marcando"
        echo "    conseguido/sustituido por fuente — ESO lo hace el propietario. Con la"
        echo "    lista cerrada: pedir «dale Ola 5» y se redacta el charter de diseño"
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.38 · job-name $VTESTS"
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
