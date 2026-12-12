#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0105.sh · parche 0105 = fix(G55): v9.55 — la
# estabilización del frontend real: los 5 hallazgos del
# propietario cerrados.
# BASE = tip del chore G54 (14224f0, run #122 VERDE — resuelto
# dinámicamente por anclas: v9.54 en masters · job-name pytest 1718
# · G54 presente · G55 inexistente).
#
# El contexto: el propietario recorrió la plataforma en su
# máquina (backend real con uv + frontend dev) y reportó 5
# errores de runtime. Trazados contra el árbol, los 5 comparten
# UNA causa raíz: el frontend tipa lo que el backend no envía y
# nada validaba la costura MCP. Este fix cierra los 5 —
# (6) documents (drift document_type→type: adapter+fallback+9
# tests) · (7) cultural (sobres tipados como arrays + 6 tools
# fantasmas → manage_* reales: unwrap+guards+11 tests) ·
# (8) facilities (TDZ por ciclo config↔reglas → módulo hoja
# +5 tests) · (9) wellness (mock camelCase vs FamilyBrief:
# guard+contrato+6 tests) · (10) guests (orbes amarillos fuera
# de paleta → re-tokenizado Silver Tide) — y sella el seam con
# 31 tests de contrato. Guardianes re-baselineados mismo-PR:
# vitest 539→570 · guardian 15087→15077 · eslint 1583→1536 ·
# pytest 1718 INTACTO (cero backend) · superficie 19/207/207.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 14224f0 → git am OK → MC 13/13 v9.55 exit 0 ·
#   vitest 570/570 · build ✓ · css ✓ · lint 1536 · guardian
#   15077 (ratchets re-baselineados mismo-PR). Parche PINeado
#   por md5 (PIN_ABAJO).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='e837c76cc1633157452264194ae5eb20'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0105 · parche 0105 (fix(G55): v9.55 — la estabilización del frontend real: los 5 hallazgos del propietario cerrados — (6) documents adapter+fallback · (7) cultural unwrap+tools reales · (8) facilities ciclo roto · (9) wellness contrato+guard · (10) guests re-tokenizado · seam MCP sellado con 31 tests de contrato · vitest 539→570 · guardian −10 · lint −6 · pytest 1718 INTACTO · superficie 19/207/207 INTACTA · run #123 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del chore G54 en tierra · run #122 absorbido)"

# anclas: el árbol está exactamente post-0104 (BASE del 0105)
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G54.md" ] || fail "G54 NO existe — el 0104 no está aplicado (el 0105 va ENCIMA del run #122)"
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G55.md" ] && fail "G55 YA existe — ¿0105 ya aplicado?"
grep -q "Version: 9.54" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.54 — ¿el 0104 está aplicado? (el 0105 espera la era post-run #122)"
grep -q "pytest 1718" .github/workflows/ci.yml || fail "job-name 1718 ausente — era inesperada"
ok "BASE dinámica verificada por anclas: v9.54 · G54 presente · G55 inexistente (exactamente post-0104/run #122)"

PARCHE="$SCRIPT_DIR/0105-fix-G55-v9.55-estabilizacion-frontend.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0105 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0105 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc105.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc105.out)"
fi
grep -q "13/13" /tmp/mc105.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.55" /tmp/mc105.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.55 — revertido'; }
ok 'MC 13/13 v9.55 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "23" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠23) — revertido"; }
ok "estructura: exactamente 23 archivos (3 masters + baseline + G55 + 5 fixes frontend + 7 archivos nuevos + 4 tests de contrato)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')

# (1) LA G55: heredada íntegra, los 5 hallazgos cerrados, autoanálisis DENTRO
g55 = (club / 'docs/GUIA-CONSOLIDADA-G55.md').read_text(encoding='utf-8')
assert 'Generación G55' in g55, 'G55 sin cabecera de generación'
assert 'ESTABILIZACIÓN DEL FRONTEND REAL' in g55, 'G55 sin el título de la estabilización'
for hallazgo in ('(6) Documents', '(7) Cultural', '(8) Facilities', '(9) Wellness', '(10) Guests'):
    assert hallazgo in g55, f'G55 sin el hallazgo {hallazgo}'
assert 'seam MCP' in g55, 'G55 sin la causa raíz (seam MCP)'
assert '## 8.1 · EL AUTOANÁLISIS' in g55, 'G55 sin el autoanálisis DENTRO de la guía (mandato del propietario)'
assert '## 8.2 · Después de la era' in g55, 'G55 sin la cola como §8.2'
assert 'vitest 539→570' in g55 or 'vitest 539→**570**' in g55, 'G55 sin el re-baseline vitest'
assert 'run #123 esperado' in g55, 'G55 sin el run #123 esperado'

# (2) LOS MASTERS v9.55 con el changelog del fix
base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.55' in base, 'BASE sin v9.55'
assert 'CHANGELOG fix G55 (v9.54 → v9.55)' in base, 'sin changelog G55'
assert '(6) DOCUMENTS' in base and '(10) GUESTS' in base, 'changelog sin los 5 hallazgos'
for k in ('MASTER_CHECKPOINT.md', 'MASTER_CHECKLIST.md'):
    assert 'Version: 9.55' in (club / k).read_text(encoding='utf-8'), f'{k} sin v9.55'

# (3) EL RE-BASELINE de guardianes (mismo-PR, regla de la casa)
import json
bj = json.loads((club / 'backend/docs/evidence/ci-baseline.json').read_text(encoding='utf-8'))
assert bj['vitest_total_floor'] == 570, f"floor != 570: {bj['vitest_total_floor']}"
assert bj['guardian_errors'] == 15077, f"guardian != 15077: {bj['guardian_errors']}"
assert bj['eslint_errors'] == 1536, f"eslint != 1536: {bj['eslint_errors']}"
assert bj['vitest_fails'] == 0 and 'mypy_errors' in bj, 'baseline perdió campos'
ci = Path('.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1718' in ci, 'job-name cambió — cero backend tocado'

# (4) LOS FIXES VIVOS en el árbol (los 5, uno por uno)
# (6) documents: adapter + fallback
doc_hook = (club / 'frontend/src/features/documents/hooks/useDocumentSearch.ts').read_text(encoding='utf-8')
assert 'adaptDocumentForTest as adaptDocument' in doc_hook, 'hook documents sin adapter'
card = (club / 'frontend/src/features/documents/docs/DocumentCard.tsx').read_text(encoding='utf-8')
assert 'DOCUMENT_TYPE_CONFIG.other' in card, 'card sin fallback other'
# (7) cultural: unwrap + tools reales
cul = (club / 'frontend/src/features/cultural/hooks/useCulturalData.ts').read_text(encoding='utf-8')
assert 'unwrapEnvelope' in cul, 'cultural sin unwrap de sobres'
assert "action: 'list'" in cul, 'cultural sin action:list en los manage_*'
conf = (club / 'frontend/src/features/cultural/config.ts').read_text(encoding='utf-8')
assert "EVENTS_LIST:          'manage_social_events'" in conf, 'config cultural sin tool real'
dash = (club / 'frontend/src/features/cultural/hooks/useCulturalDashboard.ts').read_text(encoding='utf-8')
assert 'Array.isArray(data.events)' in dash and 'Array.isArray(data.proposals)' in dash, 'dashboard sin guards'
# (8) facilities: ciclo roto
rules = (club / 'frontend/src/features/facilities/lib/advisor/facilitiesRules.ts').read_text(encoding='utf-8')
assert 'from "./facilitiesSignals"' in rules, 'rules siguen importando señales del config (ciclo)'
cfg = (club / 'frontend/src/features/facilities/lib/advisor/facilitiesAdvisorConfig.ts').read_text(encoding='utf-8')
assert 'from "./facilitiesSignals"' in cfg, 'config no re-exporta del módulo hoja'
signals = (club / 'frontend/src/features/facilities/lib/advisor/facilitiesSignals.ts').read_text(encoding='utf-8')
assert 'FAC_OCCUPANCY_CRITICAL' in signals, 'módulo hoja sin la señal del TDZ'
# (9) wellness: guard
well = (club / 'frontend/src/features/wellness/components/WellnessFamilySelector.tsx').read_text(encoding='utf-8')
assert '(family.name ?? "?")' in well, 'wellness sin el guard del charAt'
# (10) guests: re-tokenizado
gac = (club / 'frontend/src/features/guests/components/GuestAmbientCanvas.tsx').read_text(encoding='utf-8')
assert '#C9A96E' in gac and '#ffa726' not in gac, 'canvas guests sin re-tokenizar (queda el amarillo crudo)'
assert '#d4a853' not in gac, 'el warm crudo sigue en el canvas'
gl = (club / 'frontend/src/features/guests/GuestList.css').read_text(encoding='utf-8')
assert '#f5a623' not in gl, 'GuestList.css con fallback naranja crudo'

# (5) LOS 4 TESTS DE CONTRATO presentes (la suite que sella el seam)
import re as _re
tests = [
    'frontend/src/features/documents/hooks/__tests__/documentsWireContract.test.ts',
    'frontend/src/features/cultural/hooks/__tests__/culturalWireContract.test.ts',
    'frontend/src/features/facilities/lib/advisor/__tests__/facilitiesSignals.test.ts',
    'frontend/src/features/wellness/components/__tests__/wellnessFamilyContract.test.ts',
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

print('   hechos: G55 heredada íntegra — los 5 hallazgos CERRADOS · autoanálisis §8.1 DENTRO · cola §8.2')
print('   hechos: masters v9.55 + changelog fix G55 · re-baseline mismo-PR: vitest floor 570 · guardian 15077 · eslint 1536')
print('   hechos: fixes vivos — adapter documents · unwrap cultural + manage_* · ciclo roto · guard wellness · tokens Silver Tide')
print('   hechos: 4 tests de contrato presentes (31 tests) · superficie 19/207/207 INTACTA · cero backend/src')
" 2>/tmp/ct105.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct105.out)"
fi
ok 'hechos verificados (stdlib): G55 · 5 fixes vivos · re-baseline · 4 tests contrato · superficie intacta'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #123 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #123 · 5/5 VERDE: pytest 1718 (cero backend tocado) · consistency 13/13 v9.55 · superficie 19/207/207 · guardian 15077 (re-baseline) · lint 1536 (re-baseline) · vitest 570 (floor re-baseline)"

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
    echo "$i/20 · esperando que arranque el run (run #123 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #123 · LA ESTABILIZACIÓN EN TIERRA ✓"
        echo "  · Los 5 hallazgos del propietario CERRADOS con una"
        echo "    sola causa raíz cazada: el seam MCP sin test de"
        echo "    contrato — pytest verde, vitest verde, la página"
        echo "    muerta en el medio."
        echo "  · (6) documents: adapter document_type→type +"
        echo "    fallback en la card. (7) cultural: sobres"
        echo "    desenvueltos + los manage_*(action:list) REALES"
        echo "    (6 tools eran fantasmas). (8) facilities: ciclo"
        echo "    config↔reglas roto (señales a módulo hoja)."
        echo "    (9) wellness: guard + contrato FamilyBrief."
        echo "    (10) guests: orbes re-tokenizados a Silver Tide."
        echo "  · El seam queda SELLADO: 31 tests de contrato"
        echo "    congelan el wire que el backend ENVÍA — el drift"
        echo "    entra gritando, no mudo."
        echo "  · Guardianes re-baselineados mismo-PR: vitest"
        echo "    539→570 · guardian 15087→15077 · lint 1583→1536"
        echo "    · pytest 1718 INTACTO · superficie 19/207/207."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.55 · job-name 1718"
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
