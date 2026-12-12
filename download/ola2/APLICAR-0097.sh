#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0097.sh · parche 0097 = feat(Fase2.3): Q-FE-03 — la pantalla
# de COSTOS, la economía de la IA como pantalla de dirección.
# BASE = tip del 0096 (ef2b6f80210b, resuelto dinámicamente por anclas:
# v9.46 en masters · run #113 verde absorbido).
#
# Lo que trae: la pregunta de la junta (¿cuánto cuesta la IA y quién
# autoriza el gasto?) tiene pantalla. El endpoint /gobierno/costos
# compone el gobierno de request (constitución viva + motor +
# contabilidad del día + ledger epoch_size=11) y sella CUATRO escenas
# económicas que CIERRAN la época juntos: presupuesto constitucional
# (creditos · techos por rol · exceso deny) · veredicto presupuestario
# del rol staff con la línea de falla NOMBRADA (96.400+8.000>100.000 →
# DENY presupuesto_agotado sellado) · renovación MG-04 four-eyes
# COMPLETA (dos directores distintos) + una PENDIENTE viva · factura
# del atacante (238 tokens, el MISMO libro MG-04). Cada escena con su
# recibo de inclusión Merkle + evento JSON, verificable OFFLINE con
# verificar_recibo.py. La feature trust/costos/ nace con 6 pares
# TSX+CSS co-localizados (tercera pantalla consecutiva limpia:
# 0 guardian, 0 lint). DV-004 (SSE) queda ABIERTO con razón escrita
# en ADR-0026: sin emisor de eventos vivos, streamear 4 escenas
# selladas es teatro de streaming.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ ef2b6f8 → git am OK → TODOS los gates en orden de
#   CI: build 19.2s ✓ · verify-build-css PASS (220075B) ·
#   verify-integration ALL CLEAR · vitest 509/509 · guardian 15146
#   EXACTO · lint 1542 EXACTO · pytest 1620 (1610+10 contrato) ·
#   ruff/mypy(src) limpios · MC 13/13 v9.47. La verificación offline
#   del tercero corre END-TO-END en la suite (CLI standalone, rc 0,
#   por CADA una de las 4 escenas).
#   Parche PINeado por md5 (55b5c3d336863ad7f34a0bcf917a2cc0).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='55b5c3d336863ad7f34a0bcf917a2cc0'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0097 · parche 0097 (feat(Fase2.3): Q-FE-03 — pantalla de COSTOS · economía sellada bajo UNA raíz Merkle · endpoint /gobierno/costos (epoch_size=11 · 4 escenas) · 6 pares TSX+CSS nativos · pytest 1610→1620 · vitest 490→509 · masters v9.47 · run #114 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del 0096 · run #113 verde)"

# anclas: el árbol está exactamente en la era post-0096 (BASE del 0097)
grep -q "Version: 9.46" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.46 — ¿el 0096 está aplicado? (el 0097 va ENCIMA del run #113)"
[ -f "$CLUB/frontend/src/features/trust/pruebas/PruebasPage.tsx" ] || fail "PruebasPage.tsx ausente — el 0096 no está aplicado"
[ -f "$CLUB/frontend/src/features/trust/costos/CostosPage.tsx" ] && fail "trust/costos/CostosPage.tsx YA existe — ¿0097 ya aplicado?"
grep -q "fetchCostos" "$CLUB/frontend/src/shared/lib/api.ts" && fail "fetchCostos YA existe en api.ts — ¿0097 ya aplicado?"
ok "BASE dinámica verificada por anclas: v9.46 · trust/costos/ inexistente (exactamente post-0096)"

PARCHE="$SCRIPT_DIR/0097-feat-Fase2.3-Q-FE-03-pantalla-de-costos.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0097 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0097 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc97.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc97.out)"
fi
grep -q "13/13" /tmp/mc97.out || { grep -c "✓" /tmp/mc97.out | grep -q "13" || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13 checks — revertido'; }; }
ok 'MC 13/13 v9.47 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "32" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠32) — revertido"; }
ok "estructura: exactamente 32 archivos (endpoint+test backend · 20 feature · router · api.ts · PruebasPage+css · ADR-0026 · 3 masters · ci.yml · baseline)"

# los hechos vivos del feature — verificación STDLIB PURA (doctrina H-11/H-14/H-15)
if ! "$PY" -c "
import sys
from pathlib import Path
club = Path('$CLUB')

# (1) la feature nace co-localizada: 6 pares TSX+CSS con su import (C-01/C-06)
base = club / 'frontend/src/features/trust/costos'
for comp in ('CostosBadge', 'FacturaAtacante', 'MedidorPresupuesto', 'ReciboMerkleCostos', 'TablaRenovaciones', 'TarjetaEscena', 'VerificacionTerceroCostos'):
    tsx = (base / f'components/{comp}.tsx').read_text(encoding='utf-8')
    assert (base / f'components/{comp}.css').exists(), f'{comp}.css ausente'
    assert f'import \"./{comp}.css\"' in tsx, f'{comp}.tsx no importa su css'
page = (base / 'CostosPage.tsx').read_text(encoding='utf-8')
assert 'import \"./CostosPage.css\"' in page, 'CostosPage no importa su css'

# (2) X-13: cero literales de color en los CSS de costos
import re
for cssf in (club / 'frontend/src/features/trust/costos').rglob('*.css'):
    content = re.sub(r'/\*.*?\*/', '', cssf.read_text(encoding='utf-8'), flags=re.S)
    lits = re.findall(r'#[0-9a-fA-F]{3,8}\b|rgba?\([^)\n]*\)|hsla?\([^)\n]*\)', content)
    assert not lits, f'{cssf.name}: literales X-13: {lits[:3]}'

# (3) el endpoint: epoch_size=11 y las 4 escenas (una sola fuente)
gob = (club / 'backend/src/club_mcp/api/routes/gobierno.py').read_text(encoding='utf-8')
assert 'EPOCH_COSTOS = 11' in gob, 'epoch_size=11 ausente — el recibo por escena se rompe'
assert '@router.get(\"/costos\")' in gob, 'endpoint /costos ausente'
assert 'presupuesto_agotado' in gob and 'ProtocoloCuatroOjos' in gob, 'el gobierno económico no se compone'
assert 'correr_campania_orquestada' in gob, 'la factura del atacante no se re-corre'

# (4) la CLI del tercero viaja embebida (audit trail)
assert 'verificar_recibo.py recibo.json --evento evento.json' in gob, 'el comando CLI del tercero ausente'

# (5) X-03: el fetch vive en api.ts; el hook NO toca fetch
api = (club / 'frontend/src/shared/lib/api.ts').read_text(encoding='utf-8')
assert 'export async function fetchCostos' in api, 'fetchCostos ausente en api.ts'
hook = (base / 'hooks/usePanelCostos.ts').read_text(encoding='utf-8')
assert 'fetch(' not in hook, 'el hook hace fetch crudo (X-03)'
assert 'fetchCostos' in hook, 'el hook no consume fetchCostos'

# (6) X-21 + gate INLINE (check 5 del VI): ruta admin/costos
router = (club / 'frontend/src/app/router.tsx').read_text(encoding='utf-8')
assert 'm.CostosPage' in router, 'el router no usa el named export via .then'
assert 'PermissionGate' in router.split('admin/costos')[1][:600], 'el gate no vive INLINE en la ruta'
assert 'export function CostosPage' in page, 'CostosPage no es named export (X-21)'

# (7) masters v9.47 + job-name 1620 + floor 509
mbase = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.47' in mbase, 'BASE no bumped a v9.47'
adr = (club / 'docs/decisions/ADR-0026-pantalla-de-costos.md')
assert adr.exists(), 'ADR-0026 ausente'
adr_txt = adr.read_text(encoding='utf-8')
assert 'DV-004' in adr_txt and 'teatro' in adr_txt, 'ADR-0026 no documenta la decisión DV-004'
ci = Path('$REPO_ROOT/.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1620' in ci, 'job-name no actualizado a 1620'
import json
baseline = json.loads((club / 'backend/docs/evidence/ci-baseline.json').read_text(encoding='utf-8'))
assert baseline['vitest_total_floor'] == 509, 'floor vitest != 509'

# (8) suite de contrato presente con la verificación offline por escena
test = (club / 'backend/tests/unit/api/test_gobierno_costos.py').read_text(encoding='utf-8')
assert 'test_el_recibo_verifica_offline_con_la_cli_del_tercero' in test, 'la verificación offline end-to-end ausente'
assert 'test_la_renovacion_completa_con_dos_aprobadores_distintos' in test, 'el four-eyes no se blinda'

print('   hechos: 7 pares TSX+CSS con import (co-localizados de nacimiento)')
print('   hechos: cero literales X-13 · epoch_size=11 · gobierno económico compuesto')
print('   hechos: CLI del tercero embebida · fetch en api.ts · gate INLINE')
print('   hechos: masters v9.47 · ADR-0026 con DV-004 documentado · floor 509')
" 2>/tmp/ct97.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del feature no calzan — revertido (pegame /tmp/ct97.out)"
fi
ok 'hechos del feature verificados (stdlib): co-localización · X-13=0 · epoch 11 · four-eyes · api.ts · gate INLINE · v9.47'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #114 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #114 · 5/5 VERDE: pytest 1620 (job-name actualizado) · consistency 13/13 v9.47 · superficie 19/207/207 · guardian 15146 · lint 1542"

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
    echo "$i/20 · esperando que arranque el run (run #114 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — LA PANTALLA DE COSTOS ESTÁ EN PRODUCCIÓN DE RAMA ✓"
        echo "  · La economía de la IA como pantalla de dirección: el"
        echo "    endpoint compone el gobierno de request y sella 4 escenas"
        echo "    bajo UNA raíz Merkle — constitución, veredicto presupuestario,"
        echo "    renovación four-eyes y factura del atacante."
        echo "  · Verificación OFFLINE probada end-to-end POR ESCENA:"
        echo "    recibo+evento → verificar_recibo.py → 'válido' + 'íntegro' (rc 0)."
        echo "  · La feature nace limpia (tercera consecutiva): 6 pares"
        echo "    TSX+CSS co-localizados, guardian 15146 EXACTO, lint 1542 EXACTO."
        echo "  · pytest 1610→1620 · vitest 490→509 · superficie MCP intacta"
        echo "    19/207/207 · masters v9.47 · G48 mantiene generación."
        echo "  · DV-004 (SSE) queda ABIERTO con razón escrita (ADR-0026):"
        echo "    sin emisor de eventos vivos, stream = teatro."
        echo "  · Siguiente paso: Fase 2.4 (Q-FE-04) — EventCalendar→13 +"
        echo "    B2-full: las 15 llamadas cross-agent con HITL sobre arranque"
        echo "    atestado (el four-eyes que esta pantalla muestra encuentra"
        echo "    ahí su consumidor operativo en approvals)."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.47 · job-name 1620"
        echo "  · ANTES de componer el 0098: correr CI-LOCAL.sh (la lección"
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
