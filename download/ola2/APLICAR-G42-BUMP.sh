#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-G42-BUMP.sh · parche 0077 = chore(G42): masters v9.37
# Absorción Ola 4 COMPLETA 4/4 / Q-GOV-03+04 · OLA 4 CERRADA
# (856a98d+445a3ec 4.3 · e600b2f+7243268 4.4 puerto · f89cb4d+0332241
# 4.4 CLI v2 portable · runs #88/#89/#90 VERDES 5/5)
#
# v5 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado @0332241:
#   git am OK · verify-master-consistency.py 13/13 v9.37 exit 0 · historia
#   G41 byte-intacta · footers reemplazados in situ (orden de compañeros
#   leído del blob real — el BASE menciona CHECKPOINT primero) · CHANGELOG
#   G42 contiguo · árbol gobierno/ 10 módulos · 1241/176 vivos en BASE.
#   El parche NO se construye en runtime: viene pre-compuesto y PINeado
#   por md5 (a20736c85e92f29180c460b6de92077c) — misma entrada, mismo parche.
#
# Lecciones incorporadas (linaje G38-G41 + H-11):
#   raíz derivada de ESTE archivo (git -C SCRIPT_DIR, válido desde cualquier
#   cwd) · CRLF saneado · untracked tolerados · gate vanguardia LEY 12 ANTES
#   de git am · MC = verify-master-consistency.py del REPO (el mismo del CI)
#   · rollback duro PRE-push · jamás force-push.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='a20736c85e92f29180c460b6de92077c'
BASE='03322418fae689ac15d6379064f47a5ce1bfa540'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1241'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-G42-BUMP · parche 0077 (chore(G42): masters v9.37 · absorción Ola 4 COMPLETA 4/4 · Q-GOV-03+04 · OLA 4 CERRADA) · v5 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (0076 0332241 · run #90)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0077-chore-G42-masters-v9.37-Ola-4-completa-absorbida.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0077 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

if grep -q $'\r' "$PARCHE"; then fail "el parche contiene CR — descargalo de nuevo (no copiar/pegar)"; fi
ok "parche LF puro"

grep -q '^vanguardia: ' "$PARCHE" || fail 'LEY 12: el parche no trae línea vanguardia:'
if git log --format=%B | grep -qF "$(grep -m1 '^vanguardia: ' "$PARCHE")"; then
  fail 'LEY 12: esta vanguardia ya está reclamada en el historial'
fi
ok "gate vanguardia ✓ — LEY 12: línea presente y única en el historial (exigida ANTES de git am)"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || fail "job-name sin pytest $VTESTS (¿0076 aplicado?)"
printf '%s' "$YML" | grep -q "pytest 1228" && fail "job-name aún dice pytest 1228 — estado inesperado"
ok "job-name pytest $VTESTS ✓ (el G42 es docs-only: el workflow NO se toca)"

grep -q "Version: 9.36 · Generación G41" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.36 — estado inesperado"
grep -q "verificar_bundle" "$CLUB/backend/src/club_mcp/gobierno/__init__.py" \
  || fail "ancla del 0076 ausente (¿APLICAR-0076 no corrió?)"
ok "BASE v9.36 + anclas del 0076 en el árbol ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0077 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 — verify-master-consistency.py exit 0 (v9.37)'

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
ok 'footers: 1 END OF por master · v9.37 in situ (MC-09)'

grep -q '^## CHANGELOG G42 (v9.36 → v9.37)$' "$CLUB/MASTER_CHECKLIST.md" || { git reset --hard -q "$BASE"; fail 'CHANGELOG G42 ausente — revertido'; }
L42=$(grep -n '^## CHANGELOG G42' "$CLUB/MASTER_CHECKLIST.md" | head -1 | cut -d: -f1)
L41=$(grep -n '^## CHANGELOG G41' "$CLUB/MASTER_CHECKLIST.md" | head -1 | cut -d: -f1)
[ "$L42" -lt "$L41" ] || { git reset --hard -q "$BASE"; fail "CHANGELOG G42 no está antes del G41 ($L42 ≥ $L41) — revertido"; }
ok "CHANGELOG G42 contiguo (l.$L42) antes del G41 (l.$L41) — historia intacta"

grep -q 'G42 — Ola 4 COMPLETA absorbida' "$CLUB/MASTER_CHECKPOINT.md" || { git reset --hard -q "$BASE"; fail 'bloque Updates G42 ausente — revertido'; }
ok 'CHECKPOINT: Updates G42 presente · OLA 4 CERRADA 4/4 versionada'

grep -q 'Ola 4 COMPLETA 4/4' "$CLUB/MASTER_BASE.md" || { git reset --hard -q "$BASE"; fail 'el BASE no declara Ola 4 COMPLETA 4/4 — revertido'; }
ok 'BASE: árbol gobierno/ actualizado (Ola 4 COMPLETA 4/4 · 10 módulos)'

grep -q "1241 tests PASSED" "$CLUB/MASTER_BASE.md" || { git reset --hard -q "$BASE"; fail 'la línea viva de tests no dice 1241 — revertido'; }
ok 'BASE: 1241 tests PASSED (línea viva) + Ola 4.3/4.4 en el desglose'

git log -1 --format=%B | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'commit sin línea vanguardia: — revertido'; }
ok 'LEY 12: vanguardia en el mensaje del commit'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -8

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #91 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #91 · 5/5 VERDE: pytest $VTESTS idéntico a #90 (docs-only) · consistency 13/13 con v9.37 · superficie 19/207/207"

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
    echo "$i/20 · esperando que arranque el run (run #91 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — BUMP G42 CERRADO · masters v9.37 íntegros · OLA 4 COMPLETA ABSORBIDA (4/4)"
        echo "  · Ola 4 versionada de punta a punta: 4.1 ledger+recibos · 4.2 constitución+motor ·"
        echo "    4.3 four-eyes+backtesting · 4.4 puerto de evidencia+CLI del tercero (H-11 portable)"
        echo "  · gobierno/ queda 10 módulos + 5 suites · 176 tests · bundle verificable sin repo"
        echo "  · LO SIGUIENTE: DV-001 — retro vanguardia Ola 3 (Ola 4 está CERRADA: la retro manda"
        echo "    re-auditar los elementos-1 de Ola 3 contra el árbol real) según guía consolidada"
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.37 · job-name $VTESTS"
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
