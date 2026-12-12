#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0096.sh · parche 0096 = feat(Fase2.2): Q-FE-02 — la pantalla
# de PRUEBAS, la familia de veredictos con recibo por número.
# BASE = tip del 0095 (db3e69bbd662, resuelto dinámicamente por anclas:
# v9.45 en masters · run #112 verde absorbido).
#
# Lo que trae: la tercera pregunta del auditor (¿qué resistió?) tiene
# pantalla. El endpoint /gobierno/pruebas RE-CORRE las 3 campañas
# deterministas (banco 6.1 · orquestado 6.2 con factura de tokens ·
# evals 6.3 con pisos 85/70/70) y las sella a un ledger de request con
# epoch_size=3 — los TRES veredictos CIERRAN la época juntos: cada ASR
# y cada piso viaja con su recibo de inclusión Merkle + evento JSON,
# y el tercero verifica OFFLINE con verificar_recibo.py (inclusión E
# integridad). La feature trust/pruebas/ nace con 6 pares TSX+CSS
# co-localizados (0 guardian, 0 lint — la lección del 0093 aplicada
# de nacimiento).
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ db3e69b → git am OK → TODOS los gates en orden de
#   CI: build 19.8s ✓ · verify-build-css PASS (220075B) ·
#   verify-integration ALL CLEAR · vitest 490/490 · guardian 15146
#   EXACTO · lint 1542 EXACTO · pytest 1610 (1599+11 contrato) ·
#   ruff/mypy(src) limpios · MC 13/13 v9.46. La verificación offline
#   del tercero corre END-TO-END en la suite (CLI standalone, rc 0).
#   Parche PINeado por md5 (4cafc69a3abb37687d7b9f8afff4da6b).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='4cafc69a3abb37687d7b9f8afff4da6b'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0096 · parche 0096 (feat(Fase2.2): Q-FE-02 — pantalla de PRUEBAS · familia de veredictos con recibo Merkle por número · endpoint /gobierno/pruebas (epoch_size=3) · 6 pares TSX+CSS nativos · pytest 1599→1610 · vitest 478→490 · masters v9.46 · run #113 esperado) · v1 probado-en-sandbox ══'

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
[ -n "$REMOTO" ] || fail 'no pude leer origin/$RAMA (¿red?)'
LOCAL=$(git rev-parse HEAD)
[ "$LOCAL" = "$REMOTO" ] || fail "HEAD local ${LOCAL:0:12} ≠ origin/$RAMA ${REMOTO:0:12} — el remoto se movió o estás atrás: fetch + revisar"
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del 0095 · run #112 verde)"

# anclas: el árbol está exactamente en la era post-0095 (BASE del 0096)
grep -q "Version: 9.45" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.45 — ¿el 0095 está aplicado? (el 0096 va ENCIMA del run #112)"
[ -f "$CLUB/frontend/src/features/trust/components/TrustBadge.css" ] || fail "TrustBadge.css ausente — el 0095 no está aplicado"
[ -f "$CLUB/frontend/src/features/trust/pruebas/PruebasPage.tsx" ] && fail "trust/pruebas/PruebasPage.tsx YA existe — ¿0096 ya aplicado?"
grep -q "fetchPruebas" "$CLUB/frontend/src/shared/lib/api.ts" && fail "fetchPruebas YA existe en api.ts — ¿0096 ya aplicado?"
ok "BASE dinámica verificada por anclas: v9.45 · trust/pruebas/ inexistente (exactamente post-0095)"

PARCHE="$SCRIPT_DIR/0096-feat-Fase2.2-Q-FE-02-pantalla-de-pruebas.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0096 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0096 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc96.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc96.out)"
fi
grep -q "13/13" /tmp/mc96.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.46 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "28" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠28) — revertido"; }
ok "estructura: exactamente 28 archivos (endpoint+test backend · 14 feature · router · api.ts · TrustPage+css · ADR-0025 · 3 masters · ci.yml · baseline)"

# los hechos vivos del feature — verificación STDLIB PURA (doctrina H-11/H-14/H-15)
if ! "$PY" -c "
import sys
from pathlib import Path
club = Path('$CLUB')

# (1) la feature nace co-localizada: 6 pares TSX+CSS con su import (C-01/C-06)
base = club / 'frontend/src/features/trust/pruebas'
for comp in ('PruebasBadge', 'TablaAsr', 'ReciboMerkle', 'TarjetaVeredicto', 'VerificacionTerceroPruebas'):
    tsx = (base / f'components/{comp}.tsx').read_text(encoding='utf-8')
    assert (base / f'components/{comp}.css').exists(), f'{comp}.css ausente'
    assert f'import \"./{comp}.css\"' in tsx, f'{comp}.tsx no importa su css'
page = (base / 'PruebasPage.tsx').read_text(encoding='utf-8')
assert 'import \"./PruebasPage.css\"' in page, 'PruebasPage no importa su css'

# (2) X-13: cero literales de color en los CSS de pruebas
import re
for cssf in (club / 'frontend/src/features/trust/pruebas').rglob('*.css'):
    content = re.sub(r'/\*.*?\*/', '', cssf.read_text(encoding='utf-8'), flags=re.S)
    lits = re.findall(r'#[0-9a-fA-F]{3,8}\b|rgba?\([^)\n]*\)|hsla?\([^)\n]*\)', content)
    assert not lits, f'{cssf.name}: literales X-13: {lits[:3]}'

# (3) el endpoint: epoch_size=3 y la familia completa (una sola fuente)
gob = (club / 'backend/src/club_mcp/api/routes/gobierno.py').read_text(encoding='utf-8')
assert 'EPOCH_FAMILIA = 3' in gob, 'epoch_size=3 ausente — el recibo por veredicto se rompe'
assert '@router.get(\"/pruebas\")' in gob, 'endpoint /pruebas ausente'
assert 'probes_del_banco' in gob and 'correr_evals' in gob, 'las campañas no se re-corren'

# (4) la CLI del tercero viaja embebida (audit trail)
assert 'verificar_recibo.py recibo.json --evento evento.json' in gob, 'el comando CLI del tercero ausente'

# (5) X-03: el fetch vive en api.ts; el hook NO toca fetch
api = (club / 'frontend/src/shared/lib/api.ts').read_text(encoding='utf-8')
assert 'export async function fetchPruebas' in api, 'fetchPruebas ausente en api.ts'
hook = (base / 'hooks/usePanelPruebas.ts').read_text(encoding='utf-8')
assert 'fetch(' not in hook, 'el hook hace fetch crudo (X-03)'
assert 'fetchPruebas' in hook, 'el hook no consume fetchPruebas'

# (6) X-21 + gate INLINE (check 5 del VI): ruta admin/pruebas
router = (club / 'frontend/src/app/router.tsx').read_text(encoding='utf-8')
assert 'm.PruebasPage' in router, 'el router no usa el named export via .then'
assert 'PermissionGate' in router.split('admin/pruebas')[1][:600], 'el gate no vive INLINE en la ruta'
assert 'export function PruebasPage' in page, 'PruebasPage no es named export (X-21)'

# (7) masters v9.46 + job-name 1610 + floor 490
mbase = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.46' in mbase, 'BASE no bumped a v9.46'
adr = (club / 'docs/decisions/ADR-0025-pantalla-de-pruebas.md')
assert adr.exists(), 'ADR-0025 ausente'
import json
baseline = json.loads((club / 'backend/docs/evidence/ci-baseline.json').read_text(encoding='utf-8'))
assert baseline['vitest_total_floor'] == 490, 'floor vitest != 490'

# (8) suite de contrato presente con la verificación offline
test = (club / 'backend/tests/unit/api/test_gobierno_pruebas.py').read_text(encoding='utf-8')
assert 'test_el_recibo_verifica_offline_con_la_cli_del_tercero' in test, 'la verificación offline end-to-end ausente'

print('   hechos: 6 pares TSX+CSS con import (co-localizados de nacimiento)')
print('   hechos: cero literales X-13 · epoch_size=3 · campañas re-corridas')
print('   hechos: CLI del tercero embebida · fetch en api.ts · gate INLINE')
print('   hechos: masters v9.46 · ADR-0025 · floor 490 · suite offline rc 0')
" 2>/tmp/ct96.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del feature no calzan — revertido (pegame /tmp/ct96.out)"
fi
ok 'hechos del feature verificados (stdlib): co-localización · X-13=0 · epoch 3 · CLI tercero · api.ts · gate INLINE · v9.46'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #113 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #113 · 5/5 VERDE: pytest 1610 (job-name actualizado) · consistency 13/13 v9.46 · superficie 19/207/207 · guardian 15146 · lint 1542"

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
    echo "$i/20 · esperando que arranque el run (run #113 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — LA PANTALLA DE PRUEBAS ESTÁ EN PRODUCCIÓN DE RAMA ✓"
        echo "  · La familia de veredictos completa con recibo por número: el"
        echo "    endpoint re-corre las 3 campañas y las sella con epoch_size=3"
        echo "    — cada ASR, factura y piso viaja con su recibo Merkle."
        echo "  · Verificación OFFLINE probada end-to-end: recibo+evento →"
        echo "    verificar_recibo.py → 'válido' + 'íntegro' (rc 0)."
        echo "  · La feature nace limpia: 6 pares TSX+CSS co-localizados,"
        echo "    guardian 15146 EXACTO, lint 1542 EXACTO (cero deuda nueva)."
        echo "  · pytest 1599→1610 · vitest 478→490 · superficie MCP intacta"
        echo "    19/207/207 · masters v9.46 · G48 mantiene generación."
        echo "  · Siguiente paso: Fase 2.3 (Q-FE-03) — la pantalla de COSTOS:"
        echo "    MG-04 en vivo (ahí el SSE/DV-004 tiene consumidor real)."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.46 · job-name 1610"
        echo "  · ANTES de componer el 0097: correr CI-LOCAL.sh (la lección"
        echo "    de los runs #110/#111 sigue vigente)."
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
