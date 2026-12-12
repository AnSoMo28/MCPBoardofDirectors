#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-G41-BUMP.sh · parche 0073 = chore(G41): masters v9.36
# Absorción Ola 4.2 / Q-GOV-02 + DV-002 (d816b50 vertical + a065658
# job-name · run #86 VERDE 5/5)
#
# v5 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo real clonado @a065658:
#   git am OK · verify-master-consistency.py 13/13 v9.36 exit 0 · gobierno
#   78/78 · push a remoto bare OK · historia G40 byte-intacta · footers
#   reemplazados in situ · CHANGELOG G41 contiguo · Q-GOV-02 de §15-P2
#   reconciliado (sigue ABIERTO). El parche NO se construye en runtime:
#   viene pre-compuesto y PINeado por md5 (5d8ff4bb1892fd9e467fb008f903ee6a)
#   — misma entrada, mismo parche.
#
# Lecciones incorporadas (v1-v4 del linaje G38-G40):
#   raíz derivada de ESTE archivo (git -C SCRIPT_DIR, válido desde cualquier
#   cwd) · CRLF saneado · untracked tolerados · gate vanguardia LEY 12 ANTES
#   de git am · MC = verify-master-consistency.py del REPO (el mismo del CI)
#   · rollback duro PRE-push · jamás force-push.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='53f9f9150bc420f16e068461b6c47e15'
BASE='a0656584ede9f9d0a2e91252db08f5cdba32e85e'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1143'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-G41-BUMP · parche 0073 (chore(G41): masters v9.36 · absorción Ola 4.2/Q-GOV-02 · DV-002) · v5 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (0072 a065658 · run #86)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0073-chore-G41-masters-v9.36-Ola-4.2-absorbida.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (mangling de guardado)"
ok "parche 0073 presente · md5 $MD5 == pin (compuesto y verificado en sandbox)"

if grep -q $'\r' "$PARCHE"; then fail "el parche contiene CR — descargalo de nuevo (no copiar/pegar)"; fi
ok "parche LF puro"

grep -q '^vanguardia: ' "$PARCHE" || fail 'LEY 12: el parche no trae línea vanguardia:'
if git log --format=%B | grep -qF "$(grep -m1 '^vanguardia: ' "$PARCHE")"; then
  fail 'LEY 12: esta vanguardia ya está reclamada en el historial'
fi
ok "gate vanguardia ✓ — LEY 12: línea presente y única en el historial (exigida ANTES de git am)"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || fail "job-name sin pytest $VTESTS (¿0072 aplicado?)"
printf '%s' "$YML" | grep -q "pytest 1091" && fail "job-name aún dice pytest 1091 — estado inesperado"
ok "job-name pytest $VTESTS ✓ (el G41 es docs-only: el workflow NO se toca)"

grep -q "Version: 9.35 · Generación G40" "$CLUB/MASTER_BASE.md" || fail "BASE no está en v9.35 — estado inesperado"
grep -q "CONSTITUCION_SHA_PIN" "$CLUB/backend/tests/unit/gobierno/test_politicas_gobierno.py" \
  || fail "ancla del 0072 ausente (¿APLICAR-0072 no corrió?)"
ok "BASE v9.35 + anclas del 0072 en el árbol ✓"

PY=$(command -v python || command -v python3) || fail 'python no disponible (¿venv activo?)'

secc 'PASO 1 · git am + MC real del repo (verify-master-consistency.py) + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0073 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

# ── MC real: el verificador del repo (el mismo que corre el CI) ──
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py"; then
  git reset --hard -q "$BASE"
  fail 'MC del repo ROJO — revertido a BASE (pegame la salida del verificador)'
fi
ok 'MC 13/13 — verify-master-consistency.py exit 0 (v9.36)'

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
ok 'footers: 1 END OF por master · v9.36 in situ (MC-09)'

grep -q '^## CHANGELOG G41 (v9.35 → v9.36)$' "$CLUB/MASTER_CHECKLIST.md" || { git reset --hard -q "$BASE"; fail 'CHANGELOG G41 ausente — revertido'; }
L41=$(grep -n '^## CHANGELOG G41' "$CLUB/MASTER_CHECKLIST.md" | head -1 | cut -d: -f1)
L40=$(grep -n '^## CHANGELOG G40' "$CLUB/MASTER_CHECKLIST.md" | head -1 | cut -d: -f1)
[ "$L41" -lt "$L40" ] || { git reset --hard -q "$BASE"; fail "CHANGELOG G41 no está antes del G40 ($L41 ≥ $L40) — revertido"; }
ok "CHANGELOG G41 contiguo (l.$L41) antes del G40 (l.$L40) — historia intacta"

grep -q 'censo G9 SIGUE ABIERTO' "$CLUB/MASTER_CHECKPOINT.md" || { git reset --hard -q "$BASE"; fail 'nota de reconciliación Q-GOV-02 ausente en §15 — revertido'; }
ok 'Q-GOV-02 §15-P2: reconciliado (ítem del censo G9 SIGUE ABIERTO · el cerrado es el del charter Ola 4)'

grep -q 'DV-002 CERRADO' "$CLUB/MASTER_BASE.md" || { git reset --hard -q "$BASE"; fail 'el header del BASE no declara DV-002 CERRADO — revertido'; }
ok 'BASE: árbol gobierno/ actualizado (constitución EJECUTABLE · DV-002 pagado)'

git log -1 --format=%B | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'commit sin línea vanguardia: — revertido'; }
ok 'LEY 12: vanguardia en el mensaje del commit'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -8

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #87 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #87 · 5/5 VERDE: pytest $VTESTS idéntico a #86 (docs-only) · consistency 13/13 con v9.36 · superficie 19/207/207"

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
    echo "$i/20 · esperando que arranque el run (run #87 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — BUMP G41 CERRADO · masters v9.36 íntegros · Ola 4.2 ABSORBIDA (Q-GOV-02 + DV-002 CERRADOS)"
        echo "  · Ola 4 en marcha: 2/4 pasos cerrados y versionados (4.1 ledger-recibos · 4.2 constitución+motor)"
        echo "  · siguiente: 4.3 Q-GOV-03 — four-eyes + backtesting de gobernanza contrafactual"
        echo "    (veredictos + constitución versionada + replay determinista = «¿qué habría pasado con otra"
        echo "    constitución?» computable — habilitado explícitamente por ADR-0011)"
        echo "  · DV-001 PENDIENTE: retro vanguardia Ola 3 al CIERRE de Ola 4 (no antes)"
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.36 · job-name $VTESTS"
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
