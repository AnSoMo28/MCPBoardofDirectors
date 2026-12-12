#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0094.sh · parche 0094 = fix(Fase2.1): run #110 absorbido — el
# botón Reintentar del panel de confianza a la PRIMITIVA Button.
# BASE = tip del 0093 (92b71c6ff6cc, resuelto dinámicamente por anclas:
# v9.43 en masters · gobierno.py + trust/ presentes).
#
# El contexto: el run #110 (el del 0093) quedó ROJO en el job frontend
# por EXACTAMENTE UN advisory del GATE DURO 3 (verify-integration v3.3.0):
# check 4 raw-buttons — TrustPage.tsx:42 usaba un <button> crudo fuera
# de la capa de primitivas. El resto del run fue VERDE (backend pytest
# 1599 · consistency 13/13 v9.43 · security). El fix es quirúrgico: swap
# a <Button variant="ghost" size="sm"> (el precedente de AISystemPage
# .tsx:377) + masters v9.44. NINGUNA prueba se toca.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 92b71c6 → git am OK · verify-integration ALL CLEAR
#   exit 0 (check 4 violations=0) · build 18s · verify-build-css PASS ·
#   vitest 478/478 · ESLint trust 0 · MC 13/13 v9.44.
#   Parche PINeado por md5 (10660524244dec6ffc32116f72d430f4).
#
# Doctrina v2/H-15 (lección del 0093 v1 en MINGW64): los checks de
# hechos van en UN bloque Python stdlib mirando ARCHIVOS — nada de
# 'git grep -E' con comillas embebidas ni escapes (el quoting no
# sobrevive MSYS→git.exe). El arnés jamás falla por quoting.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='10660524244dec6ffc32116f72d430f4'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0094 · parche 0094 (fix(Fase2.1): run #110 absorbido — botón Reintentar a la primitiva Button · masters v9.44 · run #111 esperado) · v1 probado-en-sandbox ══'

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
[ -n "$REMOTO" ] || fail "no pude leer origin/$RAMA (¿red?)"
LOCAL=$(git rev-parse HEAD)
[ "$LOCAL" = "$REMOTO" ] || fail "HEAD local ${LOCAL:0:12} ≠ origin/$RAMA ${REMOTO:0:12} — el remoto se movió o estás atrás: fetch + revisar"
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del 0093 · run #110 ROJO absorbible)"

# anclas: el árbol está exactamente en la era post-0093 (BASE del 0094)
grep -q "Version: 9.43" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.43 — ¿el 0093 está aplicado? (el 0094 va ENCIMA del run #110)"
[ -f "$CLUB/backend/src/club_mcp/api/routes/gobierno.py" ] || fail "gobierno.py ausente — la Fase 2.1 no está aplicada"
[ -d "$CLUB/frontend/src/features/trust" ] || fail "features/trust ausente — la Fase 2.1 no está aplicada"
grep -q "pytest 1599" .github/workflows/ci.yml || fail "job-name 1599 ausente — el 0093 no está aplicado"
ok "BASE dinámica verificada por anclas: v9.43 · gobierno.py + trust/ presentes (exactamente post-0093 · el run #110 rojo)"

PARCHE="$SCRIPT_DIR/0094-fix-Fase2.1-run110-boton-primitiva.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0094 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

# LEY 12: el parche lleva su línea vanguardia (el pipeline la exige)
grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0094 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc94.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc94.out)"
fi
grep -q "13/13" /tmp/mc94.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.44 — verify-master-consistency.py exit 0 (run #110 absorbido)'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "5" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠5) — revertido"; }
ok "estructura: exactamente 5 archivos (TrustPage.tsx + TrustPage.css + 3 masters v9.44)"

# los hechos vivos del fix — verificación STDLIB PURA (doctrina H-11/H-14
# + lección H-15 del 0093 v1: UN bloque Python mirando ARCHIVOS, cero
# 'git grep -E' con comillas embebidas — el quoting no sobrevive MSYS).
if ! "$PY" -c "
import sys
from pathlib import Path
club = Path('$CLUB')

tsx = (club / 'frontend/src/features/trust/TrustPage.tsx').read_text(encoding='utf-8')
assert '<button' not in tsx, 'todavia hay un <button> crudo en TrustPage.tsx'
assert 'import { Button } from ' in tsx, 'el import de la primitiva Button ausente'
assert 'variant=\"ghost\"' in tsx and 'size=\"sm\"' in tsx, 'el Button no es ghost/sm (el precedente de AISystemPage)'
assert 'trust-page__reintentar' in tsx and 'Reintentar' in tsx, 'el className/texto del reintentar se perdio'
assert 'onClick={recargar}' in tsx, 'el onClick=recargar se perdio (cambio de comportamiento)'

css = (club / 'frontend/src/features/trust/TrustPage.css').read_text(encoding='utf-8')
assert 'trust-page__reintentar.lunar-btn' in css, 'el modificador .trust-page__reintentar.lunar-btn ausente'
assert 'min-height: 44px' in css, 'el touch target 44px AAA se perdio'
assert '--color-rose-400' in css, 'el borde rose del estado de error se perdio'

base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.44' in base, 'BASE no esta en v9.44'
assert 'CHANGELOG Fase 2.1-fix (v9.43' in base, 'la entrada Fase 2.1-fix ausente en BASE'
assert 'END OF MASTER_BASE.md v9.44' in base, 'end marker BASE no bumped'
for m in ('MASTER_CHECKPOINT.md', 'MASTER_CHECKLIST.md'):
    t = (club / m).read_text(encoding='utf-8')
    assert 'Version: 9.44' in t, m + ' no esta en v9.44'
    assert 'END OF MASTER_' + m.replace('MASTER_', '').replace('.md', '') in t or 'END OF ' + m in t, 'end marker ' + m

print('   hechos del fix: Button ghost/sm + className intacto + onClick intacto')
print('   CSS lunar-btn + 44px + rose · masters v9.44 · changelog Fase 2.1-fix')
" 2>/tmp/ct94.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del fix no calzan — revertido (pegame /tmp/ct94.out)"
fi
ok 'hechos del fix verificados (stdlib): primitiva · cero <button> crudo · comportamiento intacto · masters v9.44'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #111 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #111 · 5/5 VERDE: pytest 1599 (intacto) · consistency 13/13 v9.44 · superficie 19/207/207 · VI check 4 violations=0"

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
    echo "$i/20 · esperando que arranque el run (run #111 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #110 ABSORBIDO · FASE 2.1 CERRADA EN TIERRA ✓"
        echo "  · El panel de confianza queda LIBRE DE ADVISORIES: el check 4"
        echo "    (raw-buttons) vuelve a 0 violaciones como en toda la era B5-B6."
        echo "  · El fix fue quirúrgico: <Button ghost/sm> (precedente"
        echo "    AISystemPage.tsx:377) · mismo onClick · mismo role=alert ·"
        echo "    touch target 44px AAA · borde rose conservados."
        echo "  · NINGUNA prueba tocada: pytest 1599 y vitest 478 intactos."
        echo "  · Masters v9.44 · G48 mantiene generación · superficie MCP"
        echo "    INTACTA 19/207/207 · MC 13/13 v9.44."
        echo "  · Siguiente paso: Fase 2.2 (Q-FE-02) — la pantalla de PRUEBAS:"
        echo "    la familia de veredictos con recibo por número (ASR por"
        echo "    vector · pisos 85/70/70 · factura del atacante)."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.44 · job-name 1599"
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
