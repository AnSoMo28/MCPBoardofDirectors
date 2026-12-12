#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# CI-LOCAL.sh — EL SEGURO CONTRA EL PATRÓN DE LOS RUNS #110/#111
#
# Corre TODOS los gates del job frontend de ci.yml EN ORDEN, con los
# MISMSOS umbrales del ratchet, ANTES de componer o pushear un parche.
# La lección de los dos rojos seguidos: validar «algunos» gates no es
# validar el pipeline — el #110 murió en VI (gate 3), el #111 en
# guardian (gate 5) con lint (gate 6) SKIPPED. Cada rojo destapaba la
# capa siguiente de deuda nunca medida.
#
# USO (desde la raíz del repo, o desde cualquier subdir del club):
#   bash download/ola2/CI-LOCAL.sh          # gates 1-6 + MC
#   bash download/ola2/CI-LOCAL.sh --quick  # solo guardian+lint+VI (sin build/vitest)
#
# Requisitos: pnpm install --frozen-lockfile ya corrido en frontend/.
# El baseline se lee del repo (backend/docs/evidence/ci-baseline.json).
# ════════════════════════════════════════════════════════════════════════
set -u

CLUB='club-platform-castillo_country_club'
QUICK=0
[ "${1:-}" = "--quick" ] && QUICK=1

fail()  { printf '\n✗✗✗ %s\n' "$1" >&2; printf '✗✗✗ CI-LOCAL ROJO — NO componer ni pushear el parche hasta que esto esté VERDE\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
gate()  { printf '\n── GATE %s · %s\n' "$1" "$2"; }

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P) || fail 'ubicación del script'
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null) || fail "no vivo en un repo git ($SCRIPT_DIR)"
cd -- "$REPO_ROOT" || fail "no pude entrar a $REPO_ROOT"

FE="$CLUB/frontend"
[ -d "$FE/node_modules" ] || fail "node_modules ausente — corre: cd $FE && pnpm install --frozen-lockfile"
BASE_JSON="$CLUB/backend/docs/evidence/ci-baseline.json"
[ -f "$BASE_JSON" ] || fail "baseline ausente: $BASE_JSON"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

# cifras del ratchet (las MISMAS que ci.yml lee)
GUARDIAN_BASE=$("$PY" -c "import json;print(json.load(open('$BASE_JSON'))['guardian_errors'])")
LINT_BASE=$("$PY" -c "import json;print(json.load(open('$BASE_JSON'))['eslint_errors'])")
VITEST_FLOOR=$("$PY" -c "import json;print(json.load(open('$BASE_JSON'))['vitest_total_floor'])")
printf '══ CI-LOCAL · ratchets: guardian ≤ %s · lint ≤ %s · vitest ≥ %s ══\n' "$GUARDIAN_BASE" "$LINT_BASE" "$VITEST_FLOOR"

cd "$FE" || fail "no encuentro $FE"

# ── GATE 1 · build (tsc -b && vite build) ───────────────────────────
if [ "$QUICK" -eq 0 ]; then
  gate 1 "build (tsc -b && vite build)"
  pnpm run build >/tmp/cil_build.log 2>&1 || { tail -15 /tmp/cil_build.log; fail 'build ROJO — revisa /tmp/cil_build.log'; }
  ok "build VERDE ($(grep -aoE 'built in [0-9.]+s' /tmp/cil_build.log | tail -1))"

# ── GATE 2 · verify-build-css ───────────────────────────────────────
  gate 2 "verify-build-css (sonda post-build)"
  pnpm run verify:build-css >/tmp/cil_css.log 2>&1 || { tail -5 /tmp/cil_css.log; fail 'verify-build-css ROJO'; }
  ok "css PASS ($(tail -1 /tmp/cil_css.log | cut -c1-60)…)"
fi

# ── GATE 3 · verify-integration (8 checks · exit 0 obligatorio) ─────
gate 3 "verify-integration (ALL CLEAR — exit 0, cero warnings)"
pnpm run verify:integration >/tmp/cil_vi.log 2>&1
VI_RC=$?
grep -aE "RESULT:" /tmp/cil_vi.log
[ "$VI_RC" -eq 0 ] || { grep -aE "⚠|Warnings:" /tmp/cil_vi.log | head -8; fail "verify-integration exit $VI_RC (el CI lo trata como rojo: 1 warning = exit 2)"; }
ok "VI ALL CLEAR"

# ── GATE 4 · vitest (fails=0 · total ≥ floor) ───────────────────────
if [ "$QUICK" -eq 0 ]; then
  gate 4 "vitest (0 fails · total ≥ $VITEST_FLOOR)"
  pnpm run test >/tmp/cil_vitest.log 2>&1
  CLEAN=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/cil_vitest.log | tr -d '\r')
  R=$(printf '%s' "$CLEAN" | grep -aoE 'Tests +[0-9]+ failed' | grep -oE '[0-9]+' | head -1); [ -z "$R" ] && R=0
  T=$(printf '%s' "$CLEAN" | grep -aoE 'Tests +([0-9]+ )?(failed \| )?[0-9]+ passed +\([0-9]+\)' | grep -oE '\([0-9]+\)' | tr -d '()' | head -1)
  [ -z "$T" ] && { tail -5 /tmp/cil_vitest.log; fail 'vitest: no pude extraer el total del summary'; }
  [ "$R" -eq 0 ] || fail "vitest: $R fails"
  [ "$T" -ge "$VITEST_FLOOR" ] || fail "vitest: total $T < floor $VITEST_FLOOR (la suite encogió)"
  ok "vitest $T/$T (floor $VITEST_FLOOR)"
fi

# ── GATE 5 · guardian (errors ≤ baseline) ───────────────────────────
gate 5 "guardian (errors ≤ $GUARDIAN_BASE)"
pnpm run guardian >/tmp/cil_guardian.log 2>&1
G=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/cil_guardian.log | tr -d '\r' | grep -aoE '^[[:space:]]+errors: +[0-9]+' | grep -oE '[0-9]+' | head -1)
[ -z "$G" ] && { tail -8 /tmp/cil_guardian.log; fail 'guardian: no pude extraer errors del summary'; }
SCORE=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/cil_guardian.log | grep -aoE 'score: +[0-9.]+ ?/ ?10' | head -1)
[ "$G" -le "$GUARDIAN_BASE" ] || fail "guardian debt subió ($G > $GUARDIAN_BASE) — el CI lo rechaza (así murió el #111)"
ok "guardian $G ≤ $GUARDIAN_BASE · $SCORE (score < threshold es deuda CONOCIDA §15, no gate)"

# ── GATE 6 · lint (errors ≤ baseline) ───────────────────────────────
gate 6 "lint (errors ≤ $LINT_BASE)"
set +e
pnpm run lint >/tmp/cil_lint.log 2>&1
set -e
L=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/cil_lint.log | tr -d '\r' | grep -aoE '\([0-9]+ errors' | grep -oE '[0-9]+' | head -1)
[ -z "$L" ] && { tail -5 /tmp/cil_lint.log; fail 'lint: no pude extraer errors del summary'; }
[ "$L" -le "$LINT_BASE" ] || fail "lint debt subió ($L > $LINT_BASE) — el gate que quedó SKIPPED en el #111"
ok "lint $L ≤ $LINT_BASE"

# ── MC (job consistency del CI) ─────────────────────────────────────
gate MC "verify-master-consistency (13/13)"
cd .. || fail
"$PY" scripts/verify-master-consistency.py >/tmp/cil_mc.log 2>&1 || { tail -8 /tmp/cil_mc.log; fail 'MC ROJO'; }
N=$(grep -c "✓" /tmp/cil_mc.log)
ok "MC $N/13 exit 0"

printf '\n══════════════════════════════════════════════════\n'
printf '✓ CI-LOCAL COMPLETO — todos los gates del job frontend VERDES\n'
printf '  seguro para componer y pushear el parche\n'
printf '══════════════════════════════════════════════════\n'
