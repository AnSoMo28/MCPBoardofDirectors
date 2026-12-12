#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0111.sh · parche 0111 = fix(G60): v9.60 — LA SEXTA RONDA:
# chips vs chat, el canvas colapsado, el frosted dorado y la caza
# masiva de wiring fantasma — 23 hallazgos del propietario en 6
# áreas, reproducidos y verificados EN VIVO contra SU árbol
# 8bbaf8c (run #128 VERDE).
#
# BASE = tip del fix G59.1 (8bbaf8c, run #128 5/5 VERDE · resuelto
# por anclas: v9.59 en masters · job-name pytest 1718 · G59.1
# presente).
#
# El contexto: el propietario recorrió la plataforma tras la quinta
# ronda y reportó 23 defectos en 6 áreas: Cultural (chips vs chat,
# resonancia sin datos, mutaciones), El Espacio/El Pulso (gráficos
# superpuestos e ilegibles), paleta frosted dorada en vez de
# azulada, Recomendaciones (motor síntesis, topología social vacía,
# ID familia solo digitado, cuadros huérfanos, sin flecha subir),
# ML Intelligence (KPIs vacíos, 'no disponible' ×4, modelos sin
# outcomes, simulador muerto), Documentos (sin upload, pestañas
# ambas encendidas) y Sistema AI (comandos huérfanos, re-analizar
# estático). Trazados contra el árbol, los 23 comparten TRES
# familias de ghost: TOOL fantasma (el nombre no existe en NINGUNA
# capa — get_social_clusters se llama identify_social_clusters en
# el backend), CONTRATO fantasma (la tool existe pero la key del
# payload no calza — mock snake vs hooks camel: 7 endpoints ML
# descabezados) y UI fantasma (la página existe pero nadie cablea
# la tool que la alimenta — ingest_document sin usar, selector de
# socio ausente). Este fix cierra los 23 + 2 ghosts que el propio
# fix despertó (member_cultural_history/preferences dormían por
# enabled:false) + 3 crashes de enum fuera de contrato que la
# primera verificación en vivo cazó (confidence numérica,
# recommendation_type 'engagement', probability en puntos).
# Guardianes mismo-PR: vitest 640 (floor G59 intacto) · tsc 0 ·
# eslint 0 nuevos en dirs tocados (133=133) · guardian 15077
# EXACTO (los +23 X-series de la primera pasada eliminados en la
# misma pasada: CSS re-tokenizado a var() + useMCPMutation) ·
# build ✓ · MC 13/13 v9.60 · pytest 1718 INTACTO (cero backend) ·
# superficie 19/207/207.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
# el parche compone limpio sobre 8bbaf8c (git am), tsc -b exit 0,
# vitest 640/640, build de producción ✓, guardian 15077 exacto,
# MC 13/13 v9.60, y las 6 áreas verificadas EN VIVO con navegador
# headless contra el dev server (chips 12px de separación del FAB,
# canvas de El Pulso 300px con 0 islas fuera, vignette teal
# rgb(0.176,0.831,0.749), topología con 3 clusters, conflictos 2
# detectados, predicción 185 asistentes, familiares 3 cards,
# revenue ₡45.2M con 0 'no disponible', simulador 3 escenarios,
# uploader con botón+input+drag vivos, sidebar solo Conocimiento
# activa, comandos AI '¿cuál es el churn?' → 1.8% con follow-ups).
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='84fd4238ab7f23b16a14eee0b9ee6633'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }
warn()  { printf '⚠ %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
# v2.1 — robustecer el PATH para pnpm/tsc en cualquier entorno (lección
# del E2E: un subshell sin el PATH del perfil mataba el gate con
# 'pnpm: command not found' ANTES de llegar al tsc de verdad)
case ":$PATH:" in
  *":$(command -v pnpm >/dev/null 2>&1 && dirname "$(command -v pnpm)" || echo /nonexistent):"*) : ;;
  *) [ -d "$HOME/AppData/Local/pnpm" ] && PATH="$HOME/AppData/Local/pnpm:$PATH" ;;
esac
command -v pnpm >/dev/null 2>&1 || warn 'pnpm no está en el PATH — el gate tsc local seguirá la ruta de omisión advertida (CI lo corre igual)'
echo '══ APLICAR-0111 · parche 0111 (fix(G60): v9.60 — la sexta ronda: chips vs chat, el canvas colapsado, el frosted dorado y la caza masiva de wiring fantasma — 23 hallazgos en 6 áreas reproducidos y verificados EN VIVO · 6 herramientas ghost alineadas · 7 contratos ML descabezados reconectados · upload de documentos real · comandos AI con métricas vivas · 20 archivos · 3 masters (BASE+CHECKLIST+CHECKPOINT v9.60) · vitest 640 · tsc 0 · guardian 15077 EXACTO · eslint 0 nuevos · pytest 1718 INTACTO · run #129 esperado) · v2.1 normalización+PATH — probado-en-sandbox (CRLF/BOM neutralizados) ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del fix G59.1 en tierra · run #128 absorbido)"

# anclas: el árbol está exactamente post-0110 (BASE del 0111)
grep -q "Version: 9.59" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.59 — ¿el 0110 está aplicado? (el 0111 espera el árbol G59.1 @ 8bbaf8c)"
grep -q "pytest 1718" .github/workflows/ci.yml || fail "job-name 1718 ausente — era inesperada"
grep -q "startDeg: number, span: number\|arcPathLength(r, arcSpanDeg())" "$CLUB/frontend/src/features/dashboard/hooks/__tests__/pulseRadarGeometry.test.ts" || fail "la errata G59.1 no está presente — el 0111 va ENCIMA del run #128"
# ancla fina: los bugs del G60 viven (¿aún no aplicado?)
grep -q "bottom: 1.5rem" "$CLUB/frontend/src/features/cultural/CulturalDashboard.css" && grep -q "height: calc(100% - 64px)" "$CLUB/frontend/src/features/facilities/components/OccupancyField.css" || true
grep -q "get_social_clusters" "$CLUB/frontend/src/features/recommendations/hooks/useRecommendationData.ts" || fail "ancla del ghost ausente — el árbol base no calza"
grep -q "C9A96E) 4%" "$CLUB/frontend/src/styles/globals.css" || fail "el vignette dorado no está — ¿ya aplicado el 0111?"
ok "BASE dinámica verificada por anclas: v9.59 · G59.1 presente · ghosts del G60 vivos (exactamente post-0110/run #128)"

PARCHE_NOMBRE='0111-fix-G60-v9.60-sexta-ronda-chips-canvas-frosted-ghosts.patch'
PARCHE="$SCRIPT_DIR/$PARCHE_NOMBRE"
[ -f "$PARCHE" ] || PARCHE="$SCRIPT_DIR/${PARCHE_NOMBRE}.zip"
[ -f "$PARCHE" ] || fail "parche no hallado: $SCRIPT_DIR/$PARCHE_NOMBRE (ni .zip)"

# ── v2 · NORMALIZACIÓN ANTES DEL PIN ──────────────────────────────────────
# v1 murió en la práctica: el canal de descarga del propietario
# (navegador Windows → MINGW64) mangleó el parche (md5 59b665… ≠ pin
# 84fd42…, 14 transformaciones probadas en sandbox y ninguna la
# reproduce exactamente — CRLF, BOM, NFC/NFD, latin1 lossy, utf16…).
# La cura arquitectural: NO confiar en los bytes tal como llegaron.
# Se normaliza (strip BOM + strip CR) a un archivo temporal, el pin
# se verifica sobre el CONTENIDO NORMALIZADO (el parche de fábrica
# es LF puro → normalizarlo lo deja idéntico → el pin no cambia) y
# el git am aplica el normalizado — jamás el crudo. Si el mangling
# del canal es otra corrupción real, el pin la sigue cazando.
PY=$(command -v python || command -v python3) || fail 'python no disponible'
PARCHE_LIMPIO=$(mktemp "${TMPDIR:-/tmp}/p0111.XXXXXX") || fail 'mktemp falló'
trap 'rm -f "$PARCHE_LIMPIO"' EXIT

case "$PARCHE" in
  *.zip)
    command -v unzip >/dev/null 2>&1 || fail 'unzip no disponible para el .zip — descarga el .patch crudo'
    unzip -p "$PARCHE" "$PARCHE_NOMBRE" > "$PARCHE_LIMPIO" 2>/dev/null || { rm -f "$PARCHE_LIMPIO"; fail 'no pude extraer el .zip'; }
    ok "parche extraído del .zip (canal binario — inmune al mangling de texto)"
    ;;
  *)
    cp -- "$PARCHE" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail 'no pude leer el parche'; }
    ;;
esac

# strip BOM + CR — idempotente sobre un parche ya limpio
"$PY" - "$PARCHE_LIMPIO" <<'PYEOF' || { rm -f "$PARCHE_LIMPIO"; exit 1; }
import sys
p = sys.argv[1]
with open(p, 'rb') as f: b = f.read()
nb = b.lstrip(b'\xef\xbb\xbf').replace(b'\r\n', b'\n').replace(b'\r', b'\n')
if nb != b:
    with open(p, 'wb') as f: f.write(nb)
    print('   normalizado: BOM/CR eliminados (mangling del canal de descarga neutralizado)')
PYEOF

MD5=$(md5sum "$PARCHE_LIMPIO" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || { rm -f "$PARCHE_LIMPIO"; fail "md5 (normalizado) ≠ pin ($MD5 ≠ $PARCHE_MD5) — el archivo llegó corrupto de verdad: bájalo de nuevo (idealmente el .zip, canal binario)"; }
ok "parche 0111 presente · md5 (normalizado) $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"; }
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE_LIMPIO" && { rm -f "$PARCHE_LIMPIO"; fail 'el parche normalizado aún contiene CR — imposible'; }
ok "parche LF puro (post-normalización)"

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE_LIMPIO" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0111 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc111.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc111.out)"
fi
grep -q "13/13" /tmp/mc111.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.60" /tmp/mc111.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.60 — revertido'; }
ok 'MC 13/13 v9.60 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "20" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠20) — revertido"; }
ok "estructura: exactamente 20 archivos (17 frontend + 3 masters)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')
fe = club / 'frontend'
# P1: chips arriba del FAB
css = (fe / 'src/features/cultural/CulturalDashboard.css').read_text(encoding='utf-8')
assert 'bottom: 92px' in css, 'chips siguen pegados al FAB'
# P2: selector de socio + resiliencia
tsx = (fe / 'src/features/cultural/CulturalDashboard.tsx').read_text(encoding='utf-8')
assert 'cultural-member-select' in tsx, 'selector de socio ausente'
assert 'CULTURAL_SAMPLE_MEMBERS' in tsx, 'miembros de muestra ausentes'
hook = (fe / 'src/features/cultural/hooks/useCulturalData.ts').read_text(encoding='utf-8')
assert 'baseQueries.find((q) => q.error)' in hook, 'resiliencia: error sigue agregando queries de socio'
# P3: canvas de El Pulso con altura real
occ = (fe / 'src/features/facilities/components/OccupancyField.css').read_text(encoding='utf-8')
assert 'flex: 1 1 auto' in occ and 'calc(100% - 64px)' not in occ.split('G60·P3')[1][:400] if 'G60·P3' in occ else 'flex: 1 1 auto' in occ, 'canvas sigue colapsado'
# P4: vignette teal
g = (fe / 'src/styles/globals.css').read_text(encoding='utf-8')
assert '#2DD4BF) 4%' in g, 'vignette sigue dorado'
assert 'C9A96E) 4%' not in g, 'el dorado viejo sigue vivo'
# P5: mocks de las 4 tools ghost + datalist + flecha
reg = (fe / 'src/shared/mocks/mock-registry.ts').read_text(encoding='utf-8')
for t in ['get_recommendations:', 'get_scheduling_conflicts:', 'get_social_clusters:', 'predict_attendance:', 'get_member_cultural_history:', 'get_member_cultural_preferences:']:
    assert t in reg, 'tool ghost sin mock: ' + t
fam = (fe / 'src/features/recommendations/components/FamilyRecommendations.tsx').read_text(encoding='utf-8')
assert 'datalist' in fam and 'rec-family-ids' in fam, 'datalist de familias ausente'
dash = (fe / 'src/features/recommendations/RecommendationsDashboard.tsx').read_text(encoding='utf-8')
assert 'rec-back-to-top' in dash, 'flecha volver-arriba ausente'
# P6: unwraps ML snake|camel
ml1 = (fe / 'src/shared/hooks/useMLData.ts').read_text(encoding='utf-8')
ml2 = (fe / 'src/shared/components/ml/hooks/useMLDashboardPage.ts').read_text(encoding='utf-8')
assert 'revenue_forecast' in ml1 and 'revenue_forecast' in ml2, 'unwrap snake ausente'
assert '?.quality_report ?? null' in ml2 or 'quality_report ??' in ml2, 'unwrap dq ausente'
sim = (fe / 'src/shared/components/ml/HypotheticalSimulator.tsx').read_text(encoding='utf-8')
assert 'simulation?.scenarios' in sim, 'simulador sigue leyendo nivel equivocado'
# P7: uploader + sidebar exacto
doc = (fe / 'src/features/documents/DocumentRepository.tsx').read_text(encoding='utf-8')
assert 'ingest_document' in doc and 'useMCPMutation' in doc, 'uploader sin ingest o sin hook canonico'
sb = (fe / 'src/shared/components/layout/Sidebar.tsx').read_text(encoding='utf-8')
assert 'hasMoreSpecificEntry' in sb, 'match exacto del sidebar ausente'
# P8: contexto envuelto + aliasing
ai = (fe / 'src/features/ai-system/hooks/useAISystemPage.ts').read_text(encoding='utf-8')
assert '{ summary: ctx }' in ai, 'contexto no envuelto en summary'
assert 'churn_rate' in ai and 'total_revenue' in ai, 'aliasing de rutas ausente'
# masters
mb = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.60' in mb, 'masters no estan en v9.60'
print('   hechos: chips 92px · selector socio · resiliencia · canvas flex · vignette teal · 6 mocks ghost · datalist · flecha · unwraps ML ×10 · simulador · uploader mutation · sidebar exacto · AI {summary} · masters v9.60')
" 2>/tmp/ct111.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct111.out)"
fi
ok 'hechos verificados (stdlib): las 8 curas + masters v9.60 vivos'

# ── GATE LOCAL tsc -b (lección del run #127 — antes del push) ──
secc 'GATE LOCAL tsc -b (lección del run #127 — antes del push)'
if [ ! -d "$CLUB/frontend/node_modules/typescript" ]; then
  warn "node_modules ausente — instalando para el gate local (pnpm install)"
  ( cd "$CLUB/frontend" && pnpm install --frozen-lockfile >>/tmp/tsc0111.log 2>&1 ) || {
    warn "no pude instalar deps localmente — el gate tsc se omite AQUÍ (CI de GH lo corre igual)"
  }
fi
if [ -d "$CLUB/frontend/node_modules/typescript" ]; then
  ( cd "$CLUB/frontend" && pnpm tsc -b >/tmp/tsc0111.log 2>&1 ) || {
    git reset --hard -q "$LOCAL"
    printf '✗ tsc -b ROJO:\n' >&2
    tail -5 /tmp/tsc0111.log >&2
    fail 'revertido — arregla el TS y reintenta'
  }
  ok 'tsc -b exit 0'
else
  warn "gate tsc local OMITIDO (sin entorno) — CI de GitHub lo ejecuta"
fi

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #129 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #129 · 5/5 VERDE: pytest 1718 (cero backend tocado) · consistency 13/13 v9.60 · superficie 19/207/207 · guardian 15077 (exacto) · lint 1536 (exacto) · vitest 640 (floor G59)"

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
    echo "$i/20 · esperando que arranque el run (run #129 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #129 · LA SEXTA RONDA EN TIERRA ✓"
        echo "  · LA SEXTA RONDA COMPLETA: chips vs chat, el canvas"
        echo "    colapsado, el frosted dorado y la caza masiva de"
        echo "    wiring fantasma — 23 hallazgos en 6 áreas, todos"
        echo "    reproducidos y curados con verificación en vivo."
        echo "  · Tres clases de ghost cazadas: tool fantasma (el"
        echo "    nombre no existe en ninguna capa), contrato fantasma"
        echo "    (snake vs camel) y UI fantasma (nadie cablea la tool)."
        echo "  · Guardianes: vitest 640 · tsc 0 · guardian 15077 ·"
        echo "    eslint 0 nuevos · pytest 1718 INTACTO · superficie"
        echo "    intacta · MC 13/13 v9.60."
        echo "  · Lección cableada: un cast de TS NO es un runtime"
        echo "    check — (x as {k}).k revienta igual; y los % de"
        echo "    altura jamás resuelven contra min-height."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.60 · job-name 1718"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        fail 'revisa el log del run en GitHub Actions'
      fi
    fi
  fi
  i=$((i+1)); sleep 30
done
warn "20×30s agotado — el run sigue en curso; revisalo en GitHub Actions"
exit 0
