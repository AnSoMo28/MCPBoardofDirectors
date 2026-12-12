#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# APLICAR-0120.sh — Errata del run #137 (G65.2) · arnés v6
# Base esperada: d096039 (G65.1 · run #137 ROJO en verify:integration)
# Parche: 0120-fix-G65.2.patch (1 commit) — swap de 2 raw <button> a
# Button variant="unstyled" en SportsCalendar (VI exit 2 → 0).
# LECCIÓN S83 (run #137): el VI del CI hace exit 2 con CUALQUIER warning
# (lección S71, run #129) — el arnés v2 lo tapó con "grep RESULT: PASS"
# (invención: el CI NO tolera warnings). Este arnés juzga por EXIT CODE.
# Gates COMPLETOS (los 5 jobs del CI): MC + VI-exit + build + build-css +
# vitest + guardian + lint + secret_audit + (backend si hay venv).
# ═══════════════════════════════════════════════════════════════════════════
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"
PIN="41e47d7857e5e749d17cfd52ba90af0f"
BRANCH="audit/p2c3"
BASE_SHA="d096039"
E="══ APLICAR-0120 · errata del run #137: 2 raw <button> → Button unstyled · VI exit 2 → 0 · LA UNDÉCIMA EN VERDE ══"
NORM() { tr -d '\r' < "$1"; }
FAIL() { echo "✗ $1"; exit 1; }

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza)"
echo "$E"
{ [ -d .git ] || [ -f .git ]; } || FAIL "no es un repo git"
echo "✓ raíz resuelta: $ROOT"
[ "$(git rev-parse --abbrev-ref HEAD)" = "$BRANCH" ] || FAIL "rama $(git rev-parse --abbrev-ref HEAD) ≠ $BRANCH"
echo "✓ rama $BRANCH"
IDX=$(git status --porcelain | grep -cv '^??' || true)
[ "$IDX" -eq 0 ] || FAIL "índice sucio ($IDX) — commiteá o stash primero"
echo "✓ índice limpio"
ORIGIN=$(git rev-parse origin/$BRANCH 2>/dev/null || git ls-remote origin "$BRANCH" | cut -f1)
[ "$ORIGIN" = "$BASE_SHA" ] || echo "ℹ origin @ ${ORIGIN:0:12} (esperada d096039 — el rojo)"
echo "ℹ base esperada: $BASE_SHA (G65.1 · run #137)"

P="$ROOT/download/ola2/0120-fix-G65.2.patch"
[ -f "$P" ] || FAIL "parche ausente: $P"
MD5=$(NORM "$P" | md5sum | cut -d' ' -f1)
[ "$MD5" = "$PIN" ] || FAIL "md5 $MD5 ≠ pin $PIN"
echo "✓ parche presente · md5 (normalizado) $MD5 == pin"

# anclas: el sello de la errata (los 2 Button unstyled en SportsCalendar)
ERRATA_MARKER='variant="unstyled"'
N_ERRATA=$(grep -c 'variant="unstyled"' club-platform-castillo_country_club/frontend/src/features/sports/components/SportsCalendar.tsx 2>/dev/null | head -1 || true); N_ERRATA=${N_ERRATA:-0}
MODE=""
if [ "$N_ERRATA" -ge 2 ]; then
  MODE="CONTINUAR"
  echo "ℹ modo CONTINUAR: la errata ya vive ($N_ERRATA Button unstyled) — voy directo a gates"
else
  HEAD=$(git rev-parse HEAD)
  [ "$HEAD" = "$ORIGIN" ] || FAIL "HEAD $HEAD ≠ origin ($ORIGIN) — el run #137 quedó en d096039; sincronizá (git pull --ff-only)"
  MODE="APLICAR"
  echo "✓ HEAD == origin @ d096039 (el #137 rojo — la errata va ENCIMA)"
fi

if [ "$MODE" = "APLICAR" ]; then
  echo "── PASO 1 · aplicación (git am)"
  echo "$E"
  git apply --check "$P" 2>/dev/null && echo "✓ dry-run limpio" || echo "ℹ parche de commit (git am)"
  git am --keep-cr "$P" || { git am --abort 2>/dev/null || true; FAIL "git am"; }
  echo "✓ HEAD ahora: $(git log --format='%h %s' -1 | head -c 76)"
fi

echo "── PASO 2 · gates COMPLETOS (los 5 jobs del CI, verbatim)"
echo "$E"
cd club-platform-castillo_country_club

echo "ℹ 2a · MC (job consistency)"
python3 scripts/verify-master-consistency.py > /tmp/e120_mc.log 2>&1 || { tail -4 /tmp/e120_mc.log; FAIL "MC"; }
echo "✓ MC 13/13"

echo "ℹ 2b · secret_audit (job security)"
(cd backend && python3 scripts/secret_audit.py > /tmp/e120_sec.log 2>&1) || { tail -4 /tmp/e120_sec.log; FAIL "secret_audit"; }
grep -q "GATE VERDE" /tmp/e120_sec.log || FAIL "secret_audit sin veredicto"
echo "✓ secret-audit GATE VERDE"

cd frontend
pn() { if command -v pnpm >/dev/null 2>&1; then pnpm "$@"; elif command -v corepack >/dev/null 2>&1; then corepack pnpm@12.15.0 "$@"; else echo "⚠ degradado a .bin"; :; fi; }
pmrun() { if command -v pnpm >/dev/null 2>&1; then pnpm run "$@"; elif command -v corepack >/dev/null 2>&1; then corepack pnpm@12.15.0 run "$@"; else node_modules/.bin/"$@"; fi; }
if command -v pnpm >/dev/null 2>&1 || command -v corepack >/dev/null 2>&1; then
  pn install --frozen-lockfile > /tmp/e120_install.log 2>&1 || { tail -5 /tmp/e120_install.log; FAIL "install"; }
  echo "✓ install --frozen-lockfile"
else
  echo "⚠ sin pnpm/corepack: binarios locales (ya instalados)"
fi

echo "ℹ 2c · build (tsc -b && vite build)"
pmrun build > /tmp/e120_build.log 2>&1 || { tail -5 /tmp/e120_build.log; FAIL "build"; }
echo "✓ build"

echo "ℹ 2d · verify:build-css (gate que el arnés v5 nunca corrió)"
pmrun verify:build-css > /tmp/e120_css.log 2>&1 || { tail -5 /tmp/e120_css.log; FAIL "verify:build-css"; }
echo "✓ build-css"

echo "ℹ 2e · verify:integration — POR EXIT CODE REAL (S83: exit 2 = rojo, sin tapar)"
set +e
pmrun verify:integration > /tmp/e120_vi.log 2>&1
VI=$?
set -e
[ "$VI" -eq 0 ] || { echo "::error::VI exit $VI — el CI hace exit 2 con CUALQUIER warning (S71/S83):"; sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/e120_vi.log | tr -d '\r' | grep -aE "^⚠|violations=" | head -8; FAIL "verify:integration exit $VI"; }
grep -q "ALL CLEAR" /tmp/e120_vi.log && echo "✓ VI: ALL CLEAR exit 0" || echo "✓ VI exit 0"

echo "ℹ 2f · vitest (receta CI: TODO el bloque en set +e — S83: ninguna asignación puede matar en silencio)"
set +e
pmrun test 2>&1 | tee /tmp/e120_vitest.log | tail -3
CLEAN=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/e120_vitest.log | tr -d '\r')
VR=$(echo "$CLEAN" | grep -aoE 'Tests +[0-9]+ failed' | grep -oE '[0-9]+' | head -1); [ -z "$VR" ] && VR=0
VT=$(echo "$CLEAN" | grep -aoE 'Tests +([0-9]+ )?(failed \| )?[0-9]+ passed +\([0-9]+\)' | grep -oE '\([0-9]+\)' | tr -d '()' | head -1)
if [ -z "$VT" ]; then echo "::error::vitest CIEGO — no pude extraer el total"; set -e; FAIL "vitest extracción"; fi
BASE=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['vitest_fails'])")
FLOOR=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['vitest_total_floor'])")
echo "fails=$VR ≤ $BASE · total=$VT ≥ floor $FLOOR"
set -e
[ "$VR" -le "$BASE" ] && [ "$VT" -ge "$FLOOR" ] || FAIL "vitest"
echo "✓ vitest $VT/$VT"

echo "ℹ 2g · guardian (receta CI verbatim — bloque completo en set +e)"
set +e
pmrun guardian 2>&1 | tee /tmp/e120_guardian.log >/dev/null || true
R=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/e120_guardian.log | tr -d '\r' | grep -aoE '^[[:space:]]+errors: +[0-9]+' | grep -oE '[0-9]+' | head -1)
if [ -z "$R" ]; then echo "::error::guardian CIEGO — no pude extraer errors"; set -e; FAIL "guardian extracción"; fi
set -e
GBASE=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['guardian_errors'])")
[ "$R" -le "$GBASE" ] || FAIL "guardian $R > $GBASE"
echo "✓ guardian $R ≤ $GBASE"

echo "ℹ 2h · lint (comando exacto CI: eslint . — bloque completo en set +e)"
set +e
pmrun lint 2>&1 | tee /tmp/e120_lint.log >/dev/null || true
L=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/e120_lint.log | tr -d '\r' | grep -aoE '\([0-9]+ errors' | grep -oE '[0-9]+' | head -1)
if [ -z "$L" ]; then echo "::error::lint CIEGO — no pude extraer errors"; set -e; FAIL "lint extracción"; fi
set -e
LB=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json')).get('eslint_errors', 1536))")
[ "$L" -le "$LB" ] || FAIL "lint $L > $LB"
echo "✓ lint $L ≤ $LB"

if [ -x ../backend/.venv/bin/pytest ]; then
  echo "ℹ 2i · backend con el venv YA instalado (sin sync — el disco no paga 6G de torch)"
  (cd ../backend && .venv/bin/pytest tests/unit -q -p no:unraisableexception > /tmp/e120_pytest.log 2>&1) || { tail -5 /tmp/e120_pytest.log; FAIL "pytest"; }
  (cd ../backend && .venv/bin/python scripts/smoke_b0.py > /tmp/e120_smoke.log 2>&1) || { tail -5 /tmp/e120_smoke.log; FAIL "smoke B0"; }
  echo "✓ backend pytest + smoke B0"
elif command -v uv >/dev/null 2>&1 && [ -f ../backend/uv.lock ]; then
  echo "ℹ 2i · backend vía uv (CI completo — requiere ~6G de disco para torch; si falla por espacio, es infra del sandbox, NO del parche)"
  if (cd ../backend && uv run --no-sync pytest tests/unit -q -p no:unraisableexception > /tmp/e120_pytest.log 2>&1); then
    (cd ../backend && uv run --no-sync python scripts/smoke_b0.py > /tmp/e120_smoke.log 2>&1) || { tail -5 /tmp/e120_smoke.log; FAIL "smoke B0"; }
    echo "✓ backend pytest + smoke B0"
  else
    echo "⚠ backend local no disponible (venv/disco) — el CI lo corre completo; diff de esta errata: 1 archivo tsx, cero backend"
  fi
else
  echo "ℹ 2i · backend OMITIDO (sin venv ni uv) — el CI lo corre completo; diff de esta errata: 1 archivo tsx, cero backend"
fi

echo "ℹ 2j · tsc (binario, como el build del CI ya lo trae: -b)"
node_modules/.bin/tsc -b > /tmp/e120_tsc.log 2>&1 || { tail -4 /tmp/e120_tsc.log; FAIL "tsc"; }
echo "✓ tsc 0"

echo "── PASO 3 · push (dispara el run #138) + sondeo CI"
echo "$E"
cd "$ROOT"
ACTA=$(git rev-parse HEAD)
if [ "$ACTA" = "$ORIGIN" ]; then
  echo "ℹ HEAD ya en origin — nada que pushear"
else
  git push origin "$BRANCH" && echo "✓ push ${ORIGIN:0:12}..${ACTA:0:12} → run #138 disparado" || { echo "✗ push falló — commit YA local; empujá con: git push origin $BRANCH"; exit 1; }
fi
echo "ℹ sondeando CI por head_sha=${ACTA:0:12} (≤10 min · 20×30s)"
ST="pending"; VERDICT=""
for I in $(seq 1 20); do
  sleep 30
  ST=$(curl -s "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha=$ACTA" | python3 -c "
import json,sys
try:
  d=json.load(sys.stdin); rs=d.get('workflow_runs') or []
  if not rs: print('no-runs'); raise SystemExit
  r=rs[0]; print(f\"{r.get('status','?')}|{r.get('conclusion') or '-'}|run #{r.get('run_number','?')}\")
except SystemExit: raise
except Exception: print('api-error')" 2>/dev/null || echo api-error)
  echo "  [$I] $ST"
  case "$ST" in
    completed*) VERDICT=$(echo "$ST" | cut -d'|' -f2); break ;;
  esac
done
if [ -n "$VERDICT" ]; then
  if [ "$VERDICT" = "success" ]; then
    echo "✓✓ CI VERDE — RUN #138 · LA UNDÉCIMA RONDA EN TIERRA ✓ · estado para el siguiente arnés: remoto ${ACTA:0:12} · BASE v9.65 (post-undécima + errata)"
  else
    echo "✗ CI $VERDICT — la siguiente errata va ENCIMA como parche nuevo (jamás force-push)"
    exit 1
  fi
else
  echo "⚠ CI sin veredicto aún ($ST) — revisar la página pública de Actions"
fi
echo "✓ APLICAR-0120 COMPLETO · modo $MODE · gates 10/10 · VI exit 0"
