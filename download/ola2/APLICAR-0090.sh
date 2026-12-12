#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0090.sh · parche 0090 = chore(H-4): ci dispara sobre master
# (BASE 4b33934 = Ola 6.4 Q-EV-02 · run #103 VERDE 5/5 — era IaC cerrada)
#
# Errata de integración PRE-merge: sin este parche, el H-4 sube la era
# IaC entera a master SIN disparar CI (master nunca estuvo en los
# triggers del workflow). Con él, el FF del MERGE-H4.sh dispara el
# MISMO CI (5 jobs) sobre la línea principal.
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco de github @ 4b33934 → git am OK · YAML válido
#   (push [audit/**, master] · pr [audit/**, main, master]) · MC 13/13
#   v9.40 intacto (el parche NO toca masters — errata de integración,
#   mismo criterio que 0003/0014: sin bump) · riesgo cero para la era
#   (nadie aserta los triggers — verificado contra MC y suites).
#   Parche PINeado por md5 (be37cd7a9f3c82e13128a3d607f79bde).
#
# Este parche NO lleva 'vanguardia:' — no es un paso de ola, es
# infraestructura de integración (la LEY 12 rige los pasos de ola; las
# erratas ci.yml-only tienen precedente G19.1/G20.1 sin bump).
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='be37cd7a9f3c82e13128a3d607f79bde'
BASE='4b339342450611e39d55b7305d0c5602b3c84732'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0090 · parche 0090 (chore(H-4): ci dispara sobre master · errata de integración pre-merge · run #104 esperado) · v1 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (Ola 6.4 4b33934 · run #103 VERDE — era IaC cerrada)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0090-chore-H4-ci-dispara-sobre-master.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0090 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo (no copiar/pegar)'
ok "parche LF puro"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "branches: \[audit/\*\*\]" || fail "el ci.yml de BASE no tiene el trigger audit/** esperado"
printf '%s' "$YML" | grep -q "branches: \[audit/\*\*, master\]" && fail "el ci.yml YA tiene master en los triggers — estado inesperado (¿0090 ya aplicado?)"
ok "ci.yml de BASE con trigger audit/**-only → master se agrega con el parche"

grep -q "Version: 9.40" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.40 — estado inesperado (se espera era IaC cerrada)"
grep -q 'PUERTO_VERSION = 2' "$CLUB/backend/src/club_mcp/gobierno/puerto_evidencia.py" || fail "PUERTO_VERSION 2 ausente — BASE no es la era cerrada"
ok "BASE = era IaC cerrada (masters v9.40 · puerto v2) — este parche es la errata pre-merge"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0090 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── YAML válido ANTES de pushear (un workflow roto mataría el CI de la era) ──
if ! "$PY" -c "
import yaml
d = yaml.safe_load(open('.github/workflows/ci.yml', encoding='utf-8'))
on = d.get('on', d.get(True))
assert on['push']['branches'] == ['audit/**', 'master'], on['push']
assert on['pull_request']['branches'] == ['audit/**', 'main', 'master'], on['pull_request']
print('triggers: push', on['push']['branches'], '· pr', on['pull_request']['branches'])
" 2>/dev/null; then
  git reset --hard -q "$BASE"
  fail 'ci.yml no parsea o los triggers no quedaron como corresponde — revertido a BASE'
fi
ok 'ci.yml YAML válido · push [audit/**, master] · pr [audit/**, main, master]'

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 v9.40 — verify-master-consistency.py exit 0 (intacto: este parche no toca masters)'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "1" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠1) — revertido"; }
ok "estructura: exactamente 1 archivo (.github/workflows/ci.yml · errata de integración)"

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #104 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #104 · 5/5 VERDE (idéntico al #103: el parche solo toca triggers, no código)"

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
    echo "$i/20 · esperando que arranque el run (run #104 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — MASTER LISTO PARA EL MERGE H-4 ✓"
        echo "  · El workflow ahora dispara sobre push a master: el"
        echo "    fast-forward de la era IaC (MERGE-H4.sh) correrá el"
        echo "    MISMO CI (5 jobs · MC 13/13 v9.40 · pytest 1568 ·"
        echo "    smoke · ruff · mypy) sobre la línea principal."
        echo "  · master deja de ser la rama sin pipeline (ningún"
        echo "    workflow corrió sobre master en toda la historia del"
        echo "    repo — f11d8e7 no tenía ni workflow en la raíz)."
        echo "  · Siguiente paso (decisión del propietario):"
        echo "      bash download/ola2/MERGE-H4.sh"
        echo "    — fast-forward PURO por construcción (master es"
        echo "    ancestro estricto de audit/p2c3: 152+ commits, 0"
        echo "    divergencia, sin conflictos posibles)."
        echo "  · estado: remoto ${NUEVO:0:7} · audit/p2c3 v9.40 · triggers [audit/**, master]"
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
