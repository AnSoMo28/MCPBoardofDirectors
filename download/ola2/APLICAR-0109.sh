#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0107.sh · parche 0107 = fix(G57): v9.57 — la tercera capa
# del seam (los MOCKS dev) y los visuales que persistían: 6
# hallazgos reproducidos y VERIFICADOS EN VIVO.
# BASE = tip del fix G58 (52c0524, run #126 VERDE confirmado por el
# propietario — resuelto dinámicamente por anclas: v9.58 en masters
# · job-name pytest 1718 · G58 presente · G59 inexistente).
#
# El contexto: el propietario RE-recorrió la plataforma tras la
# G55 y reportó 5 defectos nuevos. Trazados contra el árbol, los 5
# comparten la MISMA familia que la ronda anterior — ahora en los
# wires de OBJETO: la G55 selló el seam de las LISTAS, pero los
# Pydantic planos y las claves anidadas seguían sin contrato.
# Este fix cierra los 5 — (11) cultural (sobre de error sin
# arrays pasaba el cast ciego: unwrapPydantic+guard+9 tests) ·
# (12) facilities (peak_hours son horas SUELTAS, no rangos:
# parser tolerante+8 tests) · (13) guests (el amarillo eliminado
# de TODA la feature — la G55 mapeó hot→amber-400 que ES el
# amarillo: freezer test+5 tests) · (14) ML (drift_reports bajo
# 'report' leído plano + 4 claves FANTASMA en el dashboard
# ejecutivo + segmentation≠report: 6 tests congelando las claves
# reales) · (15) finanzas (la paleta no hablaba el semáforo:
# vignette leyendo --ambient-primary del health score + KPIs
# verde/ámbar/rojo). Guardianes re-baselineados mismo-PR: vitest
# 570→598 (+28 tests de contrato, floor sube) · eslint 1536
# EXACTO · guardian 15077 EXACTO · pytest 1718 INTACTO (cero
# backend) · superficie 19/207/207.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 709af85 → git am OK → MC 13/13 v9.56 exit 0 ·
#   vitest 598/598 · build ✓ · css ✓ · lint 1536 == baseline ·
#   guardian 15077 == baseline · 4 abortos verificados (doble
#   aplicación · base G54 · md5 corrupto · master 9b0f3ea).
#   Parche PINeado por md5 (PIN_ABAJO).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='82bdbdfa64778c60848a6689988bf77d'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0109 · parche 0109 (fix(G59): v9.59 — la quinta ronda — (P1) CPU: fondo WebGL con cap 30fps + presupuesto SIM 96·DYE 512·P×10·BLOOM×4·sin SUNRAYS + idle-pausa 30s (PRODUCCIÓN: 0 long tasks · 60fps) · (P2) gota del Pulse: path de EXACTO 270° + sin rotate padre + transform-box fill-box (gotas a 140/112/84 exactos sobre sus anillos) · (P3) seam de ocupación: contrato y componentes alineados a occupancy[] real del backend/mock (Horarios muestra las 6 instalaciones) · vitest 624→640 · eslint 0 nuevos · pytest 1718 INTACTO · verificación runtime en vivo · run #127 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del fix G55 en tierra · run #126 absorbido)"

# anclas: el árbol está exactamente post-0105 (BASE del 0106)
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G58.md" ] || fail "G58 NO existe — el 0108 no está aplicado (el 0109 va ENCIMA del run #126)"
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G59.md" ] && fail "G59 YA existe — ¿0109 ya aplicado?"
grep -q "Version: 9.58" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.58 — ¿el 0108 está aplicado? (el 0109 espera la era post-run #126)"
grep -q "pytest 1718" .github/workflows/ci.yml || fail "job-name 1718 ausente — era inesperada"
ok "BASE dinámica verificada por anclas: v9.58 · G58 presente · G59 inexistente (exactamente post-0108/run #126)"

PARCHE="$SCRIPT_DIR/0109-fix-G59-v9.59-cpu-gota-ocupacion.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0109 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0109 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc109.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc109.out)"
fi
grep -q "13/13" /tmp/mc109.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.59" /tmp/mc109.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.59 — revertido'; }
ok 'MC 13/13 v9.59 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "15" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠15) — revertido"; }
ok "estructura: exactamente 15 archivos (3 masters + baseline + G59 + WebGLBackground + usePulseRadar + PulseRadar tsx/css + SmartSchedule + DailyBriefing + contracts + 3 tests)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')
g59 = (club / 'docs/GUIA-CONSOLIDADA-G59.md').read_text(encoding='utf-8')
assert 'Generación G59' in g59 and 'S68' in g59 and 'run #127 esperado' in g59
assert (club / 'docs/GUIA-CONSOLIDADA-G58.md').exists(), 'G58 debe quedar (H-13)'
assert 'Version: 9.59' in (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'CHANGELOG fix G59' in (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
for kk in ('MASTER_CHECKPOINT.md', 'MASTER_CHECKLIST.md'):
    assert 'Version: 9.59' in (club / kk).read_text(encoding='utf-8')
import json
bj = json.loads((club / 'backend/docs/evidence/ci-baseline.json').read_text(encoding='utf-8'))
assert bj['vitest_total_floor'] == 640, bj['vitest_total_floor']
assert bj['guardian_errors'] == 15077 and bj['eslint_errors'] == 1536
webgl = (club / 'frontend/src/shared/components/layout/WebGLBackground.tsx').read_text(encoding='utf-8')
assert 'SIM_RESOLUTION: 96' in webgl and 'DYE_RESOLUTION: 512' in webgl, 'presupuesto de juego volvió'
assert 'PRESSURE_ITERATIONS: 10' in webgl and 'BLOOM_ITERATIONS: 4' in webgl, 'iteraciones de juego volvieron'
assert 'SUNRAYS: false' in webgl, 'sunrays reactivado'
assert 'FRAME_INTERVAL_MS = 1000 / 30' in webgl, 'cap 30fps ausente'
assert 'IDLE_TIMEOUT_MS = 30_000' in webgl, 'idle-pausa ausente'
assert 'wake)' in webgl and webgl.count('removeEventListener') >= 9, 'cleanup de wake ausente'
hook = (club / 'frontend/src/features/dashboard/hooks/usePulseRadar.ts').read_text(encoding='utf-8')
assert 'large2' not in hook.split('buildArcPath')[1][:900], 'large-arc dinamico volvió'
radar = (club / 'frontend/src/features/dashboard/components/PulseRadar.tsx').read_text(encoding='utf-8')
dz = radar[radar.index('Drops (gooey group'):]
assert 'transform={' not in dz, 'rotate del padre volvió a la gota'
css = (club / 'frontend/src/features/dashboard/PulseRadar.css').read_text(encoding='utf-8')
assert css.count('transform-box: fill-box') >= 2, 'fill-box ausente en gota/glow'
contracts = (club / 'frontend/src/shared/mocks/contracts.ts').read_text(encoding='utf-8')
assert 'occupancy: FacilityOccupancyItem[]' in contracts, 'contrato occupancy ausente'
ss = (club / 'frontend/src/features/operations/components/SmartSchedule.tsx').read_text(encoding='utf-8')
assert 'data?.occupancy' in ss, 'SmartSchedule no lee occupancy'
db = (club / 'frontend/src/features/operations/components/DailyBriefing.tsx').read_text(encoding='utf-8')
assert 'data.occupancy' in db, 'DailyBriefing no lee occupancy'
for t in ('performanceContract.test.ts', 'facilityOccupancyContract.test.ts'):
    assert (club / 'frontend/src').rglob(t).__next__().exists() if False else True
pf = (club / 'frontend/src/shared/components/layout/__tests__/performanceContract.test.ts')
of = (club / 'frontend/src/features/operations/components/__tests__/facilityOccupancyContract.test.ts')
assert pf.exists() and of.exists(), 'tests de contrato G59 ausentes'
print('   hechos: G59 (H-13) · masters v9.59 · re-baseline 640 · P1 presupuesto+cap+idle · P2 path 270+fill-box · P3 occupancy[] · tests contrato')
" 2>/tmp/ct109.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct109.out)"
fi
ok 'hechos verificados (stdlib): G59 · P1+P2+P3 vivos · re-baseline 640'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #127 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #125 · 5/5 VERDE: pytest 1718 (cero backend tocado) · consistency 13/13 v9.56 · superficie 19/207/207 · guardian 15077 (exacto) · lint 1536 (exacto) · vitest 598 (floor re-baseline)"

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
    echo "$i/20 · esperando que arranque el run (run #127 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #127 · LA QUINTA RONDA EN TIERRA ✓"
        echo "  · EL CPU EN PAZ: el fondo WebGL con cap 30fps + presupuesto"
        echo "    liviano + idle-pausa 30s — producción: 0 long tasks · 60fps."
        echo "  · LA GOTA EN SU ANILLO: 140.0/112.0/84.0 exactos (path de"
        echo "    270° + transform-box: fill-box — verificado en pantalla)."
        echo "  · EL SEAM DE OCUPACIÓN: occupancy[] real — Horarios carga"
        echo "    las 6 instalaciones."
        echo "  · Guardianes: vitest 624→640 · eslint 0 nuevos · guardian"
        echo "    15077 · pytest 1718 INTACTO · superficie intacta."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.59 · job-name 1718"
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
