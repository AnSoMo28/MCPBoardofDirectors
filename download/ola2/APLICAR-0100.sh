#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0100.sh · parche 0100 = feat(Ola7.1): Q-PV-01 — el panel que
# no se sirve sin identidad: deny-by-default en el borde del BFF.
# BASE = tip de la Fase 2 en master (9b0f3ea, tercera ventana H-4 · run
# #117 VERDE — resuelto dinámicamente por anclas: v9.49 en masters ·
# job-name pytest 1631).
#
# El contexto: la ruta S58 (RUTA-TRAS-G49) auditó las rutas abiertas de
# la G49 §8 y halló que los TRES endpoints del puente de gobierno
# nacieron SIN auth en el backend (0 Depends en 0093/0096/0097 —
# reproducido EN VIVO contra @ 9b0f3ea: 3/3 → 200 sin credencial; la
# única protección era el PermissionGate del frontend, que ordena la UX,
# no defiende el recurso). La G49 §8 pedía «despliegue real del BFF
# detrás de auth» — ese «detrás de auth» no existía. Este parche lo
# cierra de raíz ANTES de cualquier despliegue: la Ola 7 abre con la
# puerta, no con la mudanza.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 9b0f3ea → git apply --check OK → suite completa
#   pytest 1651 (1631+20) · matriz viva 401/401/403/200×3 · tsc -b ✓ ·
#   vitest 539/539 · build 20s · verify-build-css PASS · guardian 15087
#   EXACTO · lint 1542 EXACTO · MC 13/13 v9.50 · smoke B0 VERDE.
#   Parche PINeado por md5 (PIN_ABAJO).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='b2fe648ab03d12f6cb3d0f138ce54c68'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0100 · parche 0100 (feat(Ola7.1): Q-PV-01 — el panel que no se sirve sin identidad: require_roles(admin,junta) en los 3 endpoints del puente · suite deny-by-default 20 tests · 29 GETs migrados · api.ts con getAuthHeaders + 401/403 nombrados · pytest 1631→1651 · masters v9.50 · G50 heredada íntegra · run #118 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip de la Fase 2 en tierra · run #117 absorbido)"

# anclas: el árbol está exactamente en la era post-0099 (BASE del 0100)
grep -q "Version: 9.49" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.49 — ¿el 0099 está aplicado? (el 0100 va ENCIMA del run #117)"
[ -f "$CLUB/backend/tests/unit/api/test_gobierno_auth.py" ] && fail "test_gobierno_auth.py YA existe — ¿0100 ya aplicado?"
grep -q "require_roles" "$CLUB/backend/src/club_mcp/api/routes/gobierno.py" && fail "gobierno.py YA tiene require_roles — ¿0100 ya aplicado?"
grep -q "pytest 1631" .github/workflows/ci.yml || fail "job-name 1631 ausente — era inesperada (el 0100 espera la era run #117)"
ok "BASE dinámica verificada por anclas: v9.49 · gobierno.py sin auth (exactamente post-0099/tercera ventana H-4)"

PARCHE="$SCRIPT_DIR/0100-feat-Ola7.1-Q-PV-01-bff-detrás-de-auth.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0100 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0100 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc100.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc100.out)"
fi
grep -q "13/13" /tmp/mc100.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.50 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "12" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠12) — revertido"; }
ok "estructura: exactamente 12 archivos (router + suite nueva + 3 suites migradas + api.ts + ADR-0029 + G50 + 3 masters + ci.yml)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-11/H-14/H-15)
if ! "$PY" -c "
import re
from pathlib import Path
club = Path('$CLUB')

# (1) LA PUERTA: los TRES handlers tras la MISMA dependencia
router = (club / 'backend/src/club_mcp/api/routes/gobierno.py').read_text(encoding='utf-8')
assert 'from club_mcp.auth.middleware import require_roles' in router, 'require_roles no importado'
assert '_gobierno = require_roles(\"admin\", \"junta\")' in router, 'la dependencia compartida no existe'
for ep in ('confianza', 'pruebas', 'costos'):
    assert f'@router.get(\"/{ep}\", dependencies=[Depends(_gobierno)])' in router, f'/{ep} sin la dependencia — la deuda S58 viva'

# (2) LA SUITE: deny-by-default con la matriz completa
suite = (club / 'backend/tests/unit/api/test_gobierno_auth.py').read_text(encoding='utf-8')
assert '401' in suite and '403' in suite, 'la suite no mide la matriz'
assert 'create_token_pair' in suite, 'la suite no firma tokens reales'
assert 'www-authenticate' in suite.lower() or 'WWW-Authenticate' in suite, 'el 401 sin WWW-Authenticate'
for rol in ('socio', 'staff', 'admin', 'junta'):
    assert f'\"{rol}\"' in suite, f'la matriz no cubre el rol {rol}'

# (3) LA MIGRACIÓN: los tests de contrato ya NO golpean sin credencial
for t in ('test_gobierno_confianza.py', 'test_gobierno_pruebas.py', 'test_gobierno_costos.py'):
    src = (club / f'backend/tests/unit/api/{t}').read_text(encoding='utf-8')
    crudo = re.findall(r'c\.get\(\"/api/gobierno/[a-z]+\"\)', src)
    assert not crudo, f'{t}: {len(crudo)} GETs sin credencial — la migración incompleta'
    assert '_admin_headers' in src, f'{t}: sin el helper autenticado'

# (4) EL TRANSPORTE: fetchPanel* con getAuthHeaders y 401/403 nombrados
api = (club / 'frontend/src/shared/lib/api.ts').read_text(encoding='utf-8')
assert api.count('headers: await getAuthHeaders(),') == 3, 'los 3 fetchers no adjuntan credencial'
assert api.count('respStatus === 401') == 3, 'el 401 no se nombra en los 3 fetchers'
assert api.count('respStatus === 403') == 3, 'el 403 no se nombra en los 3 fetchers'
assert 'auth().logout();' in api, 'el 401 no cierra sesión'

# (5) EL CONTRATO PÚBLICO INTACTO: health/login siguen SIN exigir sesión
assert 'export async function healthCheck' in api, 'healthCheck tocado — fuera de alcance'
assert 'export async function loginRequest' in api, 'loginRequest tocado — fuera de alcance'

# (6) masters v9.50 + ADR-0029 + G50 + job-name
base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.50' in base and 'END OF MASTER_BASE.md v9.50' in base, 'BASE no bumped a v9.50'
adr = (club / 'docs/decisions/ADR-0029-bff-detrás-de-auth.md').read_text(encoding='utf-8')
assert 'OWASP' in adr and 'API8' in adr, 'ADR-0029 sin BD-8 citada'
assert 'require_roles' in adr, 'ADR-0029 sin la decisión central'
g50 = (club / 'docs/GUIA-CONSOLIDADA-G50.md').read_text(encoding='utf-8')
assert 'OLA 7' in g50 and 'PRODUCCIÓN VISIBLE' in g50, 'G50 sin la Ola 7 chartered'
assert 'GUIA-CONSOLIDADA-G49' not in g50 or 'histórico' in g50.lower(), 'G50 sin herencia H-13 declarada'
import subprocess
ci = Path('.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1651' in ci, 'job-name no actualizado a 1651'

print('   hechos: la puerta (3 handlers × require_roles) · la suite (matriz + tokens firmados)')
print('   hechos: la migración (0 GETs sin credencial) · el transporte (3× getAuthHeaders + 401/403)')
print('   hechos: health/login intactos · masters v9.50 · ADR-0029 con BD-8 · G50 · job-name 1651')
" 2>/tmp/ct100.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del cierre no calzan — revertido (pegame /tmp/ct100.out)"
fi
ok 'hechos del cierre verificados (stdlib): puerta · suite · migración · transporte · contrato público · masters'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #118 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #118 · 5/5 VERDE: pytest 1651 (+20 la puerta) · consistency 13/13 v9.50 · superficie 19/207/207 · guardian 15087 EXACTO · lint 1542 EXACTO · vitest 539"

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
    echo "$i/20 · esperando que arranque el run (run #118 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #118 · EL HALLAZGO S58 CERRADO DE RAÍZ ✓"
        echo "  · La puerta: require_roles(admin,junta) en los TRES endpoints —"
        echo "    el patrón del corpus (agents.py), escrito una vez, aplicado"
        echo "    por-endpoint como manda la doc de FastAPI."
        echo "  · La matriz viva: 401 sin credencial · 401 basura · 403 socio/"
        echo "    staff · 200 admin/junta — el 401 del extraño es el primer"
        echo "    check del panel."
        echo "  · pytest 1631→1651 (+20) · ratchets EXACTOS: vitest 539 ·"
        echo "    guardian 15087 · lint 1542 — cero deuda nueva."
        echo "  · Masters v9.50 · G50 heredada ÍNTEGRA con la Ola 7 chartered ·"
        echo "    superficie MCP INTACTA 19/207/207 · MC 13/13 v9.50."
        echo "  · Siguiente paso: Ola 7.2 (Q-PV-02) — el arranque de la junta:"
        echo "    compose de producción, un comando y la reunión imprime el"
        echo "    acta. BD-9 al inicio de esa sesión."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.50 · job-name 1651"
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
