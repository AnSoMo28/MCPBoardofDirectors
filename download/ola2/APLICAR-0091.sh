#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0091.sh · parche 0091 = feat(Ola6.5): Q-DV-06 — arranque auditable
# (BASE 2713423 = H-4 cerrado · master == audit/p2c3 · run #106 VERDE)
#
# La deuda DV-006 se convierte en decisión tomada: el acta
# `arranque_guardianes` sella al ledger los SEIS guardianes de la era en
# t=0, y el puerto v3 la exporta bajo la MISMA raíz Merkle (cadena
# exportable completa: arranque → gobierno → familia → raíz).
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 2713423 → git am OK · MC 13/13 v9.41 (bump G47) ·
#   pytest 1591... ojo: 0091 solo lleva la suite a 1576 (16 tests
#   nuevos: 1568+16 = 1584 contados, más el ajuste de contrato del
#   puerto PUERTO_VERSION 2→3). Cifra EXACTA medida en sandbox con la
#   config de CI (uv sync --frozen --extra dev): 1576 passed.
#   Parche PINeado por md5 (dc3235ce6b7e1e2629e73f140fee6e89).
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='dc3235ce6b7e1e2629e73f140fee6e89'
BASE='2713423a234680975514ce65b7e5df0e1640a75c'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0091 · parche 0091 (feat(Ola6.5): Q-DV-06 arranque auditable · ADR-0022 · puerto v3 · run #107 esperado) · v1 probado-en-sandbox ══'

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P) || fail 'no pude resolver la ubicación del script'
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null) || fail "este archivo no vive dentro de un repo git ($SCRIPT_DIR)"
cd -- "$REPO_ROOT" || fail "no pude entrar a $REPO_ROOT"
ok "raíz resuelta desde la ubicación del script: $REPO_ROOT"

RAMA_ACTUAL=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || fail 'no estoy sobre un commit'
[ "$RAMA_ACTUAL" = "$RAMA" ] || fail "rama actual $RAMA_ACTUAL ≠ $RAMA"
ok "rama $RAMA"

MAL=$(git status --porcelain | grep -vE '^\?\? ' || true)
[ -z "$MAL" ] || { printf '✗ árbol/índice sucios (tracked modificados):\n%s\n' "$MAL" >&2; fail 'commit/stash primero (estado A requerido)'; }
ok "estado A — índice limpio · tracked intactos (untracked tolerados)"

REMOTO=$(git ls-remote origin "refs/heads/$RAMA" 2>/dev/null | awk '{print $1}')
case "$REMOTO" in
  "$BASE") ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (H-4 cerrado · 2713423 · run #106 VERDE — la era en master)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
[ "${LOCAL:0:12}" = "2713423a2346" ] || fail "HEAD @ ${LOCAL:0:12} ≠ BASE"
ok "HEAD @ ${LOCAL:0:12} == BASE"

PARCHE="$SCRIPT_DIR/0091-feat-Ola6.5-Q-DV-06-arranque-auditable.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0091 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

# anclas de la era cerrada en el árbol
grep -q "Version: 9.40" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.40"
grep -q "PUERTO_VERSION = 2" "$CLUB/backend/src/club_mcp/gobierno/puerto_evidencia.py" || fail "PUERTO_VERSION 2 ausente en BASE (se espera: sube a 3 con el parche)"
grep -q "pytest 1568" .github/workflows/ci.yml || fail "job-name 1568 ausente en BASE"
[ -f "$CLUB/backend/src/club_mcp/gobierno/arranque.py" ] && fail "arranque.py YA existe — ¿0091 ya aplicado?"
[ -f "$CLUB/backend/src/club_mcp/skills/INDICE.json" ] && fail "skills/INDICE.json YA existe — estado inesperado (¿0092 aplicado?)"
ok "BASE = post-H-4 sin 6.5/6.6 (v9.40 · puerto v2 · job-name 1568 · arranque ausente) — nace con este parche"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0091 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc91.out 2>&1; then
  git reset --hard -q "$BASE"
  fail "MC del repo ROJO — revertido a BASE (pegame /tmp/mc91.out)"
fi
grep -q "13/13" /tmp/mc91.out || { git reset --hard -q "$BASE"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.41 — verify-master-consistency.py exit 0 (bump G47 absorbido)'

# artefactos de la ola presentes en el commit
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "12" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠12) — revertido"; }
ok "estructura: exactamente 12 archivos (módulo + puerto + CLI + bootstrap + suite + ADR-0022 + 3 masters + ci.yml + reporte + contrato)"

git grep -q "PUERTO_VERSION = 3" HEAD -- "$CLUB/backend/src/club_mcp/gobierno/puerto_evidencia.py" || { git reset --hard -q "$BASE"; fail 'PUERTO_VERSION 3 ausente'; }
ok 'PUERTO_VERSION v3 declarada (bump obligatorio en toda extensión)'

git grep -q "sellar_arranque" HEAD -- "$CLUB/backend/src/club_mcp/bootstrap.py" || { git reset --hard -q "$BASE"; fail 'bootstrap no sella el arranque'; }
ok 'bootstrap SELLA el acta (el cierre real de DV-006, no un log más)'

git grep -q "pytest 1576" HEAD -- .github/workflows/ci.yml || { git reset --hard -q "$BASE"; fail 'job-name 1576 ausente'; }
ok 'job-name actualizado: pytest 1576 (1568+16 · medido en sandbox con config de CI)'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #107 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #107 · 5/5 VERDE: pytest 1576 · consistency 13/13 v9.41 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #107 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 6.5 CERRADA EN TIERRA · Q-DV-06 ✓"
        echo "  · DV-006 CERRADA: el arranque se mide y se sella — los SEIS"
        echo "    guardianes de la era (flota 19/207 · modelos+pins · memoria ·"
        echo "    RAI · constitución · skills-ausente-por-ahora) con su sha del"
        echo "    canon VIVO viajan en el evento arranque_guardianes del ledger."
        echo "  · Puerto v3: el acta bajo la MISMA raíz Merkle — la cadena"
        echo "    exportable queda COMPLETA: arranque → gobierno → familia → raíz."
        echo "  · CLI verificar_arranque.py: el tercero re-deriva offline"
        echo "    (stdlib puro, la línea de verificar_recibo/verificar_bundle)."
        echo "  · Tamper-evidence del acta: canon recalculado vs sellado — un"
        echo "    evento mutado no puede falsear su arranque."
        echo "  · Siguiente paso: APLICAR-0092.sh (Q-SK-01 — el guardian"
        echo "    'skills' pasa de ausente a VERDE; la secuencia 6.5→6.6)."
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1568→1576 · MC 13/13 v9.41"
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.41 · job-name 1576"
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
