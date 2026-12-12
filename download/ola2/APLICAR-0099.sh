#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0099.sh · parche 0099 = feat(Fase2.5): Q-FE-05 — el guardian que
# lee el MISMO gobierno, a11y auditado y actas imprimibles.
# BASE = tip del 0098 (c16d25149cfa, resuelto dinámicamente por anclas:
# v9.48 en masters · sello.py presente · run #115 verde absorbido).
#
# Lo que trae: el paso que CIERRA la Fase 2 — 12 checks G-* bajo owner
# guardian:gobierno (6 a11y WCAG 2.2 AA con BD-7 citada · 3 print de
# actas con recibos Merkle EXPANDIDOS al imprimir · 3 gobierno-consumido,
# con G-GOV-03 tree-level verificando INDICE.json contra los skills .md
# con el MISMO sha256 que el guardian Python, desde TS) · guardian 33→45
# (v4.2.1) · los 15 issues cazados ARREGLADOS en el mismo parche ·
# ratchet guardian 15146→15087 (allowlist #111/#222 print-safe,
# re-baseline mismo-PR) · vitest 518→535 (17 tests de detectores) ·
# ADR-0028 · guía G49 heredada ÍNTEGRA (H-13) con la Fase 2 CERRADA ·
# masters v9.49.
#
# V2 — 2026-12-03 (mismo parche, pre-push). La v1 abortó en el host
#   Windows del propietario: el fact-check del sha del índice leía bytes
#   crudos y un checkout core.autocrlf=true (default Git-for-Windows)
#   materializa CRLF — 6/6 mismatch. El guardian TS tenía EL MISMO
#   defecto (habría roto el CI-LOCAL local). Fixes v2: sha256Texto()
#   normaliza \r\n→\n (espejo EXACTO del read_text() de Python) ·
#   G-PRINT-02/03 case-insensitive (PruebasPage/CostosPage son
#   CamelCase — el check quedaba vacuo) · patrón print que des-oculta
#   DE VERDAD (display:revert cae al origen UA que oculta; ahora:
#   summary oculto + hijos display:block + content-visibility) · +4
#   tests de regresión (vitest 535→539) · guardian v4.2.1.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real (v2):
#   clon fresco @ c16d251 → git am OK → TODOS los gates en orden de
#   CI: build 19.4s ✓ · verify-build-css PASS (220075B) ·
#   verify-integration ALL CLEAR · vitest 539/539 · guardian 15087
#   EXACTO al baseline re-baselineado · lint 1542 EXACTO (sin cambio)
#   · MC 13/13 v9.49 · pytest 1631 sin cambio (el parche no toca
#   backend/src). ADEMÁS: dry-run A/B — el MISMO arnés pasó el
#   fact-check completo en un clon core.autocrlf=true (árbol CRLF,
#   simulación del host Windows) y en un clon LF. Parche PINeado por
#   md5 (245e18d841f28a0bcd294583e6f90254).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='245e18d841f28a0bcd294583e6f90254'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0099 · parche 0099 (feat(Fase2.5): Q-FE-05 — el guardian que lee el MISMO gobierno · a11y BD-7 · actas imprimibles · guardian 33→45 v4.2.1 · vitest 518→539 · ratchet 15146→15087 · G49 íntegra · run #116 esperado) · v2 probado-en-sandbox (LF + CRLF) ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del 0098 · run #115 verde)"

# anclas: el árbol está exactamente en la era post-0098 (BASE del 0099)
grep -q "Version: 9.48" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.48 — ¿el 0098 está aplicado? (el 0099 va ENCIMA del run #115)"
[ -f "$CLUB/backend/src/club_mcp/hitl/sello.py" ] || fail "hitl/sello.py ausente — el 0098 no está aplicado"
[ -f "$CLUB/frontend/tools/__tests__/guardian-fase25.test.ts" ] && fail "guardian-fase25.test.ts YA existe — ¿0099 ya aplicado?"
grep -q "G-GOV-03" "$CLUB/frontend/architecture.manifest.ts" && fail "las reglas G-* YA están en el manifest — ¿0099 ya aplicado?"
ok "BASE dinámica verificada por anclas: v9.48 · sello presente · G-* inexistente (exactamente post-0098)"

PARCHE="$SCRIPT_DIR/0099-feat-Fase2.5-Q-FE-05-guardian-lee-gobierno.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0099 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0099 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc99.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc99.out)"
fi
grep -q "13/13" /tmp/mc99.out || { grep -c "✓" /tmp/mc99.out | grep -q "13" || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13 checks — revertido'; }; }
ok 'MC 13/13 v9.49 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "15" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠15) — revertido"; }
ok "estructura: exactamente 15 archivos (guardian+manifest+tests · 3 css print · 3 tsx a11y · ADR-0028 · G49 · 3 masters · baseline)"

# los hechos vivos del feature — verificación STDLIB PURA (doctrina H-11/H-14/H-15)
if ! "$PY" -c "
import json, re
from pathlib import Path
club = Path('$CLUB')

# (1) el guardian extendido: 12 checks G-* registrados y corriendo
guard = (club / 'frontend/tools/architecture-guardian.ts').read_text(encoding='utf-8')
assert 'const TOOL_VERSION = \"4.2.1\"' in guard, 'guardian no está en v4.2.1'
for nombre in ['checkGA11Y01_TableCaption','checkGA11Y02_ThScope','checkGA11Y03_BadgeLive',
               'checkGA11Y04_ImgAlt','checkGA11Y05_AriaUnique','checkGA11Y06_IconButtonName',
               'checkGPRINT01_PrintBlock','checkGPRINT02_DetailsOpen','checkGPRINT03_StickyRelease',
               'checkGGov01_ContractSingleSource','checkGGov02_EstadoGuardianLiteral',
               'runSkillsIndiceCheck']:
    assert nombre in guard, f'check ausente: {nombre}'
assert guard.count('checkG') >= 22, 'los checks G-* no están todos en el array CHECKS'

# (2) el manifest: las 12 reglas + owner + version sync
man = (club / 'frontend/architecture.manifest.ts').read_text(encoding='utf-8')
for regla in ['G-A11Y-01','G-A11Y-02','G-A11Y-03','G-A11Y-04','G-A11Y-05','G-A11Y-06',
              'G-PRINT-01','G-PRINT-02','G-PRINT-03','G-GOV-01','G-GOV-02','G-GOV-03']:
    assert f'\"{regla}\"' in man, f'regla ausente en manifest: {regla}'
assert 'guardian:gobierno' in man, 'owner guardian:gobierno ausente'
assert 'guardian: \"4.2.1\"' in man, 'VERSION_SYNC no actualizado a 4.2.1'
assert '\"#111\", \"#222\"' in man, 'allowlist print-safe #111/#222 ausente'

# (3) G-GOV-03 FUNCIONA de verdad: el sha del índice calza contra los .md
#     (la MISMA verificación que hará el guardian en CI)
import hashlib
skills_dir = club / 'backend/src/club_mcp/skills'
indice = json.loads((skills_dir / 'INDICE.json').read_text(encoding='utf-8'))
en_disco = sorted(f.name for f in skills_dir.glob('*.md'))
declarados = sorted(indice['skills'].keys())
assert en_disco == declarados, f'índice ≠ disco: {en_disco} vs {declarados}'
for nombre, sha in indice['skills'].items():
    # v2: igual que sha256Texto() del guardian — read_text() de Python
    # normaliza newlines (universal newlines); un checkout autocrlf=true
    # materializa CRLF y el sha de bytes crudos no calzaria. Normalizamos.
    texto = (skills_dir / nombre).read_text(encoding='utf-8').replace('\r\n', '\n')
    real = hashlib.sha256(texto.encode('utf-8')).hexdigest()
    assert real == sha, f'sha mismatch en {nombre} (¿CRLF sin normalizar?)'

# (4) las actas imprimibles: los 3 Page.css con @media print y details-open
for css in ['TrustPage.css', 'pruebas/PruebasPage.css', 'costos/CostosPage.css']:
    t = (club / f'frontend/src/features/trust/{css}').read_text(encoding='utf-8')
    assert '@media print' in t, f'{css} sin @media print'
    assert 'size: A4' in t, f'{css} sin @page A4'
for css in ['pruebas/PruebasPage.css', 'costos/CostosPage.css']:
    t = (club / f'frontend/src/features/trust/{css}').read_text(encoding='utf-8')
    assert 'details' in t and 'summary' in t, f'{css} sin details-open (los recibos imprimirían cerrados)'

# (5) los fixes a11y: las 3 live regions reales
acta = (club / 'frontend/src/features/trust/components/ActaGuardianes.tsx').read_text(encoding='utf-8')
assert 'aria-live=\"polite\"' in acta, 'el acta de guardianes no es live region'
renov = (club / 'frontend/src/features/trust/costos/components/TablaRenovaciones.tsx').read_text(encoding='utf-8')
assert 'role=\"status\"' in renov, 'el estado de renovación no se anuncia'
vered = (club / 'frontend/src/features/trust/pruebas/components/TarjetaVeredicto.tsx').read_text(encoding='utf-8')
assert 'aria-live' in vered, 'el estado del veredicto no se anuncia'

# (6) la suite de detectores + ADR-0028 + G49 + masters v9.49 + baseline
tests = (club / 'frontend/tools/__tests__/guardian-fase25.test.ts').read_text(encoding='utf-8')
assert 'checkGA11Y01_TableCaption' in tests and 'G-GOV-01' in tests and 'runSkillsIndiceCheck' not in tests, 'suite de detectores ausente'
adr = club / 'docs/decisions/ADR-0028-guardian-lee-gobierno.md'
assert adr.exists(), 'ADR-0028 ausente'
assert 'BD-7' in adr.read_text(encoding='utf-8') and 'w3.org' in adr.read_text(encoding='utf-8'), 'ADR-0028 sin BD-7 citada'
g49 = club / 'docs/GUIA-CONSOLIDADA-G49.md'
assert g49.exists(), 'G49 ausente'
g49t = g49.read_text(encoding='utf-8')
assert 'Generación G49' in g49t and 'H-13' in g49t, 'G49 sin generación/herencia declaradas'
assert 'HEREDADA' in g49t or 'heredada' in g49t, 'G49 no declara herencia íntegra'
assert 'Version: 9.49' in (club / 'MASTER_BASE.md').read_text(encoding='utf-8'), 'BASE no bumped'
baseline = json.loads((club / 'backend/docs/evidence/ci-baseline.json').read_text(encoding='utf-8'))
assert baseline['vitest_total_floor'] == 539, 'floor vitest != 539'
assert baseline['guardian_errors'] == 15087, 'baseline guardian != 15087'
ci = Path('$REPO_ROOT/.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1631' in ci, 'job-name cambió sin motivo (el parche no toca backend/src)'

print('   hechos: guardian v4.2.1 con 12 checks G-* + 12 reglas + owner gobierno')
print('   hechos: G-GOV-03 verificado con sha256 REAL (índice == disco == hashes)')
print('   hechos: 3 actas imprimibles (A4 + details-open) · 3 live regions reales')
print('   hechos: suite detectores · ADR-0028 con BD-7 · G49 heredada · v9.49 · floors')
" 2>/tmp/ct99.out; then
  git reset --hard -q "$LOCAL"
  echo "── traceback completo del fact-check:" >&2
  cat /tmp/ct99.out >&2 || true
  fail "los hechos del feature no calzan — revertido (arriba el traceback)"
fi
ok 'hechos del feature verificados (stdlib): guardian G-* · sha del índice REAL · actas · v9.49'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #116 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #116 · 5/5 VERDE: pytest 1631 (sin cambio) · consistency 13/13 v9.49 · guardian 15087 (re-baselineado) · lint 1542 · vitest floor 539"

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
    echo "$i/20 · esperando que arranque el run (run #116 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — LA FASE 2 DEL FRONTEND ESTÁ CERRADA EN TIERRA ✓"
        echo "  · El elemento único del paso: G-GOV-03 tree-level — el guardian"
        echo "    del FRONTEND verifica INDICE.json contra los skills .md con el"
        echo "    MISMO sha256 que el guardian Python, desde TS. Un check que"
        echo "    blinda un artefacto del GOBIERNO cruzando la frontera."
        echo "  · Guardian 33→45 (v4.2.1): 6 a11y WCAG 2.2 AA (BD-7 citada) +"
        echo "    3 print de actas (recibos Merkle EXPANDIDOS al imprimir) +"
        echo "    3 gobierno-consumido (una sola fuente: trust/types.ts)."
        echo "  · Los 15 issues cazados quedaron ARREGLADOS mismo parche; el"
        echo "    ratchet guardian BAJÓ 15146→15087 (allowlist print-safe)."
        echo "  · vitest 518→535 (17 tests de detectores) · lint 1542 · MC"
        echo "    13/13 v9.49 · pytest 1631 · superficie 19/207/207."
        echo "  · LA ERA COMPLETA: 2.1 confianza (#112) · 2.2 pruebas (#113) ·"
        echo "    2.3 costos (#114) · 2.4 HITL sellado (#115) · 2.5 guardian"
        echo "    (#116) — ADRs 0024-0028, cinco elementos únicos entregados."
        echo "  · La G49 viaja en el parche: heredada ÍNTEGRA (H-13) con el"
        echo "    mapa al día y la ruta nueva (ventana H-4 de la Fase 2 a"
        echo "    master · la junta USA el panel · DV-007/008 abiertos)."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.49 · job-name 1631 · guardian 15087 · floor 535"
        echo "  · ANTES de componer el 0100: correr CI-LOCAL.sh (la lección"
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
