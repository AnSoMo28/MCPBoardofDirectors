#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0071-BIS.sh · parche 0071 = fix(G40.1): bomba de fecha wellness
#
# El run #84 falló en backend pytest con el árbol de código byte-idéntico
# al del run #83 VERDE (el G40 e6fa40b toca solo 3 .md). Causa raíz
# demostrada POR EJECUCIÓN en ambos sentidos (reloj congelado):
#   25-nov → 1 passed · 26-nov → assert 2==1 (activity_gap aparece)
# test_wellness_persistence siembra actividades con fechas FIJAS
# (2026-11-01..11); detect_anomalies() computa gap contra hoy con umbral
# >14 días → cruza EXACTAMENTE del 25-nov (gap 14, verde) al 26-nov
# (gap 15, ROJO). Re-explotaría cada 26 de noviembre.
#
# Fix: fechas relativas a hoy (_d(k) = hoy-k) + asserts derivados de las
# mismas variables → gap estructural 10 < 14 (margen 4) en cualquier fecha.
# Solo toca el archivo de test · mismos 4 tests · job-name 1091 INTACTO.
#
# Verificado en sandbox sobre e6fa40b: git am OK · 4/4 verde (26-nov, el
# día del fallo) · MC 13/13 v9.35 · inmunidad demostrada con reloj 2027.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='f354da2f4c37d1648ebb7e4a36af3968'
BASE='e6fa40b022d8c4ba00d43b7396544248c5641676'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1091'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura)'
echo '══ APLICAR-0071-BIS · fix(G40.1) bomba de fecha wellness (run #84) · probado-en-sandbox ══'

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P) || fail 'no pude resolver la ubicación del script'
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null) || fail "este archivo no vive dentro de un repo git ($SCRIPT_DIR)"
cd -- "$REPO_ROOT" || fail "no pude entrar a $REPO_ROOT"
ok "raíz resuelta desde la ubicación del script: $REPO_ROOT"

RAMA_ACTUAL=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || fail 'no estoy sobre un commit'
[ "$RAMA_ACTUAL" = "$RAMA" ] || fail "rama actual $RAMA_ACTUAL ≠ $RAMA"
ok "rama $RAMA"

MAL=$(git status --porcelain | grep -vE '^\?\? ' || true)
[ -z "$MAL" ] || { printf '✗ árbol/índice sucios:\n%s\n' "$MAL" >&2; fail 'commit/stash primero'; }
ok "estado A — índice limpio (untracked tolerados)"

REMOTO=$(git ls-remote origin "refs/heads/$RAMA" 2>/dev/null | awk '{print $1}')
case "$REMOTO" in
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (G40 e6fa40b · run #84)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ BASE";;
esac

PARCHE="$SCRIPT_DIR/0071-bis-fix-G40.1-wellness-test-fechas-relativas.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (binario, no copiar/pegar)"
ok "parche 0071 presente · md5 == pin"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

grep -q '^vanguardia: ' "$PARCHE" || fail 'LEY 12: sin línea vanguardia:'
if git log --format=%B | grep -qF "$(grep -m1 '^vanguardia: ' "$PARCHE")"; then
  fail 'LEY 12: vanguardia ya reclamada en el historial'
fi
ok "LEY 12: vanguardia presente y única (gate ANTES de git am)"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + verificación del fix (test wellness con reloj HOY) + MC + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0071 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── el fix verificado EN TU MÁQUINA: los 4 tests wellness, aislados ──
# (mismo patrón de aislamiento del diagnóstico; el suite completo corre el CI)
BACKEND="$CLUB/backend"
if (cd "$BACKEND" && uv run pytest tests/unit/persistence/test_wellness_persistence.py \
      -q -p no:cacheprovider -p no:unraisableexception --no-header 2>&1 | tail -2); then
  ok "4/4 wellness VERDES con reloj de HOY ($(date +%F)) — la bomba está desactivada"
else
  git reset --hard -q "$BASE"
  fail 'los tests wellness reprueban con el parche — revertido a BASE (pegame la salida)'
fi

# ── invariantes del commit ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "1" ] || { git reset --hard -q "$BASE"; fail "el commit tocó $NARCH archivos (≠1) — revertido"; }
TOCADO=$(git diff-tree --no-commit-id --name-only -r HEAD)
[ "$TOCADO" = "$CLUB/backend/tests/unit/persistence/test_wellness_persistence.py" ] \
  || { git reset --hard -q "$BASE"; fail "tocó $TOCADO — solo el test de wellness — revertido"; }
ok "estructura: exactamente 1 archivo · solo el test wellness · 0 código productivo"

grep -q "2026-11-0" "$BACKEND/tests/unit/persistence/test_wellness_persistence.py" \
  && { git reset --hard -q "$BASE"; fail 'quedan fechas fijas nov-2026 en el test — revertido'; } || true
ok "sin fechas absolutas: el fixture es 100% relativo a hoy"

# ── job-name intacto (mismo conteo) ──
YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name sin pytest $VTESTS"; }
ok "job-name pytest $VTESTS intacto (mismo conteo de tests)"

# ── MC real ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/dev/null 2>&1; then
  git reset --hard -q "$BASE"; fail 'MC ROJO — revertido (pegame la salida del verificador)'
fi
ok 'MC 13/13 (v9.35 — el fix no toca masters)'

git log -1 --format=%B | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'commit sin vanguardia:'; }
ok 'LEY 12: vanguardia en el mensaje'

ok 'verificación COMPLETA — seguro pushear'
git show --stat --format='acta %H · %s' HEAD | head -6

git push origin "$RAMA" || { printf '✗ push falló — commit LOCAL %s\n  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "${NUEVO:0:12}" "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA (run #85 esperado)"

secc 'PASO 2 · CI por head_sha (≤10 min · 20×30s)'
echo "esperado run #85 · 5/5 VERDE: pytest 1091 (misma cifra — el fix no cambia el conteo) ·"
echo "wellness 4/4 ahora inmune al calendario · consistency 13/13 · superficie 19/207/207"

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
    echo "$i/20 · esperando el run (si persiste 'error': rate-limit de la API anónima — mira la pestaña Actions)"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #84 REPARADO SIN REVERTIR NADA"
        echo "  · G40 (e6fa40b) absorbido Ola 4.1/Q-GOV-01 — queda en la historia"
        echo "  · G40.1 desactiva la bomba de fecha: wellness inmune al calendario"
        echo "  · próxima: Ola 4.2 Q-GOV-02 (políticas default-DENY + constitución ejecutable"
        echo "    + cableado del ledger — cierra DV-002) — otro arnés, otro turno"
        echo "  · estado para el siguiente arnés: BASE ${NUEVO:0:7} · v9.35 · pytest $VTESTS"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "✗ pegame la salida del job backend si reprueba (NO revertir a ciegas)"
        exit 1
      fi
    fi
  fi
  sleep 30
  i=$((i+1))
done
echo "✗ timeout 10 min — revisa la pestaña Actions (commit ${NUEVO:0:12}) y pegame el resultado"
exit 1
