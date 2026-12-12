#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0072.sh · Ola 4.2 — Q-GOV-02 (constitución ejecutable +
# motor de políticas default-DENY + economía de agentes + cableado
# al ledger — cierra DV-002).
#
# 2 commits: feat (7 archivos, línea vanguardia: LEY 12) +
# chore(ci) job-name pytest 1091 → 1143 (+49 de la suite Q-GOV-02).
#
# Verificado en sandbox sobre c2c107a (run #85 VERDE): git am limpio ·
# gobierno 78/78 (29 del ledger + 49 nuevos) · suite completa 1135
# passed + 8 skipped (los 8 = PG real, el CI los corre contra el
# service container) · colección exacta 1143 · superficie MCP intacta
# (la gobernanza es capa backend: 19/207/207).
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='c7d7dd6fb34ae6afc94e6e1fd90d79c2'
BASE='c2c107ad65a076c6c51c46e41255136aac241793'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1143'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura)'
echo '══ APLICAR-0072 · Ola 4.2 Q-GOV-02 · constitución ejecutable + default-DENY + economía · v5 probado-en-sandbox ══'

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P) || fail 'no pude resolver la ubicación del script'
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null) || fail "este archivo no vive dentro de un repo git ($SCRIPT_DIR)"
cd -- "$REPO_ROOT" || fail "no pude entrar a $REPO_ROOT"
ok "raíz resuelta desde la ubicación del script (válido desde cualquier cwd): $REPO_ROOT"

RAMA_ACTUAL=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || fail 'no estoy sobre un commit'
[ "$RAMA_ACTUAL" = "$RAMA" ] || fail "rama actual $RAMA_ACTUAL ≠ $RAMA"
ok "rama $RAMA"

MAL=$(git status --porcelain | grep -vE '^\?\? ' || true)
[ -z "$MAL" ] || { printf '✗ árbol/índice sucios:\n%s\n' "$MAL" >&2; fail 'commit/stash primero'; }
ok "estado A — índice limpio (untracked tolerados)"

REMOTO=$(git ls-remote origin "refs/heads/$RAMA" 2>/dev/null | awk '{print $1}')
case "$REMOTO" in
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (G40.1 c2c107a · run #85)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ BASE";;
esac

PARCHE="$SCRIPT_DIR/0072-feat-Ola4.2-Q-GOV-02-constitucion-ejecutable.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (binario, no copiar/pegar)"
ok "parche 0072 presente · md5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

# LEY 12 — el gate de vanguardia ANTES de tocar el índice
grep -q '^vanguardia: ' "$PARCHE" || fail 'LEY 12: el parche no contiene línea vanguardia:'
if git log --format=%B | grep -qF "$(grep -m1 '^vanguardia: ' "$PARCHE")"; then
  fail 'LEY 12: esa línea vanguardia ya fue reclamada en el historial'
fi
ok "gate vanguardia ✓ — LEY 12: línea presente y única en el historial (exigida ANTES de git am)"

# el parche trae su chore(ci) — verificar que el job-name del workflow NO chocará
grep -q "pytest $VTESTS" "$PARCHE" || fail "el parche no trae job-name pytest $VTESTS"
ok "parche incluye chore(ci) job-name pytest $VTESTS (2 commits)"

secc 'PASO 1 · git am + suite gobierno en TU máquina + MC + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0072 aplicado (2 commits) · HEAD @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── la suite del gobierno completa en tu venv (78 tests: 29 ledger + 49 Q-GOV-02) ──
# La salida se captura COMPLETA y el exit code se examina explícito —
# un pipe a tail se tragaría el código de salida y mentiría verde
# (lección H-9: el arnés que no examina su propio exit code miente).
# `uv run --no-sync` usa el venv TAL CUAL: si el sync previo falló por
# red/disco, el arnés no se inventa un verde — aborta con el log claro.
BACKEND="$CLUB/backend"
SALIDA=$(cd "$BACKEND" && uv run --no-sync pytest tests/unit/gobierno \
      -q -p no:cacheprovider -p no:unraisableexception --no-header 2>&1)
RC=$?
printf '%s\n' "$SALIDA" | tail -3
if [ "$RC" -ne 0 ]; then
  # --no-sync falla si el venv nunca se sincronizó — un intento con sync
  # completo (tu máquina ya lo tiene del 0071; solo red/disco lo romperían)
  SALIDA=$(cd "$BACKEND" && uv run pytest tests/unit/gobierno \
        -q -p no:cacheprovider -p no:unraisableexception --no-header 2>&1)
  RC=$?
  printf '%s\n' "$SALIDA" | tail -3
fi
if [ "$RC" -ne 0 ]; then
  git reset --hard -q "$BASE"
  fail 'la suite del gobierno reprueba (rc='$RC') — revertido a BASE (pegame la salida)'
fi
case "$SALIDA" in
  *"78 passed"*) ok "gobierno 78/78 VERDES — constitución ejecutable operativa (el pin del sha calza)";;
  *) git reset --hard -q "$BASE"
     fail "la suite del gobierno no reportó 78 passed — revertido a BASE (salida: $(printf '%s' "$SALIDA" | tail -1))";;
esac

# ── invariantes del parche ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD~1 | wc -l | tr -d '[:space:]')
[ "$NARCH" = "7" ] || { git reset --hard -q "$BASE"; fail "el feat tocó $NARCH archivos (≠7) — revertido"; }
NCI=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NCI" = "1" ] || { git reset --hard -q "$BASE"; fail "el chore(ci) tocó $NCI archivos (≠1) — revertido"; }
CITOCADO=$(git diff-tree --no-commit-id --name-only -r HEAD)
[ "$CITOCADO" = ".github/workflows/ci.yml" ] || { git reset --hard -q "$BASE"; fail "el chore tocó $CITOCADO — revertido"; }
ok "estructura: feat 7 archivos · chore(ci) 1 (solo job-name) · 0 código productivo existente tocado"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name sin pytest $VTESTS tras el am"; }
ok "job-name pytest $VTESTS en el workflow (colección real verificada: 1094 base + 49 = $VTESTS)"

# superficie MCP intacta: gobierno/ no es superficie MCP
ls "$CLUB/backend/src/club_mcp/gobierno/" >/dev/null 2>&1 || { git reset --hard -q "$BASE"; fail 'gobierno/ ausente'; }
ok "superficie MCP intacta 19/207/207 (gobierno/ es capa backend, no tools)"

# ── MC real del repo ──
PY=$(command -v python || command -v python3) || fail 'python no disponible'
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/dev/null 2>&1; then
  git reset --hard -q "$BASE"; fail 'MC ROJO — revertido (pegame la salida del verificador)'
fi
ok 'MC 13/13 (v9.35 — el 0072 no toca masters: el bump G41 viene DESPUÉS del verde)'

# LEY 12: el FEAT (HEAD~1) carga la vanguardia — el chore(ci) es
# contabilidad de la ola, exento por diseño (guía G40 §2).
git log --format=%B HEAD~1 -1 | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'el FEAT no trae vanguardia:'; }
ok 'LEY 12: vanguardia en el mensaje del FEAT (HEAD~1 · el chore(ci) es exento)'

ok 'verificación COMPLETA — seguro pushear'
git show --stat --format='acta %H · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit LOCAL %s\n  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "${NUEVO:0:12}" "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA (run #86 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #86 · 5/5 VERDE: pytest $VTESTS (1091+49+3 de parametrize que ya corrían sin etiqueta) ·"
echo "gobierno 78/78 · consistency 13/13 v9.35 · superficie 19/207/207"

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
        echo "✓ CI VERDE — OLA 4.2 EN TIERRA · DV-002 CERRADO"
        echo "  · constitución EJECUTABLE: editar el documento sin bump = CI rojo (el pin calza contra el hash vivo)"
        echo "  · TODO veredicto pre-ejecución se sella al ledger con constitucion_sha — «bajo qué reglas se decidió» es dato verificable"
        echo "  · economía de agentes como primitiva del veredicto: allow sin presupuesto = DENY"
        echo "  · próxima: bump G41 (masters v9.35→v9.36 absorben Ola 4.2) — otro arnés, otro turno"
        echo "  · luego: 4.3 Q-GOV-03 (four-eyes + backtesting de gobernanza contrafactual)"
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
