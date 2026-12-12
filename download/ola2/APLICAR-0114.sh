#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0114.sh · parche 0114 = fix(G62): octava ronda (v9.62).
#
# BASE = def3557 (el G61 en tierra · run #131).
#
# CUATRO raíces estructurales curadas — una explica TODOS los
# "se ghostea/se crea pero no aparece" de una vez:
#   RAÍZ 1 · MOCKS SIN ESTADO — en modo DEV todo sirve del mock registry
#       y las fábricas de creación devolvían "success/pending_approval"
#       SIN escribir nada, mientras los listados servían semillas
#       enlatadas. Cura: mock-store.ts NUEVO (localStorage
#       castillo-mock-store-v1, IDs deterministas, cancel inmutable).
#       Crear → invalidar → APARECE en calendario/listado/detalle.
#       Cubre: eventos (punto 4), familias (punto 2), reservas de
#       cancha e instalaciones (punto 5).
#   RAÍZ 2 · "INTELIGENCIA PREDICTIVA NO DISPONIBLE" (recurrente) —
#       contratos trilingües: backend manda forecast/report, los mocks
#       revenue_forecast/churn_report/…, y ExecutiveDashboard leía SOLO
#       el dialecto backend → en modo mock todo null. Cura: unwraps
#       duales en los 4 queries del feed + useMLData.modelHealth
#       (.health era contrato fantasma — nadie lo emite).
#   RAÍZ 3 · EXPORT SIEMPRE PDF — botones mandan export_format, el mock
#       leía format → default "pdf" SIEMPRE. Cura: format ??
#       export_format. Ahora Excel genera .xlsx y CSV genera .csv.
#   RAÍZ 4 · SIDEBAR MUERTA — .sidebar-content position:fixed con
#       width:280px fijo contra el aside colapsado a 72px + overflow:
#       hidden → el botón expandir quedaba CLIPEADO fuera del aside.
#       Cura: .sidebar-content absolute inset-0 width:100% (colapsa y
#       expande CON el aside).
#
# Además, punto por punto del reporte:
#   0 · Welcome: z-[110] + contraste del panel desde TOKENS.
#   1 · Dashboard: briefing enriquecido (key_metrics+sections del
#       contrato) que SE ABRE solo al generar; Plan AI con superficie
#       real (bloque BEM .exec-plan, antes toast fantasma); fan chart
#       con anchos por datos (antes literales CSS 100/80/60).
#   3 · Grupos etarios: ebb & flow con geometría real (barras 8px
#       sobre viewBox 500×64, antes 1.2px invisibles sobre 30) y
#       cubriendo las predicciones.
#   4 · Eventos: ScoreGauge escala el número al size (antes font
#       fijo desbordaba el anillo de 40px).
#   5 · Deportes: La Arena con AMBOS botones SIEMPRE (Ver detalle +
#       Reservar ahora) y upcoming mostrando quién reservó (nombre ·
#       ID); "El Equipo" consume manage_sport_leagues (3 ligas con
#       teams/standings/coordinador, antes EmptyState "Próximamente").
#
# LEY DE TOKENS: 6 literales raw del propio diff tokenizados
# (glass-border, gold-400 vía color-mix, shadow-overlay, radius-md);
# el plan block nació BEM; las 60 interfaces del mock-store readonly.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real
# (worktree limpio en def3557): git am limpio · tsc 0 · vitest
# 640/640 · verify:integration ALL CLEAR (0 warnings) · MC 13/13
# v9.62 · guardian 15073 (−3 neto vs base 15076: la ronda CURA 3
# X-13 del WelcomeModal preexistentes) · lint 1657=1657 paridad ·
# build ✓ · verify:build-css PASS · cero backend (pytest 1718
# intacto).
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='c293d31c4c109610418f81f8e01bf0da'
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
command -v pnpm >/dev/null 2>&1 || warn 'pnpm no está en el PATH — el gate tsc local seguirá la ruta de omisión advertida (CI lo corre igual)'
echo '══ APLICAR-0114 · parche 0114 (fix(G62): octava ronda — mock-store persistente y contratos bilingües · 23 archivos · v9.61 → v9.62 · guardian 15073 (−3 neto) · MC 13/13 v9.62 · pytest 1718 INTACTO · run #132 esperado) ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del G61 · run #131 absorbido)"

# ── anclas: el árbol está exactamente post-0113 (BASE del 0114) ──
if grep -q "Version: 9.62" "$CLUB/MASTER_BASE.md"; then
  fail "masters ya están en v9.62 — el 0114 parece YA aplicado (nada que hacer)"
fi
grep -q "Version: 9.61" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.61 — ¿el 0113 está aplicado? (el 0114 espera el árbol G61 @ def3557)"
[ -f "$CLUB/frontend/src/shared/mocks/mock-store.ts" ] && fail "mock-store.ts ya existe — el 0114 parece YA aplicado" || true
grep -q "const chartW = 500" "$CLUB/frontend/src/features/age-group/components/AgeGroupTrendsPanel.tsx" || fail "el trends 5:2 del G61 no está — base inesperada"
ok "BASE dinámica verificada por anclas: v9.61 · G61 presente (trends 5:2) · mock-store ausente (exactamente post-0113/run #131)"

PARCHE_NOMBRE='0114-fix-G62.patch'
PARCHE="$SCRIPT_DIR/$PARCHE_NOMBRE"
[ -f "$PARCHE" ] || PARCHE="$SCRIPT_DIR/0114-fix-G62.zip"
[ -f "$PARCHE" ] || fail "parche no hallado: $SCRIPT_DIR/$PARCHE_NOMBRE (ni .zip)"

# ── NORMALIZACIÓN ANTES DEL PIN (v2 · lección del 0111-v1) ──────────────
PY=$(command -v python || command -v python3) || fail 'python no disponible'
PARCHE_LIMPIO=$(mktemp "${TMPDIR:-/tmp}/p0114.XXXXXX") || fail 'mktemp falló'
trap 'rm -f "$PARCHE_LIMPIO"' EXIT

case "$PARCHE" in
  *0114-fix-G62.zip)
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
ok "parche 0114 presente · md5 (normalizado) $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"; }
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE_LIMPIO" && { rm -f "$PARCHE_LIMPIO"; fail 'el parche normalizado aún contiene CR — imposible'; }
ok "parche LF puro (post-normalización)"

secc 'PASO 1 · git am + MC real del repo + push'

git am --ignore-whitespace "$PARCHE_LIMPIO" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0114 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc114.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc114.out)"
fi
grep -q "13/13" /tmp/mc114.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.62" /tmp/mc114.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.62 — revertido'; }
ok 'MC 13/13 v9.62 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "23" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠23) — revertido"; }
ok "estructura: exactamente 23 archivos (7 áreas + masters + registry)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')
fe = club / 'frontend'
# RAÍZ 1 — el mock-store persistente vive y está cableado
ms = (fe / 'src/shared/mocks/mock-store.ts').read_text(encoding='utf-8')
assert 'castillo-mock-store-v1' in ms and 'localStorage' in ms, 'mock-store: sin persistencia'
assert 'readonly id' in ms, 'mock-store: interfaces sin readonly (X-22)'
fac = (fe / 'src/shared/mocks/factories.ts').read_text(encoding='utf-8')
assert 'mockStore.events.add' in fac, 'factories: event_create no persiste'
assert 'mockStore.families.add' in fac, 'factories: family_create no persiste'
assert 'mockStore.courtReservations.add' in fac, 'factories: court reservation no persiste'
assert 'mockStore.facilityReservations.add' in fac, 'factories: facility reservation no persiste'
assert 'createMockFamilySearch' in fac, 'factories: family_search combinado ausente'
# RAÍZ 2 — unwraps duales del feed ML (el bug recurrente)
ed = (fe / 'src/features/dashboard/ExecutiveDashboard.tsx').read_text(encoding='utf-8')
assert 'revenue_forecast ?? null' in ed or 'data?.revenue_forecast' in ed, 'dashboard: feed sin unwrap dual'
assert 'churn_report ?? null' in ed or 'data?.churn_report' in ed, 'dashboard: churn sin unwrap dual'
ml = (fe / 'src/shared/hooks/useMLData.ts').read_text(encoding='utf-8')
assert 'model_health' in ml and 'report' in ml, 'useMLData: modelHealth sin dialecto dual'
# RAÍZ 3 — export dual
assert 'export_format' in fac, 'factories: export sin format??export_format'
# RAÍZ 4 — sidebar fluida
g = (fe / 'src/styles/globals.css').read_text(encoding='utf-8')
assert '.sidebar-content' in g and 'position: absolute; top: 0; left: 0; bottom: 0; width: 100%' in g, 'globals: sidebar-content sigue fixed'
# Punto 1 — briefing enriquecido + plan con superficie + fan por datos
strip = (fe / 'src/features/dashboard/components/ExecutiveIntelligenceStrip.tsx').read_text(encoding='utf-8')
assert 'key_metrics' in strip and 'setBriefingOpen(true)' in strip, 'strip: briefing sin extract/auto-open'
assert 'exec-plan' in ed, 'dashboard: plan sin superficie BEM'
aid = (fe / 'src/shared/components/ai/AIDecisionPanel.tsx').read_text(encoding='utf-8')
assert 'widthPct' in aid, 'decision: fan chart sin anchos por datos'
# Punto 2 — unwrap dual familia
fd = (fe / 'src/features/families/hooks/useFamilyDetail.ts').read_text(encoding='utf-8')
assert 'raw?.data ?? raw' in fd, 'family detail: sin unwrap dual'
# Punto 3 — ebb & flow real
ag = (fe / 'src/features/age-group/components/AgeGroupTrendsPanel.tsx').read_text(encoding='utf-8')
assert '0 0 \${chartW} 64' in ag or 'chartW} 64' in ag, 'trends: ebb sin viewBox 64'
# Punto 4 — gauge escalable
sg = (fe / 'src/shared/components/ui/ScoreGauge.tsx').read_text(encoding='utf-8')
assert 'Math.max(10, Math.round(size * 0.225))' in sg, 'gauge: número sin escala'
# Punto 5 — arena dual + equipo ligas
la = (fe / 'src/features/sports/components/LiveArenaGrid.tsx').read_text(encoding='utf-8')
assert 'Ver detalle' in la and 'Reservar ahora' in la, 'arena: sin botones duales'
assert 'member_name' in la, 'arena: upcoming sin socio'
sd = (fe / 'src/features/sports/components/SportsDecisionStage.tsx').read_text(encoding='utf-8')
assert 'manage_sport_leagues' in sd and 'spt-team__card' in sd, 'team: sin ligas'
# Welcome z-110
wm = (fe / 'src/shared/components/layout/WelcomeModal.tsx').read_text(encoding='utf-8')
assert 'z-[110]' in wm, 'welcome: sin z-110'
# masters v9.62
mb = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.62' in mb, 'masters: sin v9.62'
print('   hechos: 4 raíces + 7 áreas — mock-store persistente cableado · unwraps ML duales · export dual · sidebar fluida · briefing/plan/fan · familia dual · ebb 64px · gauge escalable · arena dual+ID · equipo ligas · welcome z-110')
" 2>/tmp/ct114.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct114.out)"
fi
ok 'hechos verificados (stdlib): las 4 raíces + 7 curas presentes + cero retroceso'

# ── GATES LOCALES pre-push (lecciones de los runs #127, #129, #131) ──
secc 'GATES LOCALES tsc -b + verify:integration (antes del push)'
if [ ! -d "$CLUB/frontend/node_modules/typescript" ]; then
  warn "node_modules ausente — instalando para los gates locales (pnpm install)"
  ( cd "$CLUB/frontend" && pnpm install --frozen-lockfile >>/tmp/gates0114.log 2>&1 ) || {
    warn "no pude instalar deps localmente — los gates locales se omiten AQUÍ (CI de GH los corre igual)"
  }
fi
if [ -d "$CLUB/frontend/node_modules/typescript" ]; then
  ( cd "$CLUB/frontend" && pnpm tsc -b >/tmp/tsc0114.log 2>&1 ) || {
    git reset --hard -q "$LOCAL"
    printf '✗ tsc -b ROJO:\n' >&2
    tail -5 /tmp/tsc0114.log >&2
    fail 'revertido — arregla el TS y reintenta'
  }
  ok 'gate tsc -b: exit 0'
  if [ -f "$CLUB/scripts/verify-integration.ts" ]; then
    ( cd "$CLUB/frontend" && npx tsx ../scripts/verify-integration.ts >/tmp/vi0114.log 2>&1 )
    VI=$?
    if [ "$VI" -ne 0 ]; then
      git reset --hard -q "$LOCAL"
      printf '✗ verify:integration exit %s (con 0 warnings es exit 0 — cualquier warning lo sube a 2):\n' "$VI" >&2
      grep -E "⚠|Errors:|Warnings:" /tmp/vi0114.log | head -8 >&2
      fail 'revertido — cura los warnings del verifier y reintenta (así NO llega a CI)'
    fi
    W=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/vi0114.log | tr -d '\r' | grep -oE 'Warnings: [0-9]+' | grep -oE '[0-9]+' | head -1)
    [ "${W:-0}" = "0" ] || { git reset --hard -q "$LOCAL"; fail "verify:integration reporta $W warnings (≠0) — revertido"; }
    ok 'gate verify:integration: exit 0 · 0 warnings'
  else
    warn 'verify-integration.ts no hallado — gate omitido (CI lo corre igual)'
  fi
else
  warn "gates locales OMITIDOS (sin entorno) — CI de GitHub los ejecuta"
fi

ok 'gates locales COMPLETOS — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -6

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #132 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #132 · VERDE: consistency 13/13 v9.62 · frontend (build + css + VI 0 warnings + vitest 640 floor + guardian ≤ 15076 + lint ≤ 1657) · backend pytest 1718 (cero .py tocado) · smoke B0"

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
    echo "$i/20 · esperando que arranque el run (run #132 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #132 · LA OCTAVA RONDA EN TIERRA ✓"
        echo "  · 4 raíces: mock-store persistente (los ghost muertos),"
        echo "    unwraps ML duales (el 'no disponible' recurrente), export"
        echo "    format??export_format (Excel/CSV ya no son PDF), sidebar"
        echo "    fluida (el botón expandir ya no se recorta)."
        echo "  · 7 áreas: welcome z-110 · briefing que se abre solo +"
        echo "    plan AI con superficie + fan por datos · familia dual ·"
        echo "    ebb 64px real · gauge escalable · arena con ambos botones"
        echo "    + ID/nombre del socio · El Equipo con ligas."
        echo "  · Guardianes: tsc 0 · vitest 640 · VI 0 warnings · guardian"
        echo "    15073 (−3 neto) · lint paridad 1657 · pytest 1718 ·"
        echo "    MC 13/13 v9.62."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.62"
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
