#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0098.sh · parche 0098 = feat(Fase2.4): Q-FE-04 — B2-full, las
# 15 llamadas cross-agent con HITL sellado al gobierno.
# BASE = tip del 0097 (f9b3b1b3bbfb, resuelto dinámicamente por anclas:
# v9.47 en masters · run #114 verde absorbido).
#
# Lo que trae: el elemento único del charter §5.6 paso 2.4 — «la
# aprobación humana como evento del MISMO libro que atestigua qué
# estaba corriendo cuando se aprobó». El sello (hitl/sello.py):
# approve/reject re-miden los 6 guardianes contra el árbol VIVO y
# sellan la decisión al ledger de gobierno con época CERRADA por
# decisión — recibo Merkle autónomo, verificable offline con
# verificar_recibo.py (rc 0 probado). Fail-open honesto del sello /
# fail-closed del motor. Sin PII. Los adapters B2 completan el
# cableado de las 15 (fusión callable + reshape honesto, superficie
# 19/207/207 INTACTA) y el EventCalendar queda vivo (dataUpdatedAt,
# la deuda A-04/A-05 cerrada).
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ f9b3b1b → git am OK → TODOS los gates en orden de
#   CI: build 19.1s ✓ · verify-build-css PASS (220075B) ·
#   verify-integration ALL CLEAR · vitest 518/518 · guardian 15146
#   EXACTO · lint 1542 EXACTO · pytest 1631 (1620+11 contrato) ·
#   ruff 1129 ≤1282 / mypy 686 ≤733 · MC 13/13 v9.48 · smoke B0
#   VERDE (19/207/207 · HITL cierra). La verificación offline del
#   sello corre END-TO-END en la suite (CLI standalone, rc 0).
#   Parche PINeado por md5 (2b467364612dd8bd6848ab1f82a1e779).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='2b467364612dd8bd6848ab1f82a1e779'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0098 · parche 0098 (feat(Fase2.4): Q-FE-04 — B2-full con HITL sellado · la aprobación como recibo Merkle sobre arranque atestado · adapters B2 · EventCalendar vivo · pytest 1620→1631 · vitest 509→518 · masters v9.48 · run #115 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del 0097 · run #114 verde)"

# anclas: el árbol está exactamente en la era post-0097 (BASE del 0098)
grep -q "Version: 9.47" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.47 — ¿el 0097 está aplicado? (el 0098 va ENCIMA del run #114)"
[ -f "$CLUB/frontend/src/features/trust/costos/CostosPage.tsx" ] || fail "CostosPage.tsx ausente — el 0097 no está aplicado"
[ -f "$CLUB/backend/src/club_mcp/hitl/sello.py" ] && fail "hitl/sello.py YA existe — ¿0098 ya aplicado?"
grep -q "finance_narrative_generate" "$CLUB/backend/src/club_mcp/registry.py" && fail "el adapter B2 YA está en registry.py — ¿0098 ya aplicado?"
ok "BASE dinámica verificada por anclas: v9.47 · sello inexistente (exactamente post-0097)"

PARCHE="$SCRIPT_DIR/0098-feat-Fase2.4-Q-FE-04-b2-full-hitl-sellado.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0098 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0098 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc98.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc98.out)"
fi
grep -q "13/13" /tmp/mc98.out || { grep -c "✓" /tmp/mc98.out | grep -q "13" || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13 checks — revertido'; }; }
ok 'MC 13/13 v9.48 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "15" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠15) — revertido"; }
ok "estructura: exactamente 15 archivos (sello+test backend · registry+dashboard+routes · EventCalendar+hook+lib+test · ADR-0027 · 3 masters · ci.yml · baseline)"

# los hechos vivos del feature — verificación STDLIB PURA (doctrina H-11/H-14/H-15)
if ! "$PY" -c "
import ast, json
from pathlib import Path
club = Path('$CLUB')

# (1) el sello existe y su estructura es la doctrina
sello = (club / 'backend/src/club_mcp/hitl/sello.py').read_text(encoding='utf-8')
assert 'def sellar_decision_hitl' in sello, 'la función del sello ausente'
assert 'medir_arranque' in sello, 'el sello no cita el arranque atestado'
assert 'epoch_size=2' in sello, 'la época por decisión no está (recibo no autónomo)'
assert 'hitl_epoca_cerrada' in sello, 'el cierre deliberado ausente'
assert 'request_id' in sello and 'actor' in sello, 'detalles mínimos ausentes'
# sin PII: el note/reason del director NO se sella
assert 'note=note' not in sello and 'reason=reason' not in sello, 'PII en el sello'

# (2) las tools approve/reject sellan (fail-open honesto)
dash = (club / 'backend/src/club_mcp/agents/executive_dashboard_agent.py').read_text(encoding='utf-8')
assert dash.count('= sellar_decision_hitl(') == 2, 'approve y reject deben sellar (una LLAMADA cada uno)'
assert 'sello_estado' in dash and 'sellada' in dash, 'el estado del sello no viaja en la respuesta'

# (3) los adapters B2 con fusión callable
reg = (club / 'backend/src/club_mcp/registry.py').read_text(encoding='utf-8')
assert '\"finance_narrative_generate\"' in reg, 'adapter narrative ausente'
assert '\"finance_scenario_simulate\"' in reg, 'adapter scenario ausente'
assert '_fusable_narrative_params' in reg and 'adapt_finance_narrative' in reg, 'fusión/reshape ausentes'
assert 'adapt_finance_scenario' in reg, 'reshape scenario ausente'
# superficie INTACTA: cero @MCPTool nuevos en finance.py
fin = (club / 'backend/src/club_mcp/agents/finance.py').read_text(encoding='utf-8')
import re as _re
n_tools = len(_re.findall(r'@MCPTool', fin))
assert n_tools == 16, f'finance.py pasó de 16 a {n_tools} tools — superficie rota'

# (4) EventCalendar vivo: dataUpdatedAt expuesto y consumido
hook = (club / 'frontend/src/features/events/hooks/useEventCalendar.ts').read_text(encoding='utf-8')
assert 'dataUpdatedAt: calendarQuery.dataUpdatedAt' in hook, 'el hook no expone la moneda real'
cal = (club / 'frontend/src/features/events/EventCalendar.tsx').read_text(encoding='utf-8')
assert 'dataUpdatedAt,' in cal.split('} = useEventCalendar();')[0], 'el componente no destructura dataUpdatedAt'
assert 'useStaleness(' in cal and 'dataUpdatedAt, // Fase 2.4' in cal, 'useStaleness no recibe la moneda'
stal = (club / 'frontend/src/features/events/lib/staleness.ts').read_text(encoding='utf-8')
assert 'export function etiquetaEdad' in stal and 'export function badgeFrescura' in stal, 'la lib pura ausente'
test_stal = (club / 'frontend/src/features/events/lib/__tests__/staleness.test.ts').read_text(encoding='utf-8')
assert 'edadDatos' in test_stal and 'badgeFrescura' in test_stal, 'tests de staleness ausentes'

# (5) suite de contrato del sello con verificación offline CLI
t = (club / 'backend/tests/unit/registry/test_b2_full_sello.py').read_text(encoding='utf-8')
assert 'verificar_recibo' in t and '--evento' in t, 'verificación offline ausente'
assert 'test_el_libro_no_lleva_el_note_libre_del_director' in t, 'el blindaje sin-PII ausente'

# (6) masters v9.48 + job-name 1631 + floor 518 + ADR-0027
assert 'Version: 9.48' in (club / 'MASTER_BASE.md').read_text(encoding='utf-8'), 'BASE no bumped'
adr = club / 'docs/decisions/ADR-0027-b2-full-hitl-sellado.md'
assert adr.exists(), 'ADR-0027 ausente'
assert 'arranque atestado' in adr.read_text(encoding='utf-8'), 'ADR sin el elemento único'
ci = Path('$REPO_ROOT/.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1631' in ci, 'job-name no actualizado a 1631'
baseline = json.loads((club / 'backend/docs/evidence/ci-baseline.json').read_text(encoding='utf-8'))
assert baseline['vitest_total_floor'] == 518, 'floor vitest != 518'

print('   hechos: sello con arranque citado · época por decisión · sin PII')
print('   hechos: approve+reject sellan (fail-open) · adapters B2 con fusión callable')
print('   hechos: superficie 16 tools en finance INTACTA · dataUpdatedAt expuesto y consumido')
print('   hechos: lib staleness pura + tests · suite sello con CLI offline')
print('   hechos: masters v9.48 · ADR-0027 · job-name 1631 · floor 518')
" 2>/tmp/ct98.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del feature no calzan — revertido (pegame /tmp/ct98.out)"
fi
ok 'hechos del feature verificados (stdlib): sello · adapters · superficie intacta · EventCalendar vivo · v9.48'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #115 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #115 · 5/5 VERDE: pytest 1631 (job-name actualizado) · consistency 13/13 v9.48 · superficie 19/207/207 · guardian 15146 · lint 1542"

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
    echo "$i/20 · esperando que arranque el run (run #115 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — B2-FULL CON HITL SELLADO EN PRODUCCIÓN DE RAMA ✓"
        echo "  · El elemento único del charter §5.6 2.4: la aprobación humana"
        echo "    como recibo Merkle sobre arranque atestado — 6 guardianes"
        echo "    re-medidos en el instante de decidir, época cerrada por"
        echo "    decisión, verificación offline rc 0."
        echo "  · Las 15 llamadas cross-agent completas: adapters B2 con"
        echo "    fusión callable (narrative) y deltas aritméticos (scenario)"
        echo "    — superficie MCP intacta 19/207/207."
        echo "  · EventCalendar vivo: dataUpdatedAt expuesto, useStaleness"
        echo "    con la moneda real, badge de edad real (deuda A-04/A-05)."
        echo "  · pytest 1620→1631 · vitest 509→518 · guardian 15146 · lint"
        echo "    1542 · masters v9.48 · G48 mantiene generación."
        echo "  · Siguiente paso: Fase 2.5 (Q-FE-05) — guardian 26→45+ con"
        echo "    checks TS consumiendo los artefactos del gobierno + WCAG"
        echo "    2.2 AA (BD-7) + print de actas · ADR-0028 · bump G49 al"
        echo "    cierre de la Fase 2."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.48 · job-name 1631"
        echo "  · ANTES de componer el 0099: correr CI-LOCAL.sh (la lección"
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
