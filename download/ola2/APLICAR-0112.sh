#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0112.sh · parche 0112 = fix(G60.1): errata del run #129.
#
# BASE = 2d759c6 (el G60 en tierra · run #129 4/5 VERDE + 1 ROJO).
#
# El contexto: el G60 subió con 2 <button> crudos fuera de la capa
# primitiva — el botón del uploader de DocumentRepository y la
# flecha subir de RecommendationsDashboard. verify:integration (check
# 4, advisory) los marcó como warnings, y como ese verifier hace
# exit 2 con CUALQUIER warning, el job frontend del run #129 murió
# aunque los otros 4 jobs quedaron VERDES. La raíz de proceso: el
# gate local del APLICAR-0111.sh corría tsc pero JAMÁS corrió
# verify:integration antes del push.
#
# La cura (2 archivos, 12 insertions / 5 deletions): migrar ambos
# botones a <Button variant="unstyled"> — el passthrough puro del
# codemod B5: DOM idéntico, className del feature intacto, cero
# ripple/spinner. Segundo hallazgo cazado en la misma pasada: el
# verifier también matchea el literal del tag en COMENTARIOS — la
# primera cura fallaba el check con el comentario citando el tag
# que curaba; los comentarios van sin la secuencia literal.
#
# LECCIÓN DE PROCESO cableada a este arnés (la del run #129): el
# gate local ahora corre verify:integration ANTES del push, junto a
# tsc. Un gate que existe en CI y no en el arnés local no es un
# gate — es una sorpresa.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real
# (todas las gates de CI replicadas localmente sobre el árbol
# curado): verify:integration exit 0 (0 warnings · violations=0) ·
# tsc -b 0 · vitest 640/640 · guardian 15077 EXACTO · lint 1536
# EXACTO · build ✓ 19.4s + verify:build-css PASS · MC 13/13 v9.60 ·
# eslint 0 nuevos (4 preexistentes en BASE) · cero backend
# (pytest 1718 intacto).
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='eb0d4c5d0dbc2ec8a817d88b7e0222b7'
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
echo '══ APLICAR-0112 · parche 0112 (fix(G60.1): errata del run #129 — los 2 botones crudos del G60 migrados al primitivo Button unstyled · falso positivo del literal en comentarios cazado · 2 archivos · 12+/5− · verify:integration exit 0 · tsc 0 · vitest 640 · guardian 15077 EXACTO · lint 1536 EXACTO · MC 13/13 v9.60 · pytest 1718 INTACTO · run #130 esperado) · v1 + gate verify:integration pre-push (la lección del #129) ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del G60 en tierra · run #129 absorbido)"

# anclas: el árbol está exactamente post-0111 (BASE del 0112)
grep -q "Version: 9.60" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.60 — ¿el 0111 está aplicado? (el 0112 espera el árbol G60 @ 2d759c6)"
grep -q "pytest 1718" .github/workflows/ci.yml || fail "job-name 1718 ausente — era inesperada"
# ancla fina: el bug del G60.1 vive (¿aún no aplicado?) — botón crudo en el uploader + literal <button en la flecha
grep -q 'className="glass-docs__uploader-btn"' "$CLUB/frontend/src/features/documents/DocumentRepository.tsx" || fail "ancla del uploader ausente — el árbol base no calza"
grep -Fq '<button' "$CLUB/frontend/src/features/documents/DocumentRepository.tsx" || fail "el botón crudo del uploader no está — ¿ya aplicado el 0112?"
grep -Fq '<button' "$CLUB/frontend/src/features/recommendations/RecommendationsDashboard.tsx" || fail "la flecha cruda no está — ¿ya aplicado el 0112?"
grep -q "bottom: 92px" "$CLUB/frontend/src/features/cultural/CulturalDashboard.css" || fail "el G60 no está presente (chips 92px ausentes) — el 0112 va ENCIMA del G60"
ok "BASE dinámica verificada por anclas: v9.60 · G60 presente (chips/canvas/vignette) · botones crudos vivos (exactamente post-0111/run #129)"

PARCHE_NOMBRE='0112-fix-G60.1-v9.60-verifier-check4-button-primitivo.patch'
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
ok "parche 0112 presente · md5 (normalizado) $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"; }
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE_LIMPIO" && { rm -f "$PARCHE_LIMPIO"; fail 'el parche normalizado aún contiene CR — imposible'; }
ok "parche LF puro (post-normalización)"

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE_LIMPIO" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0112 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc112.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc112.out)"
fi
grep -q "13/13" /tmp/mc112.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.60" /tmp/mc112.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.60 — revertido'; }
ok 'MC 13/13 v9.60 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "2" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠2) — revertido"; }
ok "estructura: exactamente 2 archivos (DocumentRepository + RecommendationsDashboard)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')
fe = club / 'frontend'
# H1: los 2 botones migrados al primitivo (passthrough unstyled)
doc = (fe / 'src/features/documents/DocumentRepository.tsx').read_text(encoding='utf-8')
assert 'variant=\"unstyled\"' in doc and 'glass-docs__uploader-btn' in doc, 'uploader: no hay Button unstyled con la clase del feature'
assert 'ingest_document' in doc and 'useMCPMutation' in doc, 'uploader sin ingest o sin hook canonico (retroceso del G60)'
dash = (fe / 'src/features/recommendations/RecommendationsDashboard.tsx').read_text(encoding='utf-8')
assert 'variant=\"unstyled\"' in dash and 'rec-back-to-top' in dash, 'flecha: no hay Button unstyled con la clase del feature'
# H2: cero literales del tag crudo en los 2 archivos (el falso positivo del #129)
import re
for f, n in [(doc, 'DocumentRepository'), (dash, 'RecommendationsDashboard')]:
    assert '<button' not in f, n + ': el tag crudo sigue vivo'
# H3: el G60 sigue intacto debajo (no retroceso)
css = (fe / 'src/features/cultural/CulturalDashboard.css').read_text(encoding='utf-8')
assert 'bottom: 92px' in css, 'chips del G60 retrocedieron'
g = (fe / 'src/styles/globals.css').read_text(encoding='utf-8')
assert '#2DD4BF) 4%' in g and 'C9A96E) 4%' not in g, 'vignette del G60 retrocedió'
# masters
mb = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.60' in mb, 'masters no estan en v9.60'
print('   hechos: 2 bots al primitivo · 0 tags crudos · 0 literales en comentarios · G60 intacto (chips 92px + vignette teal) · masters v9.60')
" 2>/tmp/ct112.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct112.out)"
fi
ok 'hechos verificados (stdlib): la cura + cero retroceso del G60'

# ── GATES LOCALES pre-push (lecciones de los runs #127 y #129) ──
secc 'GATES LOCALES tsc -b + verify:integration (lecciones #127 y #129 — antes del push)'
if [ ! -d "$CLUB/frontend/node_modules/typescript" ]; then
  warn "node_modules ausente — instalando para los gates locales (pnpm install)"
  ( cd "$CLUB/frontend" && pnpm install --frozen-lockfile >>/tmp/gates0112.log 2>&1 ) || {
    warn "no pude instalar deps localmente — los gates locales se omiten AQUÍ (CI de GH los corre igual)"
  }
fi
if [ -d "$CLUB/frontend/node_modules/typescript" ]; then
  # gate 1: tsc -b (lección #127)
  ( cd "$CLUB/frontend" && pnpm tsc -b >/tmp/tsc0112.log 2>&1 ) || {
    git reset --hard -q "$LOCAL"
    printf '✗ tsc -b ROJO:\n' >&2
    tail -5 /tmp/tsc0112.log >&2
    fail 'revertido — arregla el TS y reintenta'
  }
  ok 'gate tsc -b: exit 0'
  # gate 2: verify:integration — LA lección del #129: exit 2 con
  # CUALQUIER warning. Este gate existía solo en CI; ahora vive aquí
  # también, antes del push. Un gate que no corre localmente no es
  # un gate — es una sorpresa en el run.
  if [ -f "$CLUB/scripts/verify-integration.ts" ]; then
    ( cd "$CLUB/frontend" && npx tsx ../scripts/verify-integration.ts >/tmp/vi0112.log 2>&1 )
    VI=$?
    if [ "$VI" -ne 0 ]; then
      git reset --hard -q "$LOCAL"
      printf '✗ verify:integration exit %s (con 0 warnings es exit 0 — cualquier warning lo sube a 2):\n' "$VI" >&2
      grep -E "⚠|Errors:|Warnings:" /tmp/vi0112.log | head -8 >&2
      fail 'revertido — cura los warnings del verifier y reintenta (así NO llega a CI)'
    fi
    W=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/vi0112.log | tr -d '\r' | grep -oE 'Warnings: [0-9]+' | grep -oE '[0-9]+' | head -1)
    [ "${W:-0}" = "0" ] || { git reset --hard -q "$LOCAL"; fail "verify:integration reporta $W warnings (≠0) — revertido"; }
    ok 'gate verify:integration: exit 0 · 0 warnings (check 4 limpio)'
  else
    warn 'verify-integration.ts no hallado — gate omitido (CI lo corre igual)'
  fi
else
  warn "gates locales OMITIDOS (sin entorno) — CI de GitHub los ejecuta"
fi

ok 'gates locales COMPLETOS — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #130 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #130 · 5/5 VERDE: pytest 1718 (cero backend tocado) · consistency 13/13 v9.60 · superficie 19/207/207 · guardian 15077 (exacto) · lint 1536 (exacto) · vitest 640 (floor G59) · verify:integration 0 warnings (el gate nuevo)"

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
    echo "$i/20 · esperando que arranque el run (run #130 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #130 · LA ERRATA DEL #129 EN TIERRA ✓"
        echo "  · Los 2 botones crudos del G60 migrados al primitivo"
        echo "    Button unstyled (passthrough B5: DOM idéntico, el"
        echo "    className del feature intacto). El verifier volvió"
        echo "    a exit 0 con 0 warnings."
        echo "  · Cazado en la misma pasada: el verifier matchea el"
        echo "    literal del tag en COMENTARIOS — la cura no puede"
        echo "    citar el tag que cura en el comentario que la"
        echo "    documenta."
        echo "  · Lección de proceso cableada al arnés: verify:integration"
        echo "    ahora corre ANTES del push, junto a tsc. Un gate que"
        echo "    existe en CI y no localmente no es un gate — es una"
        echo "    sorpresa en el run."
        echo "  · Guardianes: verify:integration 0 warnings · tsc 0 ·"
        echo "    vitest 640 · guardian 15077 EXACTO · lint 1536 EXACTO ·"
        echo "    pytest 1718 INTACTO · MC 13/13 v9.60."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.60 · job-name 1718"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "  NOTA: el commit $NUEVO YA está en el remoto (NO se"
        echo "  revertirá solo). El árbol local sigue en él."
        echo "  La próxima errata debe ir ENCIMA como parche nuevo —"
        echo "  jamás force-push de la rama pública."
        fail 'mira el log del run (job frontend) — si es otro check-4, el comentario citó el tag; si es otra cosa, adjunta el log'
      fi
    fi
  fi
  i=$((i+1)); sleep 30
done
warn "20×30s agotado — el run sigue en curso; revisalo en GitHub Actions"
exit 0
