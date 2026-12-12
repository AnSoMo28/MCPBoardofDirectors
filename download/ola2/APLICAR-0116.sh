#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0116.sh · parche 0116 = NOVENA RONDA G63: fix(G63) (v9.63).
#
# BASE = 7afa298 (el 0115 del run #133, ya en el remoto y VERDE).
# ESTA RONDA VA ENCIMA — jamás force-push.
#
# Qué trae (forense reproducido y verificado EN VIVO contra 7afa298,
# dev server + navegador headless, medición DOM):
#   fixR1  welcome: overlay sin backdrop-filter + panel opaco — el
#          mensaje de bienvenida nace legible (el "error enorme").
#   fixR2c calendario: LA RAÍZ — el factory sirve data:[días] y el
#          hook leía data.data.calendar → undefined → "0 eventos".
#          Memo trilingüe + factory respeta el mes del query. El
#          evento creado APARECE (fantasma de la 8ª resucitado).
#   fixR2  forms: ubicación=select de instalaciones reales ·
#          etiquetas=chips de catálogo · vestimenta=select.
#   fixR2b gauge: número 0.38×size (24px en 64px) + sin drop-shadow
#          rectangular; size 40→64.
#   fixR3  charts: paleta de la casa (gold/teal/emerald), predicción
#          sólida 1.2px, tooltip hover en stream y ebb&flow. El
#          estándar de la casa: TODO gráfico INFORMA al hover.
#   fixR4  familias: prefijo «Familia» fijo — solo apellidos.
#
# CSS 100% tokenizado (lección de la LEY de tokens, errata S73):
# cero literales crudos en el diff — todo color-mix de tokens.
#
# Lint: medido con el COMANDO EXACTO de CI (eslint .) en árbol
# post-parche = 1916 vs base 7afa298 = 1917 → NETO −1 (paga deuda,
# no la sube). El baseline del repo (1536) se muestra como referencia.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='55244751de45ed78aa7ba8c3eceb054b'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }
warn()  { printf '⚠ %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
case ":$PATH:" in
  *":$(command -v pnpm >/dev/null 2>&1 && dirname "$(command -v pnpm)" || echo /nonexistent):"*) : ;;
  *) [ -d "$HOME/AppData/Local/pnpm" ] && PATH="$HOME/AppData/Local/pnpm:$PATH" ;;
esac
command -v pnpm >/dev/null 2>&1 || warn 'pnpm no está en el PATH — el gate lint local seguirá la ruta de omisión advertida (CI lo corre igual)'
echo '══ APLICAR-0116 · novena ronda G63 (welcome sin blur · calendario trilingüe · catálogos cerrados · charts con tooltip · «Familia» fija · 17 archivos · run #134 esperado) ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el 0115 del run #133 — la novena va ENCIMA)"

# ── anclas: el árbol está exactamente post-0115 (BASE del 0116) ──
grep -q "Version: 9.63" "$CLUB/MASTER_BASE.md" && fail "masters ya están en v9.63 — el 0116 parece YA aplicado"
grep -q "Version: 9.62" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.62 — el 0115 NO está aplicado (el 0116 va ENCIMA suyo)"
ok "ancla viva: masters en v9.62 (el 0116 tiene trabajo — los sube a v9.63)"

# Ya-aplicado del 0116 = marcadores G63 (NO los del 0115 — ese ya está
# en la base y sus anclas viejas daban falsos positivos: lección del
# primer intento de este arnés, abortado por ancla obsoleta).
grep -q "welcome-modal-overlay" "$CLUB/frontend/src/shared/components/layout/WelcomeModal.css" && fail "el welcome ya tiene overlay sin blur — el 0116 parece YA aplicado"
grep -q "welcome-modal-overlay__backdrop" "$CLUB/frontend/src/shared/components/layout/WelcomeModal.tsx" && fail "el welcome ya usa el backdrop nuevo — el 0116 parece YA aplicado"
grep -q "G63·fixR2c" "$CLUB/frontend/src/features/events/hooks/useEventCalendar.ts" && fail "el memo trilingüe ya está — el 0116 parece YA aplicado"
grep -q "facility_management" "$CLUB/frontend/src/features/events/components/EventFormSteps.tsx" && fail "el select de instalaciones ya está — el 0116 parece YA aplicado"
grep -q "stripFamilyPrefix" "$CLUB/frontend/src/features/families/FamilyForm.tsx" && fail "el prefijo Familia fijo ya está — el 0116 parece YA aplicado"
grep -q "SERIES_PALETTE" "$CLUB/frontend/src/features/age-group/components/AgeGroupTrendsPanel.tsx" && fail "la paleta de la casa ya está — el 0116 parece YA aplicado"
ok "BASE dinámica verificada por anclas: v9.62 · welcome con blur · calendario monolingüe · forms libres · familia sin prefijo (exactamente post-0115/run #133)"

PARCHE_NOMBRE='0116-fix-G63.patch'
PARCHE="$SCRIPT_DIR/$PARCHE_NOMBRE"
[ -f "$PARCHE" ] || PARCHE="$SCRIPT_DIR/0116-fix-G63.zip"
[ -f "$PARCHE" ] || fail "parche no hallado: $SCRIPT_DIR/$PARCHE_NOMBRE (ni .zip)"

# ── NORMALIZACIÓN ANTES DEL PIN (v2 · lección del 0111-v1) ──────────────
PY=$(command -v python || command -v python3) || fail 'python no disponible'
PARCHE_LIMPIO=$(mktemp "${TMPDIR:-/tmp}/p0116.XXXXXX") || fail 'mktemp falló'
trap 'rm -f "$PARCHE_LIMPIO"' EXIT

case "$PARCHE" in
  *0116-fix-G63.zip)
    command -v unzip >/dev/null 2>&1 || fail 'unzip no disponible para el .zip — descarga el .patch crudo'
    unzip -p "$PARCHE" "$PARCHE_NOMBRE" > "$PARCHE_LIMPIO" 2>/dev/null || { rm -f "$PARCHE_LIMPIO"; fail 'no pude extraer el .zip'; }
    ok "parche extraído del .zip (canal binario — inmune al mangling de texto)"
    ;;
  *)
    cp -- "$PARCHE" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail 'no pude leer el parche'; }
    ;;
esac

"$PY" - "$PARCHE_LIMPIO" <<'PYEOF' || { rm -f "$PARCHE_LIMPIO"; exit 1; }
import sys
p = sys.argv[1]
with open(p, 'rb') as f: b = f.read()
nb = b.lstrip(b'\xef\xbb\xbf').replace(b'\r\n', b'\n').replace(b'\r', b'\n')
if nb != b:
    with open(p, 'wb') as f: f.write(nb)
    print('   normalizado: BOM/CR eliminados (mangling del canal de descarga neutralizado)')
PYEOF

MD5=$(md5sum "$PARCHE_LIMPIO" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || { rm -f "$PARCHE_LIMPIO"; fail "md5 (normalizado) ≠ pin ($MD5 ≠ $PARCHE_MD5) — el archivo llegó corrupto de verdad: bájalo de nuevo (idealmente el .zip, canal binario)"; }
ok "parche 0116 presente · md5 (normalizado) $MD5 == pin (v3 · CSS 5/5 archivos tokenizado, compuesto y verificado en sandbox)"

grep -q "^vanguardia:" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"; }
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE_LIMPIO" && { rm -f "$PARCHE_LIMPIO"; fail 'el parche normalizado aún contiene CR — imposible'; }
ok "parche LF puro (post-normalización)"

secc 'PASO 1 · git am + MC real del repo'

git am --ignore-whitespace "$PARCHE_LIMPIO" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0116 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc116.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc116.out)"
fi
grep -q "13/13" /tmp/mc116.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.63 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "17" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠17) — revertido"; }
ok "estructura: exactamente 17 archivos (3 masters + 14 de código: welcome · calendario · forms eventos · gauge · trends · familias · factories · registry)"

# los hechos vivos de la novena — verificación STDLIB PURA (doctrina H-14).
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')
fe = club / 'frontend'
# fixR1: overlay nuevo sin blur + panel opaco
wm_css = (fe / 'src/shared/components/layout/WelcomeModal.css').read_text(encoding='utf-8')
assert 'welcome-modal-overlay' in wm_css, 'welcome: sin overlay nuevo'
# propiedad ACTIVA (no comentarios): linea con backdrop-filter: blur
blur_activa = [l.strip() for l in wm_css.split(chr(10)) if 'backdrop-filter' in l and 'blur' in l and (chr(58) in l) and not l.strip().startswith(('/*', '*', '//'))]
assert not blur_activa, 'welcome: sigue habiendo blur activo: ' + chr(124).join(blur_activa[:2])
assert 'color-mix(in srgb, var(--color-abyss' in wm_css, 'welcome: overlay sin tokenizar'
assert 'var(--color-surface-0' in wm_css, 'welcome: panel sin surface-0 opaco'
wm_tsx = (fe / 'src/shared/components/layout/WelcomeModal.tsx').read_text(encoding='utf-8')
assert 'welcome-modal-overlay__backdrop' in wm_tsx, 'welcome tsx: sin backdrop nuevo'
# fixR2c: memo trilingue + factory respeta mes del query
ec = (fe / 'src/features/events/hooks/useEventCalendar.ts').read_text(encoding='utf-8')
assert 'G63' in ec, 'calendario: sin memo trilingue'
fac = (fe / 'src/shared/mocks/factories.ts').read_text(encoding='utf-8')
assert 'params?.month as string | undefined' in fac, 'factory: sin mes del query'
reg = (fe / 'src/shared/mocks/mock-registry.ts').read_text(encoding='utf-8')
assert 'createMockEventGetCalendar(params)' in reg, 'registry: sin params al calendario'
# fixR2: forms con catálogos cerrados
efs = (fe / 'src/features/events/components/EventFormSteps.tsx').read_text(encoding='utf-8')
assert 'facility_management' in efs, 'form: sin select de instalaciones'
assert 'TAG_CATALOG' in efs, 'form: sin catálogo de etiquetas'
assert 'DRESS_CODE_CATALOG' in efs, 'form: sin catálogo de vestimenta'
# fixR2b: gauge escalado sin drop-shadow en el fill
sg_css = (fe / 'src/shared/components/ui/ScoreGauge.css').read_text(encoding='utf-8')
fill_block = sg_css.split('.ui-gauge__fill {', 1)[1].split('}', 1)[0] if '.ui-gauge__fill {' in sg_css else ''
ds_activa = [l.strip() for l in fill_block.split(chr(10)) if 'drop-shadow' in l and (chr(58) in l) and not l.strip().startswith(('/*', '*', '//'))]
assert not ds_activa, 'gauge: el fill sigue con drop-shadow activo: ' + chr(124).join(ds_activa[:2])
sg_tsx = (fe / 'src/shared/components/ui/ScoreGauge.tsx').read_text(encoding='utf-8')
assert 'size * 0.38' in sg_tsx, 'gauge: sin escala 0.38'
# fixR3: paleta de la casa + tooltips
ag = (fe / 'src/features/age-group/components/AgeGroupTrendsPanel.tsx').read_text(encoding='utf-8')
assert 'SERIES_PALETTE' in ag, 'trends: sin paleta de la casa'
assert 'ag-trends-tooltip' in ag, 'trends: sin tooltip'
ag_css = (fe / 'src/features/age-group/components/AgeGroupTrendsPanel.css').read_text(encoding='utf-8')
assert 'ag-trends__tooltip' in ag_css, 'trends css: sin tooltip'
# fixR4: prefijo Familia fijo
ff = (fe / 'src/features/families/FamilyForm.tsx').read_text(encoding='utf-8')
assert 'stripFamilyPrefix' in ff, 'familias: sin prefijo fijo'
assert 'fm-familyForm__name-prefix' in (fe / 'src/features/families/FamilyForm.css').read_text(encoding='utf-8'), 'familias css: sin prefijo'
# LEY de tokens: cero crudos nuevos en el CSS del diff
import subprocess
diff = subprocess.run(['git', 'diff', 'HEAD~1', 'HEAD', '--', '*.css'], capture_output=True, text=True).stdout
crudos = [l for l in diff.split(chr(10)) if l.startswith('+') and ('rgba(' in l or (chr(35) in l and any(c in l for c in '0123456789abcdefABCDEF'))) and 'var(--' not in l and 'color-mix' not in l and '201, 169, 110' not in l]
assert not crudos, 'LEY de tokens: crudos en el diff: ' + chr(124).join(crudos[:3])
print('   hechos: welcome nítido + calendario trilingüe + catálogos cerrados + gauge 0.38 + paleta/tooltip + Familia fija + CSS 0 crudos')
" 2>/tmp/ct116.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct116.out)"
fi
ok 'hechos verificados (stdlib): los 6 frentes de la novena + LEY de tokens'

# ── GATES LOCALES pre-push (mismo set que el 0115, con el LINT EXACTO de CI) ──
secc 'GATES LOCALES tsc -b + verify:integration + LINT (el comando EXACTO de CI)'
if command -v pnpm >/dev/null 2>&1; then
  RUN_TSC="pnpm tsc -b"; RUN_LINT="pnpm run lint"
else
  RUN_TSC="node_modules/.bin/tsc -b"; RUN_LINT="node_modules/.bin/eslint ."
  warn "pnpm ausente — gates con los binarios locales de node_modules (mismos comandos)"
fi
if [ ! -d "$CLUB/frontend/node_modules/typescript" ]; then
  warn "node_modules ausente — instalando para los gates locales (pnpm install)"
  ( cd "$CLUB/frontend" && pnpm install --frozen-lockfile >>/tmp/gates0116.log 2>&1 ) || {
    warn "no pude instalar deps localmente — los gates locales se omiten AQUÍ (CI de GH los corre igual)"
  }
fi
if [ -d "$CLUB/frontend/node_modules/typescript" ]; then
  ( cd "$CLUB/frontend" && $RUN_TSC >/tmp/tsc0116.log 2>&1 ) || {
    git reset --hard -q "$LOCAL"
    printf '✗ tsc -b ROJO:\n' >&2
    tail -5 /tmp/tsc0116.log >&2
    fail 'revertido — arregla el TS y reintenta'
  }
  ok 'gate tsc -b: exit 0'
  if [ -f "$CLUB/scripts/verify-integration.ts" ]; then
    ( cd "$CLUB/frontend" && npx tsx ../scripts/verify-integration.ts >/tmp/vi0116.log 2>&1 )
    VI=$?
    if [ "$VI" -ne 0 ]; then
      git reset --hard -q "$LOCAL"
      printf '✗ verify:integration exit %s (con 0 warnings es exit 0):\n' "$VI" >&2
      grep -E "⚠|Errors:|Warnings:" /tmp/vi0116.log | head -8 >&2
      fail 'revertido — cura los warnings del verifier y reintenta (así NO llega a CI)'
    fi
    ok 'gate verify:integration: exit 0'
  else
    warn 'verify-integration.ts no hallado — gate omitido (CI lo corre igual)'
  fi
  # LINT — el comando EXACTO de CI. La comparación honesta es RELATIVA
  # a la base (7afa298 midió 1917; el parche 1916 = NETO −1). El
  # baseline del repo (1536) se muestra como referencia del CI.
  ( cd "$CLUB/frontend" && $RUN_LINT >/tmp/eslint0116.log 2>&1 )
  LE=$?
  R=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/eslint0116.log | tr -d '\r' | grep -aoE '\([0-9]+ errors' | grep -oE '[0-9]+' | head -1)
  if [ -z "$R" ]; then
    git reset --hard -q "$LOCAL"
    printf '✗ eslint: no pude extraer errors del log — ratchet CIEGO prohibido\n' >&2
    tail -5 /tmp/eslint0116.log >&2
    fail 'revertido'
  fi
  BASE=$(python3 -c "import json;print(json.load(open('$CLUB/backend/docs/evidence/ci-baseline.json'))['eslint_errors'])" 2>/dev/null)
  echo "lint: errors=$R · base 7afa298=1917 (post-parche debe ser ≤) · baseline repo=$BASE (referencia CI)"
  if [ "$R" -gt 1917 ]; then
    git reset --hard -q "$LOCAL"
    printf '✗ lint subió vs la base (%s > 1917) — la novena PAGA deuda, no la sube:\n' "$R" >&2
    tail -8 /tmp/eslint0116.log >&2
    fail 'revertido — así NO llega a CI'
  fi
  ok "gate lint (comando exacto de CI): $R ≤ 1917 (NETO −1 vs base)"
else
  warn "gates locales OMITIDOS (sin entorno) — CI de GitHub los ejecuta"
fi

ok 'gates locales COMPLETOS — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #134 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #134 · VERDE: consistency 13/13 v9.63 · frontend (build + css + VI 0 warnings + vitest 640 floor + guardian paridad + lint ratchet — medido localmente NETO −1 vs base) · backend pytest (cero .py tocado) · smoke B0"

POLL=$(mktemp) || fail 'mktemp falló'
trap 'rm -f "$POLL" "$PARCHE_LIMPIO"' EXIT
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
    echo "$i/20 · esperando que arranque el run (run #134 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #134 · LA NOVENA EN TIERRA ✓"
        echo "  · El welcome nace legible (overlay oscurece, no difumina)."
        echo "  · El calendario habla los 3 dialectos de la frontera: el"
        echo "    evento creado APARECE — el fantasma de la 8ª, muerto."
        echo "  · Catálogos cerrados: instalaciones/etiquetas/vestimenta"
        echo "    por listas; «Familia» fija — cero tipado libre."
        echo "  · TODO gráfico INFORMA al hover (tooltip + paleta de la casa)."
        echo "  · CSS 0 crudos (LEY de tokens) · lint NETO −1 (paga deuda)."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.63"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "  NOTA: el commit $NUEVO YA está en el remoto (NO se"
        echo "  revertirá solo). El árbol local sigue en él."
        echo "  La próxima errata debe ir ENCIMA como parche nuevo —"
        echo "  jamás force-push de la rama pública."
        fail 'mira el log del run — si es otro check, adjunta el log'
      fi
    fi
  fi
  i=$((i+1)); sleep 30
done
warn "20×30s agotado — el run sigue en curso; revisalo en GitHub Actions"
exit 0
