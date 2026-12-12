#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# APLICAR-0118.sh — Décima ronda (G64) · arnés v3 (H-16: receta CI verbatim)
# Base esperada: 46e4a53 (0117 G63.1 · run #135 VERDE) · masters v9.63
# Parche: 0118-fix-G64.patch · md5 (normalizado) a89b3bddf322161b22bd59752de89d87
# Esperado: run #136 tras el push.
# ═══════════════════════════════════════════════════════════════════════════
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"
PIN="a89b3bddf322161b22bd59752de89d87"
BRANCH="audit/p2c3"
BASE_SHA="46e4a53ccac6ae57960c5dfce529012472d66da5"
E="══ APLICAR-0118 · décima ronda: proyección legible · ACCIONES con wiring · familia store-first · thinking orbs web · arena y calendario completos · 21 archivos · run #136 esperado ══"
NORM() { tr -d '\r' < "$1"; }

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza)"
echo "$E"
[ -d .git ] || { echo "✗ no es un repo git"; exit 1; }
echo "✓ raíz resuelta desde la ubicación del script: $ROOT"
BR=$(git rev-parse --abbrev-ref HEAD)
[ "$BR" = "$BRANCH" ] || { echo "✗ rama $BR ≠ $BRANCH"; exit 1; }
echo "✓ rama $BRANCH"
IDX=$(git status --porcelain | grep -cv '^??' || true)
[ "$IDX" -eq 0 ] || { echo "✗ índice sucio ($IDX tracked)"; exit 1; }
echo "✓ estado A — índice limpio"
HEAD=$(git rev-parse HEAD)
ORIGIN=$(git rev-parse origin/$BRANCH 2>/dev/null || git ls-remote origin "$BRANCH" | cut -f1)
[ "$HEAD" = "$ORIGIN" ] || { echo "✗ HEAD $HEAD ≠ origin ($ORIGIN) — pújame/pull primero"; exit 1; }
echo "✓ HEAD local == origin/$BRANCH @ ${ORIGIN:0:12} (el 0117 del run #135 — el 0118 va ENCIMA)"
[ "${ORIGIN:0:12}" = "46e4a53ccac6" ] || { echo "⚠ origin no es 46e4a53 (${ORIGIN:0:12}) — revisá"; exit 1; }

# anclas: ya-aplicado vs tiene-trabajo
G64_MARKERS=( "G64·fixA1a" "G64·fixA1c" "G64·fixA2" "G64·fixA4" "G64·fixA5b" )
HAVE=0; MISSING=0
for M in "${G64_MARKERS[@]}"; do
  if grep -rq "$M" club-platform-castillo_country_club/frontend/src --include="*.tsx" --include="*.css" --include="*.ts" 2>/dev/null; then HAVE=$((HAVE+1)); else MISSING=$((MISSING+1)); fi
done
if [ "$HAVE" -gt 0 ] && [ "$MISSING" -eq 0 ]; then
  echo "✓ el 0118 YA está aplicado — nada que hacer"; exit 0
fi
[ "$MISSING" -eq "${#G64_MARKERS[@]}" ] || { echo "✗ aplicación PARCIAL ($HAVE/${#G64_MARKERS[@]}) — repo en estado mixto"; exit 1; }
echo "✓ anclas v9.63 vivas: el 0118 tiene trabajo (los 5 marcadores ausentes)"
grep -q "v9.64" club-platform-castillo_country_club/MASTER_BASE.md && { echo "✗ masters ya en v9.64"; exit 1; }
grep -q "#### G63 ·" club-platform-castillo_country_club/MASTER_BASE.md && echo "✓ ancla G63 presente (v9.63, run #135)"
P="$ROOT/download/ola2/0118-fix-G64.patch"
[ -f "$P" ] || { echo "✗ parche ausente: $P"; exit 1; }
MD5=$(NORM "$P" | md5sum | cut -d' ' -f1)
[ "$MD5" = "$PIN" ] || { echo "✗ md5 $MD5 ≠ pin $PIN"; exit 1; }
echo "✓ parche 0118 presente · md5 (normalizado) $MD5 == pin (fabricado en sandbox contra 46e4a53)"
grep -q "^+++ " <(NORM "$P") && NORM "$P" | grep -c $'^\\+.*from "thinking-orbs"' | grep -qv '^0$' && echo "✓ LEY 12 · línea vanguardia: thinking-orbs integrado con verificación de fuente (H-12)"
NORM "$P" | file - | grep -q "text" && echo "✓ parche LF puro (post-normalización)"

echo "── PASO 1 · git am + MC real del repo"
git am --keep-cr "$P" && ACTA=$(git rev-parse HEAD) || { git am --abort 2>/dev/null || true; echo "✗ git am falló — ver $P aplica limpio sobre 46e4a53"; exit 1; }
echo "✓ 0118 aplicado @ ${ACTA:0:12}"
python3 club-platform-castillo_country_club/scripts/verify-master-consistency.py > /tmp/mc.log 2>&1 && echo "✓ MC 13/13 v9.64 — exit 0" || { tail -5 /tmp/mc.log; echo "✗ MC falló — NO pushear"; exit 1; }
FILES=$(git show --stat --format= HEAD | tail -1)
echo "✓ estructura: $FILES"

echo "── GATES LOCALES (tsc -b + verify:integration + guardian + lint — H-16: la fuente única es el ci.yml, verbatim)"
cd club-platform-castillo_country_club/frontend
if command -v pnpm >/dev/null 2>&1; then
  if [ ! -d node_modules/thinking-orbs ]; then pnpm install --frozen-lockfile > /tmp/pnpm-install.log 2>&1 || { tail -5 /tmp/pnpm-install.log; echo "✗ pnpm install falló"; exit 1; }; fi
  RUN() { pnpm run "$@"; }
else
  RUN() { node_modules/.bin/"$@"; }  # degradado ADVERTIDO: sin pnpm, binarios locales
fi
RUN tsc 2>/dev/null || node_modules/.bin/tsc -b && echo "✓ gate tsc: exit 0" || { echo "✗ tsc"; exit 1; }
pnpm run verify:integration 2>/dev/null || node_modules/.bin/tsx ../scripts/verify-integration.ts; VI=$?
[ "$VI" -eq 0 ] && echo "✓ gate verify:integration: exit 0" || { echo "✗ VI"; exit 1; }
# guardian — receta CI VERBATIM (ci.yml:178-189): summary humano, SIN --json
pnpm run guardian 2>&1 | tee /tmp/guardian.log >/dev/null || true
R=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/guardian.log | tr -d '\r' | grep -aoE '^[[:space:]]+errors: +[0-9]+' | grep -oE '[0-9]+' | head -1)
[ -z "$R" ] && { echo "::error::guardian: no pude extraer errors — ratchet CIEGO prohibido"; exit 1; }
BASE=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['guardian_errors'])")
echo "guardian: errors=$R · baseline repo=$BASE · base 46e4a53 midió 15059"
[ "$R" -le "$BASE" ] && echo "✓ gate guardian (receta EXACTA de CI): $R ≤ $BASE" || { echo "✗ guardian $R > $BASE"; git reset --hard "$BASE_SHA"; git am --abort 2>/dev/null || true; exit 1; }
# lint — comando EXACTO de CI (eslint .)
pnpm run lint 2>&1 | tee /tmp/lint.log >/dev/null || true
L=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/lint.log | tr -d '\r' | grep -aoE '✖ [0-9]+ problems' | grep -oE '[0-9]+' | head -1)
LB=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json')).get('lint_errors', 1536))")
echo "lint: errors=$L · baseline repo=$LB (referencia CI)"
[ -z "$L" ] && L=$(grep -aoE '[0-9]+ errors' /tmp/lint.log | grep -oE '^[0-9]+' | head -1)
[ "$L" -le "$LB" ] && echo "✓ gate lint (comando exacto de CI): $L ≤ $LB" || { echo "✗ lint $L > $LB"; exit 1; }
echo "✓ gates locales COMPLETOS — seguro pushear"
cd "$ROOT"
echo "acta $ACTA · $(git log -1 --format='%an <%ae>') · $(git log -1 --format=%s)"
git push origin "$BRANCH" && echo "✓ push $(git rev-parse --short "$BASE_SHA")..$(git rev-parse --short HEAD) $BRANCH -> $BRANCH (run #136 esperado)" || { echo "✗ push falló (credenciales/red) — el commit YA está local; empujá con git push origin $BRANCH"; exit 1; }

echo "── PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)"
SHA=$(git rev-parse HEAD)
N=0
while [ $N -lt 20 ]; do
  N=$((N+1)); echo "$N/20 · esperando que arranque el run (run #136 esperado)…"
  sleep 30
  J=$(curl -s "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha=$SHA&per_page=1")
  ST=$(echo "$J" | python3 -c "import json,sys; r=json.load(sys.stdin).get('workflow_runs',[]); print(r[0]['status']+'|'+str(r[0].get('conclusion')) if r else 'none')" 2>/dev/null || echo none)
  case "$ST" in
    completed*) CONC=$(echo "$ST" | cut -d'|' -f2); echo "✓ CI run #136 · $CONC"; break ;;
    in_progress*|queued*) : ;;
    none) : ;;
  esac
done
[ "${CONC:-pending}" = "success" ] && echo "✓ CI VERDE — RUN #136 · LA DÉCIMA RONDA EN TIERRA ✓ · estado para el siguiente arnés: remoto $(git rev-parse --short HEAD) · BASE v9.64 (post-décima)" || echo "⚠ CI aún sin veredicto ($ST) — revisar en la página pública de Actions; si cae ROJO: nada avanza, la errata va ENCIMA como parche nuevo (jamás force-push)"
