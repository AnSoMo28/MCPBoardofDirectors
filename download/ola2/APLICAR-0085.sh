#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0085.sh · parche 0085 = chore(G45-masters): v9.39
# Ola 5 COMPLETA absorbida (BASE b09e9a2 = Ola 5.4 · run #98 VERDE 5/5)
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado:
#   git am OK sobre b09e9a2 (árbol == 9da4548 sandbox, byte a byte:
#   re-export md5 idéntico) · docs-only: colección pytest 1439 IDÉNTICA
#   · MC 13/13 v9.39 · arranque real build_runtime VERDE con los
#   CUATRO guardianes AI (flota · registry · memoria · RAI v1) ·
#   superficie 19/207/207 INTACTA. El parche viene PRE-COMPUESTO y
#   PINeado por md5 (749f0101392311d41fc80d3e7fe38bd5) — misma
#   entrada, mismo parche.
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

PARCHE_MD5='749f0101392311d41fc80d3e7fe38bd5'
BASE='b09e9a27f9a1519f70afe22e6330e05d575f18ed'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1439'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0085 · parche 0085 (chore(G45-masters): v9.39 — Ola 5 COMPLETA absorbida · charter G44 §5.5 cerrado en 4 pasos · LEY 12 verificada en PASO 0) · v1 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (Ola 5.4 b09e9a2 · run #98 VERDE)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0085-chore-G45-masters-v9.39-Ola-5-absorbida.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0085 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

# ── LEY 12 · el gate de vanguardia VIVE en el pipeline ──
grep -q '^vanguardia: ' "$PARCHE" || fail "LEY 12: el commit del parche NO contiene la línea 'vanguardia:' — parche de ola sin elemento único declarado, NO se aplica"
ok "LEY 12 ✓ línea 'vanguardia:' presente en el commit del parche"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || fail "job-name sin pytest $VTESTS (¿BASE inesperada?)"
ok "job-name pytest $VTESTS en BASE — el bump es docs-only: NO cambia (espejo del patrón 0080)"

grep -q "Version: 9.38 · Generación G43" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.38 — estado inesperado (¿0085 ya aplicado?)"
grep -q "Version: 9.39" "$CLUB/MASTER_BASE.md" && fail "masters ya en v9.39 — estado inesperado (¿doble aplicación?)"
ok "BASE v9.38 (masters G43) → pasará a v9.39 (G45 absorbe la Ola 5)"

# anclas de la Ola 5 completa en el árbol (los 4 pasos cerrados)
for F in "$CLUB/backend/src/club_mcp/ai/manifest.py" \
         "$CLUB/backend/src/club_mcp/ai/model_registry.py" \
         "$CLUB/backend/src/club_mcp/ai/memoria.py" \
         "$CLUB/backend/src/club_mcp/ai/rai.py" \
         "$CLUB/docs/decisions/ADR-0014-ai-manifest-guardian.md" \
         "$CLUB/docs/decisions/ADR-0015-model-registry-pinning-presupuesto.md" \
         "$CLUB/docs/decisions/ADR-0016-memoria-conocimiento-ley.md" \
         "$CLUB/docs/decisions/ADR-0017-rai-manifest-7-pilares.md"; do
  [ -f "$F" ] || fail "ancla de la Ola 5 ausente: $F"
done
ok "anclas Ola 5 COMPLETA en el árbol (manifest · model_registry · memoria · rai · ADRs 0014-0017) ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0085 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 v9.39 — verify-master-consistency.py exit 0 (superficie 19/207/207 INTACTA)'

# ── invariantes estructurales del bump G45 (belt-and-suspenders) ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "3" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠3) — revertido"; }
ok "estructura: exactamente 3 archivos (los 3 masters)"

for F in "$CLUB/MASTER_BASE.md" "$CLUB/MASTER_CHECKPOINT.md" "$CLUB/MASTER_CHECKLIST.md"; do
  grep -q "Version: 9.39 · Generación G45" "$F" || { git reset --hard -q "$BASE"; fail "$F no quedó en v9.39 — revertido"; }
done
ok "los 3 masters en v9.39 · Generación G45 (OLA 5 COMPLETA absorbida)"

YML2=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML2" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name cambió a otra cifra — el bump es docs-only"; }
ok "job-name pytest $VTESTS SIN cambio (docs-only espejo del 0080 — colección real verificada en sandbox)"

grep -q 'Q-IAC-01' "$CLUB/MASTER_CHECKPOINT.md" && grep -q 'Q-IAC-04' "$CLUB/MASTER_CHECKPOINT.md" || { git reset --hard -q "$BASE"; fail "el censo no registra Q-IAC-01..04 — revertido"; }
ok "censo CHECKPOINT: sección ERA IAC con Q-IAC-01..04 CERRADOS (runs #95-#98)"

grep -q '1439 tests PASSED' "$CLUB/MASTER_BASE.md" || { git reset --hard -q "$BASE"; fail "árbol de tests no pasó a 1439 en BASE — revertido"; }
ok "árbol de tests BASE: 1276→1439 con las 4 suites de la Ola 5 en el desglose"

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -6

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #99 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #99 · 5/5 VERDE: pytest $VTESTS IDÉNTICO (docs-only) · consistency 13/13 v9.39 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #99 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — BUMP G45 CERRADO EN TIERRA · OLA 5 ABSORBIDA EN LOS MASTERS ✓"
        echo "  · Los 3 masters en v9.39 · Generación G45: la memoria institucional"
        echo "    absorbe la era IaC COMPLETA — Q-IAC-01..04 con acta, suite y ADR"
        echo "    (0081/4bdece4 · 0082/e776b29 · 0083/bba29e4 · 0084/b09e9a2)"
        echo "  · La IA de la plataforma queda declarada al día: REGISTRADA"
        echo "    (manifest 19/207) · LIMITADA (pins+presupuesto) · con MEMORIA"
        echo "    GOBERNADA (ley de PII/linaje/TTL/KG) · EVALUABLE EN RAI (7"
        echo "    pilares × NIST AI RMF × 23 evidencias)"
        echo "  · Cuatro guardianes AI en el arranque, cada uno sellando su"
        echo "    veredicto al MISMO ledger que audita al gobierno humano"
        echo "  · Docs-only espejo: pytest 1439 IDÉNTICO · superficie 19/207/207"
        echo "  · LO SIGUIENTE: Ola 6.1 (Q-RT-01) — red-team por vectores con"
        echo "    probes OWASP LLM 2025, búsquedas dirigidas de apertura de la"
        echo "    Ola 6 definidas en la guía G45 (entregada con este arnés)"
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
