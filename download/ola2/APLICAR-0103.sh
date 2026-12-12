#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0103.sh · parche 0103 = chore(G53): v9.53 — la era Ola 7
# completa absorbida al registro. BASE = tip de la Ola 7.3 en tierra
# (73b5641, run #120 VERDE — resuelto dinámicamente por anclas: v9.52
# en masters · job-name pytest 1718 · suite modelos existente).
#
# El contexto: el run #120 cerró la era PRODUCCIÓN VISIBLE (tres
# entregas, tres verdes en primera corrida: #118 la puerta · #119 la
# topología · #120 el rider). Este chore aplica el protocolo de
# siempre (G43/G45-masters): el run verde se absorbe al registro EN
# la generación que lo verifica. SIN código — solo el registro:
# G53 heredada íntegra (H-13) con §3 al día · fila 7.2 en §4 ·
# S59/S60/S61 a CERRADA · §7.2.4 decisión tomada · masters v9.53.
# La cola heredada queda ENTERA del propietario: despliegue físico
# (máquina · secrets reales · digests DV-011 · primera make arranque)
# · DV-007 (primera reunión real) · DV-008 (presupuesto).
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 73b5641 → git am OK → MC 13/13 v9.53 exit 0 ·
#   pytest 1718 (sin cambios de código — re-validación completa del
#   clon). Parche PINeado por md5 (PIN_ABAJO).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='e90a5e8a2537e8b9d2185e057a3765b7'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0103 · parche 0103 (chore(G53): v9.53 — la era Ola 7 completa absorbida al registro: runs #118/#119/#120 VERDES · G53 heredada íntegra · fila 7.2 en §4 · S59/S60/S61 a CERRADA · la cola es del propietario · chore SIN código · run #121 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip de la Ola 7.3 en tierra · run #120 absorbido)"

# anclas: el árbol está exactamente en la era post-0102 (BASE del 0103)
[ -f "$CLUB/backend/tests/unit/gobierno/test_puerto_evidencia_modelos.py" ] || fail "suite modelos NO existe — el 0102 no está aplicado (el 0103 va ENCIMA del run #120)"
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G53.md" ] && fail "G53 YA existe — ¿0103 ya aplicado?"
grep -q "Version: 9.52" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.52 — ¿el 0102 está aplicado? (el 0103 espera la era run #120)"
grep -q "pytest 1718" .github/workflows/ci.yml || fail "job-name 1718 ausente — era inesperada (el 0103 espera la era run #120)"
ok "BASE dinámica verificada por anclas: v9.52 · suite modelos presente · G53 inexistente (exactamente post-0102/run #120)"

PARCHE="$SCRIPT_DIR/0103-chore-G53-v9.53-cierre-era-ola7.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0103 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0103 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc103.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc103.out)"
fi
grep -q "13/13" /tmp/mc103.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.53" /tmp/mc103.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.53 — revertido'; }
ok 'MC 13/13 v9.53 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "4" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠4) — revertido"; }
ok "estructura: exactamente 4 archivos (3 masters + G53 — chore de registro, SIN código)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-11/H/14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')

# (1) LA G53: heredada íntegra y con la era cerrada
g53 = (club / 'docs/GUIA-CONSOLIDADA-G53.md').read_text(encoding='utf-8')
assert 'Generación G53' in g53, 'G53 sin la cabecera de generación'
assert 'run #120 esperado' not in g53, 'G53 con estado stale (run #120 esperado)'
assert 'EN EJECUCIÓN' not in g53, 'G53 con estados pendientes'
assert '✅ CERRADA (run #120 VERDE' in g53, 'fila 7.3 sin cerrar'
assert '| **7.2 · EL ARRANQUE DE LA JUNTA** | Q-PV-02 | 0101 | **✅ CERRADA (run #119 VERDE' in g53, 'fila 7.2 ausente en §4'
assert '✅ CERRADA (run #118 VERDE · v9.50 G50)' in g53, 'fila 7.1 sin cerrar'
assert 'CERRADA en Ola 7.3** (0102 · run #120 VERDE)' in g53, 'DV-009 sin el verde'
assert 'DECISIÓN TOMADA por el propietario' in g53, '§7.2.4 sin cerrar como decisión'
assert 'la cola heredada es del propietario' in g53.lower() or 'ENTERA del propietario' in g53, 'sin la cola del propietario'
assert 'Guía G53 · 2026-12-05 · Base: guía G52 ÍNTEGRA' in g53, 'pie H-13 ausente'

# (2) LOS MASTERS v9.53 con el changelog de cierre
base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.53' in base, 'BASE sin v9.53'
assert 'CHANGELOG chore G53 (v9.52 → v9.53) — CIERRE DE LA ERA OLA 7' in base, 'sin el changelog de cierre'
assert 'run #120' in base and '#118' in base and '#119' in base, 'changelog sin los tres verdes'
for k in ('MASTER_CHECKPOINT.md', 'MASTER_CHECKLIST.md'):
    assert 'Version: 9.53' in (club / k).read_text(encoding='utf-8'), f'{k} sin v9.53'

# (3) CHORE SIN CÓDIGO: el job-name intacto y ningún archivo de código tocado
ci = Path('.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1718' in ci, 'job-name cambió — el chore NO toca código'
import subprocess
tocados = subprocess.run(['git', 'diff-tree', '--no-commit-id', '--name-only', '-r', 'HEAD'],
                         capture_output=True, text=True).stdout.split()
assert all(f.endswith(('.md',)) for f in tocados), f'el chore tocó código: {tocados}'

print('   hechos: G53 heredada íntegra (H-13) con la era cerrada — 0 stale · 0 EN EJECUCIÓN')
print('   hechos: fila 7.2 en §4 · S59/S60/S61 a CERRADA · DV-009 con el verde · §7.2.4 decisión tomada')
print('   hechos: masters v9.53 con el changelog de cierre (3 verdes · cola del propietario)')
print('   hechos: chore SIN código — job-name 1718 intacto · solo .md tocados')
" 2>/tmp/ct103.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del cierre no calzan — revertido (pegame /tmp/ct103.out)"
fi
ok 'hechos del cierre verificados (stdlib): G53 · masters v9.53 · chore sin código'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #121 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #121 · 5/5 VERDE: pytest 1718 (re-validado sin cambios de código) · consistency 13/13 v9.53 · superficie 19/207/207 · guardian 15087 EXACTO · lint 1542 EXACTO · vitest 539"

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
    echo "$i/20 · esperando que arranque el run (run #121 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #121 · LA ERA OLA 7 ABSORBIDA AL REGISTRO ✓"
        echo "  · El protocolo de siempre cumplido otra vez: cada run"
        echo "    verde se absorbe EN la generación que lo verifica."
        echo "  · La era PRODUCCIÓN VISIBLE completa en tierra: tres"
        echo "    entregas, tres verdes en primera corrida (#118 la"
        echo "    puerta · #119 la topología · #120 el rider)."
        echo "  · El registro queda sin estados pendientes: DV-009 y"
        echo "    DV-010 CERRADAS · cero deuda nueva · G53 heredada"
        echo "    íntegra (H-13) · masters v9.53 · MC 13/13."
        echo "  · LO QUE SIGUE ES TUYO (la cola heredada): elegir la"
        echo "    máquina y correr el despliegue físico (make secrets ·"
        echo "    digests DV-011 · primera make arranque en producción),"
        echo "    DV-007 con la primera reunión real que imprima su"
        echo "    acta, y DV-008 cuando decidas presupuesto con la"
        echo "    pantalla de costos delante. La plataforma queda"
        echo "    lista para la próxima era cuando la abras."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.53 · job-name 1718"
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
