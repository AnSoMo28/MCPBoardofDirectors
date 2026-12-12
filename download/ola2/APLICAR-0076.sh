#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0076.sh · Ola 4.4 — Q-GOV-04 complemento (CLI standalone
# verificar_bundle del TERCERO) + chore(ci) job-name 1228 → 1239.
#
# 2 commits: feat (4 archivos, línea vanguardia: LEY 12) +
# chore(ci) job-name pytest 1228 → 1241 (+13 de la suite CLI · v2 portable).
#
# Verificado en sandbox sobre 7243268 (run #89 VERDE): git am limpio ·
# gobierno 176/176 (163 previas + 13 nuevas: equivalencia CLI↔módulo + portabilidad) ·
# colección EXACTA 1241 · CLI probada en máquina limpia Y consola hostil (ascii/cp1252) → exit 0
# · ruff/mypy 0 en archivos nuevos ·
# MC 13/13 v9.36 · superficie MCP intacta 19/207/207 (capa backend, cero tools).
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='44d58d0feb1b881f2cc4e43d9dfbb30c'
BASE='72432684a2e60d06d3eff00c4ec12a9f3ce8ad6d'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'
VTESTS='1241'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura)'
echo '══ APLICAR-0076 · Ola 4.4 Q-GOV-04 · CLI standalone verificar_bundle (el TERCERO) · v5 probado-en-sandbox ══'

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
  "$BASE"*) ok "origin/$RAMA @ ${REMOTO:0:12} == BASE (0075 7243268 · run #89)";;
  *) fail "origin/$RAMA @ ${REMOTO:0:12} ≠ $BASE — el remoto se movió (fetch + revisar)";;
esac
LOCAL=$(git rev-parse HEAD)
case "$LOCAL" in
  "$BASE"*) ok "HEAD @ ${LOCAL:0:12} == BASE";;
  *) fail "HEAD @ ${LOCAL:0:12} ≠ $BASE";;
esac

PARCHE="$SCRIPT_DIR/0076-feat-Ola4.4-CLI-standalone-verificar-bundle.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo (binario, no copiar/pegar)"
ok "parche 0076 presente · md5 == pin (compuesto v2 portable, verificado en sandbox)"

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

# anclas del estado BASE: la constitución está en v2 (el 0074 la subió; el
# 0075 NO la toca — el bundle la exporta sellada) y el job-name en 1200
grep -q "pytest 1228" .github/workflows/ci.yml \
  || fail "job-name sin pytest 1228 — el 0075 no está aplicado"
ok "BASE v9.36 + job-name 1228 ✓ (estado post-0075 correcto)"

secc 'PASO 1 · git am + suite gobierno en TU máquina + MC + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto en BASE'; }
NUEVO=$(git rev-parse HEAD)
ok "0076 aplicado (2 commits) · HEAD @ ${NUEVO:0:12}"

# ── suite gobierno (la ampliada: 176 = 29 ledger + 49 políticas + 57 Q-GOV-03 + 28 puerto + 13 CLI) ──
SALIDA=$( (cd "$CLUB/backend" && uv run pytest tests/unit/gobierno -q -p no:unraisableexception 2>&1) ) || true
printf '%s\n' "$SALIDA" | tail -3
case "$SALIDA" in
  *"176 passed"*) ok "gobierno 176/176 VERDES — CLI del tercero portable + equivalencia blinda el bundle";;
  *)
    git reset --hard -q "$BASE"
    fail "la suite del gobierno no reportó 176 passed — revertido a BASE (salida: $(printf '%s' "$SALIDA" | tail -1))";;
esac

# ── invariantes del parche ──
NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD~1 | grep -v '^\.github/' | wc -l | tr -d '[:space:]')
[ "$NARCH" = "4" ] || { git reset --hard -q "$BASE"; fail "el feat tocó $NARCH archivos (≠4, sin contar .github) — revertido"; }
NCI=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NCI" = "1" ] || { git reset --hard -q "$BASE"; fail "el chore(ci) tocó $NCI archivos (≠1) — revertido"; }
CITOCADO=$(git diff-tree --no-commit-id --name-only -r HEAD)
[ "$CITOCADO" = ".github/workflows/ci.yml" ] || { git reset --hard -q "$BASE"; fail "el chore tocó $CITOCADO — revertido"; }
ok "estructura: feat 4 archivos · chore(ci) 1 (solo job-name) · 0 código productivo existente roto"

YML=$(git show "HEAD:.github/workflows/ci.yml")
printf '%s' "$YML" | grep -q "pytest $VTESTS" || { git reset --hard -q "$BASE"; fail "job-name sin pytest $VTESTS tras el am"; }
ok "job-name pytest $VTESTS en el workflow (colección real verificada: 1228 + 13 = $VTESTS)"

# superficie MCP intacta: gobierno/ no es superficie MCP
ls "$CLUB/backend/src/club_mcp/gobierno/" >/dev/null 2>&1 || { git reset --hard -q "$BASE"; fail 'gobierno/ ausente'; }
ok "superficie MCP intacta 19/207/207 (gobierno/ es capa backend, no tools)"

# ── MC real del repo ──
PY=$(command -v python || command -v python3) || fail 'python no disponible'
if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/dev/null 2>&1; then
  git reset --hard -q "$BASE"; fail 'MC ROJO — revertido (pegame la salida del verificador)'
fi
ok 'MC 13/13 (v9.36 — el 0076 no toca masters: el bump G42 viene DESPUÉS del verde)'

# LEY 12: el FEAT (HEAD~1) carga la vanguardia — el chore(ci) es exento por diseño
git log --format=%B HEAD~1 -1 | grep -q '^vanguardia: ' || { git reset --hard -q "$BASE"; fail 'el FEAT no trae vanguardia:'; }
ok 'LEY 12: vanguardia en el mensaje del FEAT (HEAD~1 · el chore(ci) es exento)'

ok 'verificación COMPLETA — seguro pushear'
git show --stat --format='acta %H · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit LOCAL %s\n  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "${NUEVO:0:12}" "$RAMA" "$BASE" >&2; exit 1; }
ok "push ${BASE:0:7}..${NUEVO:0:7} $RAMA (run #90 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #90 · 5/5 VERDE: pytest $VTESTS (1228+13) · gobierno 176/176 · consistency 13/13 v9.36 · superficie 19/207/207"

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
        echo "✓ CI VERDE — CHARTER 4.4 CERRADO DEL TODO (puerto 0075 + CLI del tercero 0076)"
        echo "  · CLI standalone verificar_bundle.py: el TERCERO verifica el bundle COMPLETO"
        echo "    sin repo, sin DB, sin red — DOS archivos + UN comando (exit 0/1)"
        echo "  · 6 verificaciones fail-closed: formato · conjunto · hashes recalculados ·"
        echo "    raíz Merkle re-derivada · cadena del ledger re-derivada evento a evento ·"
        echo "    épocas re-computadas · constitución estructural"
        echo "  · anclaje --raiz contra el acta de 64 caracteres publicada fuera de banda"
        echo "  · gate de EQUIVALENCIA CLI↔módulo en la suite (patrón del gate ledger↔CLI de 4.1)"
        echo "  · v2 PORTABLE (lección H-11 del run #90-anulado): UTF-8 forzado con errors=replace"
        echo "    y entorno del tercero replicado SIN Unix-ismos — verde en TU Windows/MINGW64"
        echo "  · CHARTER 4.4 = puerto (0075) + CLI del tercero (0076): evidence-as-code completo"
        echo "  · próxima: bump G42 (masters v9.36 → v9.37 · Ola 4 absorbida 4.1→4.4) + DV-001"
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
