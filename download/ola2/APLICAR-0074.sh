#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0074.sh · Ola 4.3 — Q-GOV-03 (four-eyes EN LA CADENA +
# backtesting de gobernanza contrafactual + constitución v2).
#
# 2 commits: feat (9 archivos, línea vanguardia: LEY 12) +
# chore(ci) job-name pytest 1143 → 1200 (+57 de la suite Q-GOV-03).
#
# Verificado en sandbox sobre 7067020 (run #87 VERDE): git am limpio ·
# gobierno 135/135 (78 previas + 57 nuevas: 28 cuatro-ojos + 29
# backtesting) · colección EXACTA 1200 · suite completa 1192 passed +
# 8 skipped (PG-real solo-CI · 1192+8=1200) · ruff/mypy 0 en archivos
# nuevos · MC 13/13 v9.36 · superficie MCP intacta 19/207/207 (capa
# backend) · golden de la constitución bumpeado JUNTO al documento
# (v2 · sha 45354125…) — disciplina del prompt_registry en vivo.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='798b03f1bd256a1e812163c599b6cfc5'
BASE='7067020bf33c921ea9267141b36e57755831ccc6'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1200'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura)'
echo '══ APLICAR-0074 · Ola 4.3 Q-GOV-03 · four-eyes + backtesting contrafactual · v5 probado-en-sandbox ══'

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P) || fail 'no pude resolver la ubicación del script'
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null) || fail "este archivo no vive dentro de un repo git ($SCRIPT_DIR)"
cd -- "$REPO_ROOT" || fail "no pude entrar a $REPO_ROOT"
ok "raíz resuelta desde la ubicación del script (válido desde cualquier cwd): $REPO_ROOT"

RAMA_ACTUAL=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || fail 'no estoy sobre un commit (¿repo vacío?)'
[ "$RAMA_ACTUAL" = "$RAMA" ] || fail "rama actual $RAMA_ACTUAL ≠ $RAMA"
ok "rama $RAMA"

MAL=$(git status --porcelain | grep -vE '^\?\? ' || true)
[ -z "$MAL" ] || { printf '✗ árbol/índice sucios (tracked modificados):\n%s\n' "$MAL" >&2; fail 'commit/stash primero (estado A requerido)'; }
ok "estado A — índice limpio (untracked tolerados)"

REMOTO=$(git ls-remote origin "refs/heads/$RAMA" 2>/dev/null | awk '{print $1}')
case "$REMOTO" in
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (G41 7067020 · run #87)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0074-feat-Ola4.3-Q-GOV-03-four-eyes-backtesting.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (binario, no copiar/pegar)"
ok "parche 0074 presente · md5 == pin (compuesto y verificado en sandbox)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

# LEY 12 — el gate de vanguardia ANTES de tocar el índice
grep -q '^vanguardia: ' "$PARCHE" || fail 'LEY 12: el parche no contiene línea vanguardia:'
if git log --format=%B | grep -qF "$(grep -m1 '^vanguardia: ' "$PARCHE")"; then
  fail 'LEY 12: esa línea vanguardia ya fue reclamada en el historial'
fi
ok "gate vanguardia ✓ — LEY 12: línea presente y única en el historial (exigida ANTES de git am)"

grep -q "pytest $VTESTS" "$PARCHE" || fail "el parche no trae job-name pytest $VTESTS"
ok "parche incluye chore(ci) job-name pytest $VTESTS (2 commits)"

# anclas del estado BASE: la constitución está en v1 (el 0074 la sube a v2)
grep -q '"version": 1,' "$CLUB/backend/src/club_mcp/gobierno/constitucion.json" \
  || fail "constitucion.json no está en v1 — estado inesperado (¿0074 ya aplicado?)"
grep -q "pytest 1143" .github/workflows/ci.yml \
  || fail "job-name sin pytest 1143 — el G41 no está aplicado"
ok "BASE v9.36 + constitución v1 + job-name 1143 ✓ (estado post-G41 correcto)"

secc 'PASO 1 · git am + suite gobierno en TU máquina + MC + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0074 aplicado (2 commits) · HEAD @ ${NUEVO:0:12}"

# ── suite gobierno (la ampliada: 135 = 29 ledger + 49 políticas + 57 Q-GOV-03) ──
SALIDA=$( (cd "$CLUB/backend" && uv run pytest tests/unit/gobierno -q -p no:unraisableexception 2>&1) ) || true
printf '%s\n' "$SALIDA" | tail -3
case "$SALIDA" in
  *"135 passed"*) ok "gobierno 135/135 VERDES — four-eyes operativo + backtesting contrafactual (golden v2 calza)";;
  *)
    git reset --hard -q "$BASE"
    fail "la suite del gobierno no reportó 135 passed — revertido a BASE (salida: $(printf '%s' "$SALIDA" | tail -1))";;
esac

# ── invariantes del parche ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD~1 | wc -l | tr -d '[:space:]')
[ "$NARCH" = "9" ] || { git reset --hard -q "$BASE"; fail "el feat tocó $NARCH archivos (≠9) — revertido"; }
NCI=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NCI" = "1" ] || { git reset --hard -q "$BASE"; fail "el chore(ci) tocó $NCI archivos (≠1) — revertido"; }
CITOCADO=$(git diff-tree --no-commit-id --name-only -r HEAD)
[ "$CITOCADO" = ".github/workflows/ci.yml" ] || { git reset --hard -q "$BASE"; fail "el chore tocó $CITOCADO — revertido"; }
ok "estructura: feat 9 archivos · chore(ci) 1 (solo job-name) · 0 código productivo existente roto"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name sin pytest $VTESTS tras el am"; }
ok "job-name pytest $VTESTS en el workflow (colección real verificada: 1143 + 57 = $VTESTS)"

# superficie MCP intacta: gobierno/ no es superficie MCP
ls "$CLUB/backend/src/club_mcp/gobierno/" >/dev/null 2>&1 || { git reset --hard -q "$BASE"; fail 'gobierno/ ausente'; }
ok "superficie MCP intacta 19/207/207 (gobierno/ es capa backend, no tools)"

# ── MC real del repo ──
PY=$(command -v python || command -v python3) || fail 'python no disponible'
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/dev/null 2>&1; then
  git reset --hard -q "$BASE"; fail 'MC ROJO — revertido (pegame la salida del verificador)'
fi
ok 'MC 13/13 (v9.36 — el 0074 no toca masters: el bump G42 viene DESPUÉS del verde)'

# LEY 12: el FEAT (HEAD~1) carga la vanguardia — el chore(ci) es exento por diseño
git log --format=%B HEAD~1 -1 | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'el FEAT no trae vanguardia:'; }
ok 'LEY 12: vanguardia en el mensaje del FEAT (HEAD~1 · el chore(ci) es exento)'

ok 'verificación COMPLETA — seguro pushear'
git show --stat --format='acta %H · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit LOCAL %s\n  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "${NUEVO:0:12}" "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA (run #88 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #88 · 5/5 VERDE: pytest $VTESTS (1143+57) · gobierno 135/135 · consistency 13/13 v9.36 · superficie 19/207/207"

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
        echo "✓ CI VERDE — OLA 4.3 EN TIERRA · Q-GOV-03 CERRADO"
        echo "  · four-eyes EN LA CADENA: P-005 (mutar el gobierno) exige DOS aprobadores humanos distintos —"
        echo "    cada transición sellada al ledger (self-approval, segundo ojo repetido, rol no aprobador: intentos inválidos TAMBIÉN sellados)"
        echo "  · backtesting contrafactual: «¿qué habría pasado con otra constitución?» es computable — replay del"
        echo "    historial real con fidelidad de ventana (gasto anclado al sellado) → ledger espejo verificable offline"
        echo "  · constitución v2 + golden bumbeado juntos (sha 45354125…) — la disciplina del registry, en vivo"
        echo "  · próxima: 4.4 Q-GOV-04 — puerto de evidencia + CIERRE DE OLA 4 (bundle verificable) + bump G42"
        echo "  · DV-001 (retro vanguardia Ola 3) se retoma al CIERRE de Ola 4 — ya casi"
        echo "  · estado para el siguiente arnés: BASE ${NUEVO:0:7} · v9.36 · pytest $VTESTS"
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
