#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0106.sh · parche 0106 = fix(G56): v9.56 — la segunda
# ronda de estabilización: los 5 hallazgos del SEGUNDO recorrido
# del propietario cerrados.
# BASE = tip del fix G55 (709af85, run #123 VERDE — resuelto
# dinámicamente por anclas: v9.55 en masters · job-name pytest 1718
# · G55 presente · G56 inexistente).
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

PARCHE_MD5='afd94c038ecf3eac54d035fa86c5cce5'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0106 · parche 0106 (fix(G56): v9.56 — la segunda ronda de estabilización: los 5 hallazgos del segundo recorrido cerrados — (11) cultural unwrapPydantic · (12) facilities parser peak_hours · (13) guests amarillo ELIMINADO + freezer · (14) ML claves reales report/forecast · (15) finanzas semáforo verde/ámbar/rojo · seam de OBJETOS sellado con 28 tests de contrato · vitest 570→598 · lint 1536 EXACTO · guardian 15077 EXACTO · pytest 1718 INTACTO · superficie 19/207/207 INTACTA · run #124 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del fix G55 en tierra · run #123 absorbido)"

# anclas: el árbol está exactamente post-0105 (BASE del 0106)
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G55.md" ] || fail "G55 NO existe — el 0105 no está aplicado (el 0106 va ENCIMA del run #123)"
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G56.md" ] && fail "G56 YA existe — ¿0106 ya aplicado?"
grep -q "Version: 9.55" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.55 — ¿el 0105 está aplicado? (el 0106 espera la era post-run #123)"
grep -q "pytest 1718" .github/workflows/ci.yml || fail "job-name 1718 ausente — era inesperada"
ok "BASE dinámica verificada por anclas: v9.55 · G55 presente · G56 inexistente (exactamente post-0105/run #123)"

PARCHE="$SCRIPT_DIR/0106-fix-G56-v9.56-segunda-ronda-estabilizacion.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0106 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0106 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc106.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc106.out)"
fi
grep -q "13/13" /tmp/mc106.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.56" /tmp/mc106.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.56 — revertido'; }
ok 'MC 13/13 v9.56 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "38" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠38) — revertido"; }
ok "estructura: exactamente 38 archivos (3 masters + baseline + G56 + 29 fixes frontend + 4 tests de contrato)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')

# (1) LA G56: heredada íntegra, los 5 hallazgos nuevos cerrados
g56 = (club / 'docs/GUIA-CONSOLIDADA-G56.md').read_text(encoding='utf-8')
assert 'Generación G56' in g56, 'G56 sin cabecera de generación'
assert 'SEGUNDA RONDA' in g56, 'G56 sin el título de la segunda ronda'
for hallazgo in ('(11)', '(12)', '(13)', '(14)', '(15)'):
    assert hallazgo in g56, f'G56 sin el hallazgo {hallazgo}'
assert 'run #124 esperado' in g56, 'G56 sin el run #124 esperado'
assert 'S65' in g56, 'G56 sin la fila S65'
assert 'S64' in g56 and 'CERRADA' in g56, 'G56 sin la S64 cerrada'
assert (club / 'docs/GUIA-CONSOLIDADA-G55.md').exists(), 'la G55 debe quedar ÍNTEGRA (H-13)'

# (2) LOS MASTERS v9.56 con el changelog del fix
base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.56' in base, 'BASE sin v9.56'
assert 'CHANGELOG fix G56 (v9.55 → v9.56)' in base, 'sin changelog G56'
assert '(11) CULTURAL' in base and '(15) FINANZAS' in base, 'changelog sin los 5 hallazgos'
for k in ('MASTER_CHECKPOINT.md', 'MASTER_CHECKLIST.md'):
    assert 'Version: 9.56' in (club / k).read_text(encoding='utf-8'), f'{k} sin v9.56'

# (3) EL RE-BASELINE de guardianes (mismo-PR, regla de la casa)
import json
bj = json.loads((club / 'backend/docs/evidence/ci-baseline.json').read_text(encoding='utf-8'))
assert bj['vitest_total_floor'] == 598, f\"floor != 598: {bj['vitest_total_floor']}\"
assert bj['guardian_errors'] == 15077, f\"guardian != 15077: {bj['guardian_errors']}\"
assert bj['eslint_errors'] == 1536, f\"eslint != 1536: {bj['eslint_errors']}\"
assert bj['vitest_fails'] == 0 and 'mypy_errors' in bj, 'baseline perdió campos'
ci = Path('.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1718' in ci, 'job-name cambió — cero backend tocado'

# (4) LOS FIXES VIVOS en el árbol (los 5, uno por uno)
# (11) cultural: unwrapPydantic conectado
adapt = (club / 'frontend/src/features/cultural/hooks/adaptCulturalWire.ts').read_text(encoding='utf-8')
assert 'export function unwrapPydantic' in adapt, 'adaptCulturalWire sin unwrapPydantic'
ucd = (club / 'frontend/src/features/cultural/hooks/useCulturalData.ts').read_text(encoding='utf-8')
assert 'unwrapPydantic<CulturalSummary>' in ucd and 'unwrapPydantic<CulturalAnalytics>' in ucd, 'useCulturalData sin el unwrap de summary/analytics'
# (12) facilities: parser tolerante
occ = (club / 'frontend/src/features/facilities/lib/occupancyPrediction.ts').read_text(encoding='utf-8')
assert 'parsePeakHourToken' in occ, 'occupancyPrediction sin parser tolerante'
assert '\u2013' in occ, 'parser sin normalización de en-dash'
# (13) guests: amarillo ELIMINADO (código vivo, comentarios de bitácora permitidos)
gac = (club / 'frontend/src/features/guests/components/GuestAmbientCanvas.tsx').read_text(encoding='utf-8')
assert 'hot: \"#C9A96E\"' in gac, 'canvas guests sin hot→gold-400'
gl = (club / 'frontend/src/features/guests/GuestList.css').read_text(encoding='utf-8')
assert '--gst-list-gold' in gl and '--gst-list-amber' not in gl, 'GuestList.css conserva la variable amber'
gi = (club / 'frontend/src/features/guests/lib/guestIntelligence.ts').read_text(encoding='utf-8')
assert 'var(--color-gold-400)' in gi and 'amber' not in gi, 'guestIntelligence conserva amber'
# (14) ML: claves reales
mhp = (club / 'frontend/src/shared/components/ml/hooks/useModelHealthPanel.ts').read_text(encoding='utf-8')
assert 'raw?.report ?? raw?.model_health' in mhp, 'useModelHealthPanel sin el unwrap bajo report'
mlp = (club / 'frontend/src/shared/components/ml/hooks/useMLDashboardPage.ts').read_text(encoding='utf-8')
assert 'segmentQuery.data?.report ?? segmentQuery.data?.segmentation' in mlp, 'useMLDashboardPage sin report ?? segmentation'
exec = (club / 'frontend/src/features/dashboard/ExecutiveDashboard.tsx').read_text(encoding='utf-8')
assert 'revenueForecastQ.data?.forecast' in exec, 'ExecutiveDashboard sigue sin leer forecast'
assert 'data?.churn_report' not in exec and 'data?.anomaly_report' not in exec and 'data?.quality_report' not in exec, 'claves fantasma vivas'
# (15) finanzas: semáforo
glb = (club / 'frontend/src/styles/globals.css').read_text(encoding='utf-8')
assert 'var(--ambient-primary, #C9A96E)' in glb, 'vignette sin el ambient-primary del semáforo'
fin = (club / 'frontend/src/features/finance/components/FinanceOverview.tsx').read_text(encoding='utf-8')
assert 'var(--color-emerald-400)' in fin, 'KPIs de finanzas sin el semáforo verde'
assert 'CHART_PALETTE.terracotta,' not in fin.split('kpis = [')[1].split('];')[0], 'KPI de gastos sigue con terracotta fijo'

# (5) LOS 4 TESTS DE CONTRATO presentes (la suite que sella el seam de objetos)
tests = [
    'frontend/src/features/cultural/hooks/__tests__/culturalPydanticContract.test.ts',
    'frontend/src/features/facilities/lib/__tests__/peakHoursContract.test.ts',
    'frontend/src/features/guests/lib/__tests__/guestsPaletteContract.test.ts',
    'frontend/src/shared/components/ml/hooks/__tests__/mlWireContract.test.ts',
]
for tp in tests:
    assert (club / tp).exists(), f'test de contrato ausente: {tp}'

# (6) SUPERFICIE INTACTA: cero archivos backend funcionales tocados
import subprocess
tocados = subprocess.run(['git', 'diff-tree', '--no-commit-id', '--name-only', '-r', 'HEAD'],
                         capture_output=True, text=True).stdout.split()
backend = [f for f in tocados if '/backend/src/' in f]
assert not backend, f'el fix tocó backend src: {backend}'
assert any(f.endswith('ci-baseline.json') for f in tocados), 'falta el re-baseline'

print('   hechos: G56 heredada íntegra (G55 intacta H-13) — los 5 hallazgos NUEVOS cerrados · S64 cerrada · S65 en vuelo')
print('   hechos: masters v9.56 + changelog fix G56 · re-baseline mismo-PR: vitest floor 598 · guardian 15077 · eslint 1536')
print('   hechos: fixes vivos — unwrapPydantic · parser peak_hours · amarillo eliminado · claves report/forecast · semáforo finanzas')
print('   hechos: 4 tests de contrato presentes (28 tests) · superficie 19/207/207 INTACTA · cero backend/src')
" 2>/tmp/ct106.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct106.out)"
fi
ok 'hechos verificados (stdlib): G56 · 5 fixes vivos · re-baseline · 4 tests contrato · superficie intacta'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #124 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #124 · 5/5 VERDE: pytest 1718 (cero backend tocado) · consistency 13/13 v9.56 · superficie 19/207/207 · guardian 15077 (exacto) · lint 1536 (exacto) · vitest 598 (floor re-baseline)"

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
    echo "$i/20 · esperando que arranque el run (run #124 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #124 · LA SEGUNDA RONDA EN TIERRA ✓"
        echo "  · Los 5 hallazgos del SEGUNDO recorrido CERRADOS:"
        echo "    la misma familia del seam, ahora en los wires de"
        echo "    OBJETO — Pydantic planos y claves anidadas sin"
        echo "    contrato."
        echo "  · (11) cultural: unwrapPydantic — el sobre de error"
        echo "    {status:'error'} SIN arrays ya no pasa el guard."
        echo "    (12) facilities: peak_hours son horas sueltas"
        echo "    '08:00' — el parser deglute todos los formatos."
        echo "    (13) guests: el amarillo ELIMINADO de toda la"
        echo "    feature + freezer test que impide su regreso."
        echo "    (14) ML: drift_reports bajo 'report', 4 claves"
        echo "    fantasma del dashboard ejecutivo corregidas —"
        echo "    la inteligencia proactiva sale en TODAS las"
        echo "    pestañas. (15) finanzas: semáforo de punta a"
        echo "    punta — verde bien · ámbar transición · rojo malo."
        echo "  · El seam de objetos queda SELLADO: 28 tests de"
        echo "    contrato congelan las claves que el backend ENVÍA."
        echo "  · Guardianes mismo-PR: vitest 570→598 (floor sube)"
        echo "    · eslint 1536 EXACTO · guardian 15077 EXACTO"
        echo "    · pytest 1718 INTACTO · superficie 19/207/207."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.56 · job-name 1718"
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
