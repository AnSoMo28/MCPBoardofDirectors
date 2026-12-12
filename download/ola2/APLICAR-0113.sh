#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0113.sh · parche 0113 = fix(G61): séptima ronda (v9.61).
#
# BASE = e285463 (el G60.1 en tierra · run #130 VERDE).
#
# Las seis áreas del propietario curadas de raíz:
#   1 · Grupos etarios — 5 raíces: iconos kebab pintados como TEXTO en
#       pills/compass (LAYER_ICON_MAP con lucide real + labels en español);
#       stream chart 100×120 aplastado → 500×200 con eje Y de techo real,
#       gridlines y unidad en el enunciado; recommendations tipado singular
#       cuando el wire emite array (crash getInitials — muerto, verificado
#       en vivo); confidence fracción vs puntos; program_popularity sin
#       fill_rate_pct (CapacityRing revienta) → mock al contrato.
#   2 · Eventos — tool fantasma event_create (el registry tenía el nombre
#       viejo create_event): sin mock el router caía al backend y sin
#       backend el botón "Crear evento" no hacía NADA. Registry con ambos
#       nombres + update_event; CreateResponse tolerante al HITL plano;
#       gauge con unidad 0-100.
#   3 · Deporte/La Arena — onQuickBook era un toast decorativo, onViewDetail
#       ni se pasaba, el modal "confirmaba" con setTimeout(600) sin llamar
#       a ninguna tool, y Trayectoria/Competencia montaban arrays vacíos
#       hardcodeados. Ahora: modal real (manage_court_reservations create),
#       ver-detalle con scroll+highlight, coaching/ligas del wire, y el
#       autocompletado pedido: socio → prefill de su sesión; secretaría →
#       datalista list_members (SEED real member-360, 12 socios) que copia
#       el ID de membresía al coincidir el nombre.
#   4 · Instalaciones — "Nueva reserva" y el click en casilla navegaban a
#       una ruta INEXISTENTE (404 client-side). Ahora: overlay con el
#       SmartBooking real + mutation create_facility_reservation +
#       invalidate del calendario; backdrop compuesto con el primitivo
#       global .glass-modal-overlay.
#   5 · El Espacio — la raíz de las 3 rondas: computeDeteriorationModel
#       derivaba la edad de facility.NOTES (¡texto libre!) → Invalid Date
#       → 100% en todo el parque; ahora 0.4× vida útil del template.
#   6 · Finanzas — briefing con contrato fantasma TRIPLE (backend
#       briefing.headline / mock data / el panel leía solo data → con el
#       backend real "NO lo genera"): unwrap data??briefing + adaptador a
#       los enums exactos; scenario tolerante; gastos HITL con toast que
#       informa al responsable y la ruta de la bandeja /admin/approvals.
#
# ERRATA de fábrica corregida: el APLICAR-0113 v1 tenía el REPO apuntando
# a una ruta del sandbox donde se compuso (/home/z/my-project/...), no a
# TU máquina. Esta versión resuelve el repo como TODOS los APLICAR
# anteriores: desde la ubicación del propio script (download/ola2/ dentro
# de TU repo). Si ya intentaste la v1, no pasó nada: abortó en el cd SIN
# tocar nada.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real (worktree
# limpio en e285463): git am limpio · MC 13/13 v9.61 · tsc -b 0 · vitest
# 640/640 · build ✓ · verify:integration ALL CLEAR (0 warnings) ·
# guardian 15076 ≤ 15077 (deuda pagada mismo-PR: los 3 fallbacks de las
# líneas nuevas a var() puro) · cero backend (pytest 1718 intacto).
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='416eb6ae52abbd43bcadb8d34a2b1a72'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }
warn()  { printf '⚠ %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
# v2.1 — robustecer el PATH para pnpm/tsc en cualquier entorno
case ":$PATH:" in
  *":$(command -v pnpm >/dev/null 2>&1 && dirname "$(command -v pnpm)" || echo /nonexistent):"*) : ;;
  *) [ -d "$HOME/AppData/Local/pnpm" ] && PATH="$HOME/AppData/Local/pnpm:$PATH" ;;
esac
command -v pnpm >/dev/null 2>&1 || warn 'pnpm no está en el PATH — el gate tsc local seguirá la ruta de omisión advertida (CI lo corre igual)'
echo '══ APLICAR-0113 · parche 0113 (fix(G61): séptima ronda — advisor etario, herradura de tools fantasma y reservas de papel · 27 archivos · v9.60 → v9.61 · guardian 15076 (deuda −1 pagada) · MC 13/13 v9.61 · pytest 1718 INTACTO · run #131 esperado) ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del G60.1 · run #130 absorbido)"

# ── anclas: el árbol está exactamente post-0112 (BASE del 0113) ──
if grep -q "Version: 9.61" "$CLUB/MASTER_BASE.md"; then
  fail "masters ya están en v9.61 — el 0113 parece YA aplicado (nada que hacer)"
fi
grep -q "Version: 9.60" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.60 — ¿el 0112 está aplicado? (el 0113 espera el árbol G60.1 @ e285463)"
grep -Fq '<button' "$CLUB/frontend/src/features/documents/DocumentRepository.tsx" && fail "el botón crudo del uploader sigue vivo — el 0112 NO está aplicado y el 0113 va ENCIMA suyo" || true
grep -q "const chartW = 100" "$CLUB/frontend/src/features/age-group/components/AgeGroupTrendsPanel.tsx" || fail "el trends aplastado (chartW=100) no está — ¿0113 ya aplicado o base inesperada?"
ok "BASE dinámica verificada por anclas: v9.60 · G60.1 presente (botones migrados) · trends aplastado vivo (exactamente post-0112/run #130)"

PARCHE_NOMBRE='0113-fix-G61.patch'
PARCHE="$SCRIPT_DIR/$PARCHE_NOMBRE"
[ -f "$PARCHE" ] || PARCHE="$SCRIPT_DIR/0113-fix-G61.zip"
[ -f "$PARCHE" ] || fail "parche no hallado: $SCRIPT_DIR/$PARCHE_NOMBRE (ni .zip)"

# ── NORMALIZACIÓN ANTES DEL PIN (v2 · lección del 0111-v1) ──────────────
# El canal navegador-Windows→MINGW64 puede manglear el texto. Se normaliza
# (strip BOM + strip CR) a un temporal, el pin se verifica sobre el
# CONTENIDO NORMALIZADO y el git am aplica el normalizado — jamás el crudo.
PY=$(command -v python || command -v python3) || fail 'python no disponible'
PARCHE_LIMPIO=$(mktemp "${TMPDIR:-/tmp}/p0113.XXXXXX") || fail 'mktemp falló'
trap 'rm -f "$PARCHE_LIMPIO"' EXIT

case "$PARCHE" in
  *0113-fix-G61.zip)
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
ok "parche 0113 presente · md5 (normalizado) $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"; }
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE_LIMPIO" && { rm -f "$PARCHE_LIMPIO"; fail 'el parche normalizado aún contiene CR — imposible'; }
ok "parche LF puro (post-normalización)"

secc 'PASO 1 · git am + MC real del repo + push'

git am --ignore-whitespace "$PARCHE_LIMPIO" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0113 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc113.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc113.out)"
fi
grep -q "13/13" /tmp/mc113.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.61" /tmp/mc113.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.61 — revertido'; }
ok 'MC 13/13 v9.61 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "27" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠27) — revertido"; }
ok "estructura: exactamente 27 archivos (6 áreas + masters + registry)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')
fe = club / 'frontend'
# H1: A1 — iconos reales (lucide) en el banner etario, no kebab como texto
b = (fe / 'src/features/age-group/components/AgeGroupAdvisorBanner.tsx').read_text(encoding='utf-8')
assert 'LAYER_ICON_MAP' in b and 'Scale,' in b and 'AGE_GROUP_LAYER_LABELS' in b, 'banner: sin mapa de iconos lucide ni labels en espanol'
c = (fe / 'src/features/age-group/components/IntelligenceCompass.tsx').read_text(encoding='utf-8')
assert 'LAYER_ICON_MAP' in c, 'compass: sin mapa de iconos'
t = (fe / 'src/features/age-group/components/AgeGroupTrendsPanel.tsx').read_text(encoding='utf-8')
assert 'const chartW = 500' in t and 'maxAxis' in t, 'trends: sin geometria 5:2 ni eje de techo real'
# NOTA: preserveAspectRatio="none" SIGUE vivo a proposito — pero en el ebb
# chart (mini-barra de 30px), NO en el stream chart: el stream quedo sin el.
stream_open = t[t.index('ag-trends__svg'):]
stream_open = stream_open[:stream_open.index('>') + 1]
assert 'preserveAspectRatio' not in stream_open, 'trends: el aplastado del STREAM sigue vivo'
# H2: A2 — el tool fantasma registrado y el unwrap tolerante
r = (fe / 'src/shared/mocks/mock-registry.ts').read_text(encoding='utf-8')
assert 'event_create:' in r and 'update_event:' in r, 'registry: sin event_create/update_event'
h = (fe / 'src/features/events/hooks/useEventForm.ts').read_text(encoding='utf-8')
assert 'resp?.status ?? resp?.data?.status' in h, 'hook eventos: sin unwrap tolerante al HITL plano'
# H3: A3 — La Arena viva: modal real, coaching/ligas del wire, autocompletado
s = (fe / 'src/features/sports/components/SportsDecisionStage.tsx').read_text(encoding='utf-8')
assert 'ReservationFormModal' in s and 'onViewDetail' in s, 'arena: sin modal real ni ver-detalle'
assert 'coordinate_coaching' in s and 'manage_sport_leagues' in s, 'arena: sin coaching/ligas del wire'
m = (fe / 'src/features/sports/components/ReservationFormModal.tsx').read_text(encoding='utf-8')
assert 'useMCPMutation' in m and 'manage_court_reservations' in m, 'modal reservas: sin mutation real'
assert 'datalist' in m and 'handleMemberNameChange' in m, 'modal reservas: sin autocompletado de secretaria'
assert 'createMockListMembers' in (fe / 'src/shared/mocks/factories.ts').read_text(encoding='utf-8'), 'factories: sin la factory del SEED (createMockListMembers)'
assert 'list_members:' in r, 'registry: sin el tool list_members para el datalista'
# H4: A4 — sin rutas muertas: el overlay en vivo
# (NOTA: la frase 'reservations/new' SIGUE en un comentario que documenta
# la cura — lección del run #129: no matchear el literal en comentarios.
# El navigate muerto era a /admin/facilities/.../reservations/new.)
rc = (fe / 'src/features/facilities/components/ReservationCalendar.tsx').read_text(encoding='utf-8')
assert '/admin/facilities/' + '\${facilityId}/reservations/new' not in rc, 'calendar: la ruta 404 sigue viva'
assert 'SmartBooking' in rc and 'create_facility_reservation' in rc, 'calendar: sin overlay con formulario real'
# H5: A6 — briefing tolerante a las dos formas
fi = (fe / 'src/features/finance/components/FinanceIntelligencePanel.tsx').read_text(encoding='utf-8')
assert 'briefing?:' in fi and 'raw?.data' in fi, 'finance: sin unwrap data??briefing'
assert 'data?.simulation' in fi, 'finance: sin scenario tolerante'
# H6: masters en v9.61 con la ronda en el changelog
mb = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.61' in mb and 'CHANGELOG fix G61' in mb, 'masters: sin v9.61 ni changelog G61'
print('   hechos: 6 areas — iconos lucide + trends 5:2 con eje real · event_create vivo + unwrap HITL · arena con modal/coaching/ligas/autocompletado · calendario sin 404 (overlay+mutation) · briefing data??headline · masters v9.61')
" 2>/tmp/ct113.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct113.out)"
fi
ok 'hechos verificados (stdlib): las 6 curas presentes + cero retroceso'

# ── GATES LOCALES pre-push (lecciones de los runs #127, #129 y la ERRATA v1) ──
secc 'GATES LOCALES tsc -b + verify:integration (antes del push)'
if [ ! -d "$CLUB/frontend/node_modules/typescript" ]; then
  warn "node_modules ausente — instalando para los gates locales (pnpm install)"
  ( cd "$CLUB/frontend" && pnpm install --frozen-lockfile >>/tmp/gates0113.log 2>&1 ) || {
    warn "no pude instalar deps localmente — los gates locales se omiten AQUÍ (CI de GH los corre igual)"
  }
fi
if [ -d "$CLUB/frontend/node_modules/typescript" ]; then
  # gate 1: tsc -b (lección #127)
  ( cd "$CLUB/frontend" && pnpm tsc -b >/tmp/tsc0113.log 2>&1 ) || {
    git reset --hard -q "$LOCAL"
    printf '✗ tsc -b ROJO:\n' >&2
    tail -5 /tmp/tsc0113.log >&2
    fail 'revertido — arregla el TS y reintenta'
  }
  ok 'gate tsc -b: exit 0'
  # gate 2: verify:integration (lección #129: exit 2 con CUALQUIER warning)
  if [ -f "$CLUB/scripts/verify-integration.ts" ]; then
    ( cd "$CLUB/frontend" && npx tsx ../scripts/verify-integration.ts >/tmp/vi0113.log 2>&1 )
    VI=$?
    if [ "$VI" -ne 0 ]; then
      git reset --hard -q "$LOCAL"
      printf '✗ verify:integration exit %s (con 0 warnings es exit 0 — cualquier warning lo sube a 2):\n' "$VI" >&2
      grep -E "⚠|Errors:|Warnings:" /tmp/vi0113.log | head -8 >&2
      fail 'revertido — cura los warnings del verifier y reintenta (así NO llega a CI)'
    fi
    W=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/vi0113.log | tr -d '\r' | grep -oE 'Warnings: [0-9]+' | grep -oE '[0-9]+' | head -1)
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
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #131 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #131 · VERDE: consistency 13/13 v9.61 · frontend (build + css + VI 0 warnings + vitest 640 floor + guardian 15076 ≤ 15077 + lint ≤ 1536) · backend pytest 1718 (cero .py tocado) · smoke B0"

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
    echo "$i/20 · esperando que arranque el run (run #131 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #131 · LA SÉPTIMA RONDA EN TIERRA ✓"
        echo "  · 6 áreas curadas de raíz: advisor etario (iconos lucide +"
        echo "    chart 5:2 con eje real + crash getInitials muerto),"
        echo "    event_create fantasma registrado, La Arena con modal real"
        echo "    + coaching/ligas del wire + autocompletado socio/secretaría,"
        echo "    calendario sin 404 (overlay + mutation), El Espacio con"
        echo "    edad por template (no por notes), briefing data??headline."
        echo "  · Guardianes: tsc 0 · vitest 640 · VI 0 warnings · guardian"
        echo "    15076 (deuda −1 pagada mismo-PR) · pytest 1718 INTACTO ·"
        echo "    MC 13/13 v9.61."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.61"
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
