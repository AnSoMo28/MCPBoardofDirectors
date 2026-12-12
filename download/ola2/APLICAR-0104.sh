#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0104.sh · parche 0104 = chore(G54): v9.54 — run #121
# absorbido + errata §4 + la cola auditada contra el árbol.
# BASE = tip del chore G53 (297eb30, run #121 VERDE — resuelto
# dinámicamente por anclas: v9.53 en masters · job-name pytest 1718
# · G53 presente · G54 inexistente).
#
# El contexto: el propietario pidió revisar la última guía,
# actualizar SOLO lo completado y lo que sigue, y un autoanálisis
# de lo que falta cerrar antes del paso siguiente. La revisión
# halló: una ERRATA real en §4 (fila 7.1 sin su celda de
# vanguardia, la 7.2 con celda extra — defecto de inserción de la
# G53 que MC no caza porque audita masters) y una COLA sin auditar:
# la 4ª ventana H-4 (master @ 9b0f3ea no tiene la Ola 7) y la
# imagen castillo-bff que nadie construye (el CI sube artifact, no
# imagen). Este chore absorbe el run #121, corrige la errata y
# registra la cola auditada con el autoanálisis DENTRO de la
# guía (§8.1 — pedido del propietario: nada de documentos
# aislados). SIN código — solo el registro.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 297eb30 → git am OK → MC 13/13 v9.54 exit 0 ·
#   pytest 1718 (suite completa re-validada). Parche PINeado por
#   md5 (PIN_ABAJO).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='c5ec37c5ba6738344487b9f9736a1598'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0104 · parche 0104 (chore(G54): v9.54 — run #121 absorbido · errata §4 corregida (vanguardia 7.1 restaurada, celda extra 7.2 eliminada) · el AUTOANÁLISIS DENTRO de la guía (§8.1): 7 ítems con dueño — 4ª ventana H-4 · imagen castillo-bff por construir · DV-011 según letra ADR-0030 · despliegue físico · DV-007/DV-008 con gatillo · chore SIN código · run #122 esperado) · v2 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del chore G53 en tierra · run #121 absorbido)"

# anclas: el árbol está exactamente post-0103 (BASE del 0104)
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G53.md" ] || fail "G53 NO existe — el 0103 no está aplicado (el 0104 va ENCIMA del run #121)"
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G54.md" ] && fail "G54 YA existe — ¿0104 ya aplicado?"
grep -q "Version: 9.53" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.53 — ¿el 0103 está aplicado? (el 0104 espera la era post-run #121)"
grep -q "pytest 1718" .github/workflows/ci.yml || fail "job-name 1718 ausente — era inesperada"
ok "BASE dinámica verificada por anclas: v9.53 · G53 presente · G54 inexistente (exactamente post-0103/run #121)"

PARCHE="$SCRIPT_DIR/0104-chore-G54-v9.54-cola-auditada.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0104 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0104 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc104.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc104.out)"
fi
grep -q "13/13" /tmp/mc104.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.54" /tmp/mc104.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.54 — revertido'; }
ok 'MC 13/13 v9.54 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "4" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠4) — revertido"; }
ok "estructura: exactamente 4 archivos (3 masters + G54 — chore de registro, SIN código)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')

# (1) LA G54: heredada íntegra, errata corregida, cola auditada
g54 = (club / 'docs/GUIA-CONSOLIDADA-G54.md').read_text(encoding='utf-8')
assert 'Generación G54' in g54, 'G54 sin cabecera de generación'
assert 'run #121 CI VERDE' in g54, 'G54 sin el run #121 absorbido'
assert 'ERRATA CORREGIDA' in g54, 'G54 sin la errata declarada'
assert 'CUARTA VENTANA H-4' in g54, 'G54 sin la 4ª ventana H-4 en la cola'
assert 'castillo-bff' in g54 and 'NADIE' in g54, 'G54 sin el hallazgo de la imagen bff'
assert 'DV-011' in g54 and 'ADR-0030' in g54, 'G54 sin DV-011 según letra'
assert '## 8.1 · EL AUTOANÁLISIS' in g54, 'G54 sin el autoanálisis DENTRO de la guía (pedido del propietario)'
assert '## 8.2 · Después de la era' in g54, 'G54 sin la cola como §8.2'
assert 'Guía G54 · 2026-12-05 · Base: guía G53 ÍNTEGRA' in g54, 'pie H-13 ausente'

# (2) ERRATA §4: la tabla del registro con 19 filas × 5 celdas EXACTAS
import re
sec = g54[g54.find('# 4 · EL REGISTRO DE OLAS'):g54.find('**Charter de la Ola 5')]
filas = [l for l in sec.splitlines() if l.startswith('|')]
assert len(filas) == 19, f'tabla §4: {len(filas)} lineas con | (esperadas 19: header+sep+17 eras)'
malas = [l[:60] for l in filas if len(l.split('|')) != 7]
assert not malas, f'filas con celdas desalineadas: {malas}'
fila71 = [l for l in filas if l.startswith('| **7.1')]
assert fila71 and 'deny-by-default' in fila71[0], 'fila 7.1 sin su vanguardia'
fila72 = [l for l in filas if l.startswith('| **7.2')]
assert fila72 and fila72[0].count('deny-by-default') == 0, 'fila 7.2 aún arrastra la vanguardia de 7.1'
assert any('ABSORCIÓN DE LA ERA' in l for l in filas), 'falta la fila del chore G53'

# (3) LOS MASTERS v9.54 con el changelog
base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.54' in base, 'BASE sin v9.54'
assert 'CHANGELOG chore G54 (v9.53 → v9.54)' in base, 'sin changelog G54'
for k in ('MASTER_CHECKPOINT.md', 'MASTER_CHECKLIST.md'):
    assert 'Version: 9.54' in (club / k).read_text(encoding='utf-8'), f'{k} sin v9.54'

# (4) CHORE SIN CÓDIGO: job-name intacto y solo .md tocados
ci = Path('.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1718' in ci, 'job-name cambió — el chore NO toca código'
import subprocess
tocados = subprocess.run(['git', 'diff-tree', '--no-commit-id', '--name-only', '-r', 'HEAD'],
                         capture_output=True, text=True).stdout.split()
assert all(f.endswith('.md') for f in tocados), f'el chore tocó código: {tocados}'

print('   hechos: G54 heredada íntegra — run #121 absorbido · errata declarada y corregida')
print('   hechos: tabla §4 = 19 filas × 5 celdas EXACTAS · vanguardia 7.1 restaurada · fila chore G53')
print('   hechos: AUTOANÁLISIS DENTRO de la guía (§8.1, 7 ítems con dueño) · cola §8.2 — 4ª ventana H-4 · imagen bff · DV-011')
print('   hechos: masters v9.54 con changelog · chore SIN código — job-name 1718 intacto · solo .md')
" 2>/tmp/ct104.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct104.out)"
fi
ok 'hechos verificados (stdlib): G54 · errata · cola auditada · chore sin código'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #122 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #122 · 5/5 VERDE: pytest 1718 (re-validado sin cambios de código) · consistency 13/13 v9.54 · superficie 19/207/207 · guardian 15087 EXACTO · lint 1542 EXACTO · vitest 539"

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
    echo "$i/20 · esperando que arranque el run (run #122 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #122 · LA REVISIÓN ABSORBIDA ✓"
        echo "  · El run #121 (chore G53) quedaba absorbido y la guía"
        echo "    revisada a pedido del propietario: SOLO estado."
        echo "  · Errata §4 cazada y corregida (H-10 en la propia"
        echo "    guía): la vanguardia de 7.1 restaurada, la celda"
        echo "    extra de 7.2 eliminada — tabla 19×5 exacta."
        echo "  · La cola AUDITADA contra el árbol, con dueño:"
        echo "    (1) 4ª ventana H-4 — master @ 9b0f3ea aún sin la"
        echo "    Ola 7 (FF puro, contabilidad); (2) imagen"
        echo "    castillo-bff por construir (nadie la publica —"
        echo "    prerrequisito del primer arranque); (3) despliegue"
        echo "    físico con DV-011 (digests reales); (4) DV-007 y"
        echo "    (5) DV-008 a la espera de sus gatillos."
        echo "  · masters v9.54 · MC 13/13 · pytest 1718 intacto ·"
        echo "    superficie 19/207/207 · cero deuda nueva."
        echo "  · El AUTOANÁLISIS vive DENTRO de la guía (§8.1) — el"
        echo "    inventario de lo que falta cerrar, con dueño por"
        echo "    ítem: nada de documentos aparte."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.54 · job-name 1718"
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
