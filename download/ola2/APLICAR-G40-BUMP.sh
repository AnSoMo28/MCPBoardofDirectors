#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-G40-BUMP.sh · parche 0070 = chore(G40): masters v9.35
# Absorción Ola 4.1 / Q-GOV-01 (5aef1db vertical + 1a2931d job-name · run #83)
#
# v5 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado @1a2931d:
#   git am OK · verify-master-consistency.py 13/13 exit 0 · push a remoto
#   bare OK · historia G39 byte-intacta · footers reemplazados in situ ·
#   CHANGELOG G40 contiguo · Q-GOV-01 de §15-P2 reconciliado (sigue ABIERTO).
#   El parche NO se construye en runtime: viene pre-compuesto y PINeado por
#   md5 (300113e317816e4bee4fa6118ef3058d) — misma entrada, mismo parche.
#
# Lecciones v1-v4 incorporadas:
#   v1: CRLF en el guard de árbol → v5 sanea y tolera untracked download/
#   v2/v3: rutas relativas y pwd-vs-toplevel → v5 raíz derivada de ESTE
#          archivo (git -C SCRIPT_DIR) y cero greps sobre rutas de cwd
#   v4: plantilla por asunto inexistente + prosa mapeada → v5 parche
#          compuesto OFFLINE contra el árbol real con asserts count==1
#
# Aguja consolidada G40: PASO 0 solo-lectura · LEY 12 vanguardia (gate ANTES
# de git am) · MC = verify-master-consistency.py del REPO (13/13) · push
# solo con todo verde · rollback duro PRE-push · jamás force-push.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='300113e317816e4bee4fa6118ef3058d'
BASE='1a2931d'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1091'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-G40-BUMP · parche 0070 (chore(G40): masters v9.35 · absorción Ola 4.1/Q-GOV-01) · v5 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (parche 0069 · run #83)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ BASE $BASE";;
esac

PARCHE="$SCRIPT_DIR/0070-chore-G40-masters-v9.35-Ola-4.1-absorbida.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0070 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

if grep -q $'\r' "$PARCHE"; then fail "el parche contiene CR — descargalo de nuevo (no copiar/pegar)"; fi
ok "parche LF puro"

grep -q '^vanguardia: ' "$PARCHE" || fail 'LEY 12: el parche no trae línea vanguardia:'
if git log --format=%B | grep -qF "$(grep -m1 '^vanguardia: ' "$PARCHE")"; then
  fail 'LEY 12: esta vanguardia ya está reclamada en el historial'
fi
ok "gate vanguardia ✓ — LEY 12: línea vanguardia: presente y única en el historial (exigida ANTES de git am)"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || fail "job-name sin pytest $VTESTS (¿0069 aplicado?)"
printf '%s' "$YML" | grep -q "pytest 1062" && fail "job-name aún dice pytest 1062 — estado inesperado"
ok "job-name pytest $VTESTS ✓ (el G40 es docs-only: el workflow NO se toca)"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0070 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 — verify-master-consistency.py exit 0 (v9.35)'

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
ok 'footers: 1 END OF por master · v9.35 in situ (MC-09)'

grep -q '^## CHANGELOG G40 (v9.34 → v9.35)$' "$CLUB/MASTER_CHECKLIST.md" || { git reset --hard -q "$BASE"; fail 'CHANGELOG G40 ausente — revertido'; }
L40=$(grep -n '^## CHANGELOG G40' "$CLUB/MASTER_CHECKLIST.md" | cut -d: -f1)
L39=$(grep -n '^## CHANGELOG G39' "$CLUB/MASTER_CHECKLIST.md" | cut -d: -f1)
[ "$L40" -lt "$L39" ] || { git reset --hard -q "$BASE"; fail "CHANGELOG G40 no está antes del G39 ($L40 ≥ $L39) — revertido"; }
ok "CHANGELOG G40 contiguo (l.$L40) antes del G39 (l.$L39) — historia intacta"

grep -q 'ESTE ítem del censo G9 sigue' "$CLUB/MASTER_CHECKPOINT.md" || { git reset --hard -q "$BASE"; fail 'nota de reconciliación Q-GOV-01 ausente en §15 — revertido'; }
ok 'Q-GOV-01 §15-P2: reconciliado (ítem del censo G9 SIGUE ABIERTO · el cerrado es el del charter Ola 4)'

git log -1 --format=%B | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'commit sin línea vanguardia: — revertido'; }
ok 'LEY 12: vanguardia en el mensaje del commit'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -8

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #84 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #84 · 5/5 VERDE: pytest $VTESTS idéntico a #83 (docs-only) · consistency 13/13 con v9.35 · superficie 19/207/207"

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
    echo "$i/20 · esperando que arranque el run (run #84 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — G40 APLICADO (masters v9.35 · Ola 4.1/Q-GOV-01 ABSORBIDA) · $URL"
        echo ''
        echo '  Ola 4 en marcha: 1/4 pasos cerrado y versionado · siguiente 4.2 Q-GOV-02'
        echo '  (motor de políticas default-DENY + constitución ejecutable versionada + cableado'
        echo '  del ledger — cierra DV-002 · TODO veredicto se escribe en el ledger) — otro arnés, otro turno'
        echo '  DV-001 PENDIENTE: retro vanguardia Ola 3 al CIERRE de Ola 4 (no antes)'
        echo "  estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.35 · job-name $VTESTS"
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
echo "✗ timeout 10 min — revisa la pestaña Actions (commit ${NUEVO:0:7}) y pega el resultado"
exit 1
