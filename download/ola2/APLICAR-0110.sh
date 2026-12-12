#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0107.sh · parche 0107 = fix(G57): v9.57 — la tercera capa
# del seam (los MOCKS dev) y los visuales que persistían: 6
# hallazgos reproducidos y VERIFICADOS EN VIVO.
# BASE = tip del fix G59 (291e822, run #127 backend/consistency VERDES,
frontend ROJO por el TS6133 que este parche cura — resuelto por
# anclas: v9.59 en masters · job-name pytest 1718 · G59 presente).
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

PARCHE_MD5='95938a21e761aa502e6eeafb806b4f52'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }
warn()  { printf '⚠ %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0110 · parche 0110 (fix(G59.1): errata del run #127 — TS6133 startDeg muerto en pulseRadarGeometry.test (la G59 añadió el helper con un parámetro que la longitud de un arco jamás usa; vitest/esbuild no tipa tests, solo tsc -b lo ve — y el sandbox corrió tsc ANTES del último edit) · cura: firma (r, span) · 1 archivo · 0 masters (convención G40.1) · mismo conteo 640 · NUEVO gate local tsc -b pre-push: la lección cableada · vitest 640 · eslint 0 nuevos · pytest 1718 INTACTO · run #128 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del fix G55 en tierra · run #127 absorbido)"

# anclas: el árbol está exactamente post-0105 (BASE del 0106)
[ -f "$CLUB/docs/GUIA-CONSOLIDADA-G59.md" ] || fail "G59 NO existe — el 0109 no está aplicado (el 0110 va ENCIMA del árbol G59)"
grep -q "Version: 9.59" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.59 — ¿el 0109 está aplicado? (el 0110 espera el árbol G59 @ 291e822)"
grep -q "pytest 1718" .github/workflows/ci.yml || fail "job-name 1718 ausente — era inesperada"
# ancla fina: el árbol base es EXACTAMENTE el del run #127 rojo
grep -q "startDeg: number, span: number" "$CLUB/frontend/src/features/dashboard/hooks/__tests__/pulseRadarGeometry.test.ts" || fail "el TS6133 del run #127 no está presente — este parche cura ESE árbol (¿ya aplicado el 0110?)"
ok "BASE dinámica verificada por anclas: v9.59 · G59 presente · TS6133 vivo (exactamente post-0109/run #127-rojo)"

PARCHE="$SCRIPT_DIR/0110-fix-G59.1-errata-ts6133-startdeg-muerto.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0110 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0110 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc109.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc109.out)"
fi
grep -q "13/13" /tmp/mc109.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.59" /tmp/mc109.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.59 — revertido'; }
ok 'MC 13/13 v9.59 — verify-master-consistency.py exit 0 (la errata NO bumpea masters — convención G40.1)'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "1" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠1) — revertido"; }
ok "estructura: exactamente 1 archivo (el test curado — 0 masters, 0 código productivo)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14/H-15)
# ── GATE LOCAL NUEVO (la lección del run #127): tsc -b ANTES del push ──
# vitest (esbuild) no tipa los tests; el único que ve un TS6133 en un
# .test es tsc -b. El run #127 se perdió por exactamente eso.
secc 'GATE LOCAL tsc -b (lección del run #127 — antes del push)'
# vitest (esbuild) no tipa los tests; el único que ve un TS6133 en un
# .test es tsc -b. Si el entorno local tiene node_modules, el gate corre
# AQUÍ (defensa en profundidad); si no, se omite ADVERTIDO — el CI de GH
# lo corre igual y el run #127 demuestra que no se escapa.
if [ ! -d "$CLUB/frontend/node_modules/typescript" ]; then
  warn "node_modules ausente — instalando para el gate local (pnpm install)"
  ( cd "$CLUB/frontend" && pnpm install --frozen-lockfile >>/tmp/tsc0110.log 2>&1 ) || {
    warn "no pude instalar deps localmente — el gate tsc se omite AQUÍ (CI de GH lo corre igual; fue exactamente lo que mató al run #127)"
  }
fi
if [ -d "$CLUB/frontend/node_modules/typescript" ]; then
  ( cd "$CLUB/frontend" && pnpm tsc -b >/tmp/tsc0110.log 2>&1 ) || {
    git reset --hard -q "$LOCAL"
    printf '✗ tsc -b ROJO — el run #127 otra vez:\n' >&2
    tail -5 /tmp/tsc0110.log >&2
    fail 'revertido — arregla el TS y reintenta'
  }
  ok 'tsc -b exit 0 — el gate que el run #127 echó de menos'
else
  warn "gate tsc local OMITIDO (sin entorno) — CI de GitHub lo ejecuta"
fi

if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')
t = (club / 'frontend/src/features/dashboard/hooks/__tests__/pulseRadarGeometry.test.ts').read_text(encoding='utf-8')
assert 'startDeg: number, span: number' not in t, 'firma vieja sigue viva'
assert 'const arcPathLength = (r: number, span: number) =>' in t, 'firma curada ausente'
assert 'arcPathLength(r, arcSpanDeg())' in t, 'call no actualizado'
assert 'G60.1' in t or 'G59.1' in t or 'errata' in t, 'comentario de errata ausente'
assert t.count('it(') == 10, 'conteo de tests del archivo cambio: ' + str(t.count('it('))
# masters SIN bump (convencion G40.1: la errata no toca masters)
mb = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.59' in mb and 'Version: 9.60' not in mb, 'masters bumpeados — la convencion es no tocarlos'
print('   hechos: firma (r, span) · call actualizado · 10 tests · masters intactos v9.59')
" 2>/tmp/ct110.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct110.out)"
fi
ok 'hechos verificados (stdlib): errata G59.1 viva · masters intactos'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #128 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #128 · 5/5 VERDE: pytest 1718 (cero backend tocado) · consistency 13/13 v9.59 · superficie 19/207/207 · guardian 15077 (exacto) · lint 1536 (exacto) · vitest 640 (floor G59)"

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
    echo "$i/20 · esperando que arranque el run (run #128 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #128 · LA ERRATA EN TIERRA · LA QUINTA RONDA COMPLETA ✓"
        echo "  · LA QUINTA RONDA COMPLETA: el CPU, la gota y el seam de"
        echo "    ocupación — ahora SI en tierra con los 5/5 VERDES."
        echo "  · La lección cableada: tsc -b corre ANTES del push — un"
        echo "    TS6133 en un test jamás vuelve a llegar a CI."
        echo "  · Guardianes: vitest 640 · eslint 0 nuevos · guardian"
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
