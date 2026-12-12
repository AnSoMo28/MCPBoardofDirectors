#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0095.sh · parche 0095 = fix(Fase2.1): run #111 absorbido — la
# deuda del panel saldada (guardian 15146 de vuelta, feature trust/
# 100% clean, y el bug real del CSS que nunca llegó al bundle).
# BASE = tip del 0094 (39a6789dfd65, resuelto dinámicamente por anclas:
# v9.44 en masters · run #111 rojo absorbible).
#
# El contexto: dos rojos seguidos, cada uno destapando la capa
# siguiente de deuda que el anterior no llegó a contar. El 0093
# introdujo 41 errores guardian (X-13×33 · C-01/C-06×6 · X-03 · X-21)
# y +1 de lint (react-refresh) que NINGÚN run contó: #110 murió en
# verify-integration y #111 en guardian con lint SKIPPED. Entre ambos
# bug real: TrustPage.css JAMÁS fue importado — el panel llevaba 2
# runs SIN ESTILOS. Este parche lo salda TODO.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 39a6789 → git am OK → los 6 gates del job frontend
#   EN ORDEN DE CI: build 19s · verify-build-css PASS ·
#   verify-integration ALL CLEAR · vitest 478/478 · guardian 15146
#   EXACTO · lint 1542 (<1583, ratchet BAJA) · MC 13/13 v9.45.
#   Parche PINeado por md5 (b1bf09df8d52a33f2e6f2f214bde6f09).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='b1bf09df8d52a33f2e6f2f214bde6f09'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0095 · parche 0095 (fix(Fase2.1): run #111 absorbido — deuda guardian saldada · CSS co-localizado (bug real de estilos) · fetch a api.ts · lint ratchet BAJA 1584→1542 · masters v9.45 · run #112 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del 0094 · run #111 rojo absorbible)"

# anclas: el árbol está exactamente en la era post-0094 (BASE del 0095)
grep -q "Version: 9.44" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.44 — ¿el 0094 está aplicado? (el 0095 va ENCIMA del run #111)"
[ -f "$CLUB/frontend/src/features/trust/components/TrustBadge.css" ] && fail "components/TrustBadge.css YA existe — ¿0095 ya aplicado?"
grep -q "fetchPanelConfianza" "$CLUB/frontend/src/shared/lib/api.ts" && fail "fetchPanelConfianza YA existe en api.ts — ¿0095 ya aplicado?"
grep -q "pytest 1599" .github/workflows/ci.yml || fail "job-name 1599 ausente — era inesperada"
ok "BASE dinámica verificada por anclas: v9.44 · trust/ sin CSS por componente (exactamente post-0094 · el run #111 rojo)"

PARCHE="$SCRIPT_DIR/0095-fix-Fase2.1-run111-deuda-guardian-saldada.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0095 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0095 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc95.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc95.out)"
fi
grep -q "13/13" /tmp/mc95.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.45 — verify-master-consistency.py exit 0 (run #111 absorbido)'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "18" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠18) — revertido"; }
ok "estructura: exactamente 18 archivos (5 CSS co-located + 5 TSX import + hook + api.ts + router + eslint.config + 3 masters + ADR-0024)"

# los hechos vivos del fix — verificación STDLIB PURA (doctrina H-11/H-14/H-15)
if ! "$PY" -c "
import sys
from pathlib import Path
club = Path('$CLUB')

# (1) CSS co-localizado POR COMPONENTE con su import (C-01/C-06): el bug real
for comp in ('TrustBadge', 'ActaGuardianes', 'SkillsAtestadas', 'VerificacionTercero'):
    css = club / f'frontend/src/features/trust/components/{comp}.css'
    tsx = club / f'frontend/src/features/trust/components/{comp}.tsx'
    assert css.exists(), f'{comp}.css ausente — la co-localizacion BASE Rule 2'
    t = tsx.read_text(encoding='utf-8')
    assert f'import \"./{comp}.css\"' in t, f'{comp}.tsx no importa su css (C-01)'

page = (club / 'frontend/src/features/trust/TrustPage.tsx').read_text(encoding='utf-8')
assert 'import \"./TrustPage.css\"' in page, 'TrustPage.tsx no importa su css (C-06 — el bug del 0093)'

# (2) X-13: cero literales de color en los CSS de trust (permitido: solo var(--color-*))
import re
for cssf in (club / 'frontend/src/features/trust').rglob('*.css'):
    content = re.sub(r'/\*.*?\*/', '', cssf.read_text(encoding='utf-8'), flags=re.S)
    lits = re.findall(r'#[0-9a-fA-F]{3,8}\b|rgba?\([^)\n]*\)|hsla?\([^)\n]*\)', content)
    assert not lits, f'{cssf.name}: literales de color X-13: {lits[:3]}'

# (3) X-03: el fetch vive en api.ts (capa sancionada), el hook NO toca fetch
hook = (club / 'frontend/src/features/trust/hooks/usePanelConfianza.ts').read_text(encoding='utf-8')
assert 'fetch(' not in hook, 'el hook vuelve a hacer fetch crudo (X-03)'
assert 'fetchPanelConfianza' in hook, 'el hook no consume fetchPanelConfianza'
api = (club / 'frontend/src/shared/lib/api.ts').read_text(encoding='utf-8')
assert 'export async function fetchPanelConfianza' in api, 'fetchPanelConfianza ausente en api.ts'
assert 'gobierno/confianza' in api, 'el endpoint no esta en api.ts'

# (4) X-21: named export en TrustPage, sin export default
assert 'export function TrustPage' in page, 'TrustPage no es named export (X-21)'
assert 'export default' not in page, 'TrustPage tiene export default (X-21)'

# (5) router: lazy con .then(default:) + PermissionGate INLINE (check 5 del VI)
router = (club / 'frontend/src/app/router.tsx').read_text(encoding='utf-8')
assert 'm.TrustPage' in router, 'el router no usa el named export via .then'
assert 'PermissionGate' in router.split('admin/confianza')[1][:600], 'el gate no vive INLINE en la ruta (check 5 del VI)'

# (6) eslint.config: router excluido de react-refresh (ratchet 1584→1542)
esc = (club / 'frontend/eslint.config.js').read_text(encoding='utf-8')
assert 'src/app/router.tsx' in esc, 'la exclusion react-refresh del router ausente'

# (7) masters v9.45 + ADR corregido
base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.45' in base and 'END OF MASTER_BASE.md v9.45' in base, 'BASE no bumped a v9.45'
adr = (club / 'docs/decisions/ADR-0024-panel-de-confianza.md').read_text(encoding='utf-8')
assert 'eran 41' in adr, 'la correccion del ADR-0024 (42→41+1) ausente'

print('   hechos: 5 CSS co-located con import (el bug real saldado)')
print('   hechos: cero literales X-13 · fetch en api.ts · named export')
print('   hechos: gate INLINE · router fuera de react-refresh · masters v9.45')
" 2>/tmp/ct95.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del fix no calzan — revertido (pegame /tmp/ct95.out)"
fi
ok 'hechos del fix verificados (stdlib): co-localización · X-13 · X-03 · X-21 · gate INLINE · ratchet lint'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #112 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #112 · 5/5 VERDE: pytest 1599 (intacto) · consistency 13/13 v9.45 · superficie 19/207/207 · guardian 15146 · lint 1542"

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
    echo "$i/20 · esperando que arranque el run (run #112 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #111 ABSORBIDO · LA DEUDA DEL PANEL SALDADA ✓"
        echo "  · guardian 15146 EXACTO: el feature trust/ queda 100% clean"
        echo "    (0 errores propios: X-13 · C-01/C-06 · X-03 · X-21)."
        echo "  · El bug real cazado: TrustPage.css JAMÁS fue importado —"
        echo "    el panel llevaba 2 runs SIN ESTILOS. Ahora cada componente"
        echo "    trae SU css co-localizado (BASE Rule 2, el patrón del corpus)."
        echo "  · El fetch vive en api.ts (capa sancionada, fail-fast 10s) ·"
        echo "    named export + .then en el router."
        echo "  · ESLint ratchet BAJA 1584→1542 (router excluido de"
        echo "    react-refresh: infraestructura, no componentes)."
        echo "  · Masters v9.45 · G48 mantiene generación · superficie MCP"
        echo "    INTACTA 19/207/207 · MC 13/13 v9.45 · vitest 478/478."
        echo "  · Siguiente paso: Fase 2.2 (Q-FE-02) — la pantalla de PRUEBAS:"
        echo "    la familia de veredictos con recibo por número."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.45 · job-name 1599"
        echo "  · ANTES de componer el 0096: correr CI-LOCAL.sh (los 6 gates"
        echo "    del job frontend en orden) — la lección de los runs #110/#111."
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
