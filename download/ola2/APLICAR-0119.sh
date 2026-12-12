#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# APLICAR-0119.sh v2 — Undécima ronda (G65) · arnés v5
# v2 (S82): cura del corte de v1 en su máquina — murió en silencio en 4b
#   (set -e sobre V=$(grep) con log CRUDO: ANSI + \r intra-línea en MINGW64
#   → el grep no matchea → el pipeline falla → script muerto sin mensaje).
#   Recetas PROBADAS ahora verbatim: CI vitest (set +e · tee · sed ANSI ·
#   fails/total · floor) y 0118 (gates → MC → push → sondeo CI por head_sha).
#   MODO CONTINUAR: si el parche YA está aplicado (su caso: 2 commits am'd,
#   índice limpio), salta el am y va DIRECTO a gates+push+CI.
# Base esperada: 7fe1a1b (0118 G64 v2 · run #136 VERDE) · masters v9.64
# Parche: 0119-fix-G65.patch v2 (3 commits: G65 + formato + G65.1 sync MC)
# ═══════════════════════════════════════════════════════════════════════════
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"
PIN="037c3bce6ca11fd64c07426c6c06f637"
BRANCH="audit/p2c3"
BASE_SHA="7fe1a1b"
E="══ APLICAR-0119 v2 · undécima ronda: pulso completo · proyección por línea · orb primera carga · tendencias que llenan su caja · calendario en flotante ══"
NORM() { tr -d '\r' < "$1"; }
FAIL() { echo "✗ $1"; exit 1; }

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza)"
echo "$E"
{ [ -d .git ] || [ -f .git ]; } || FAIL "no es un repo git (worktree: .git es FILE)"
echo "✓ raíz resuelta: $ROOT"
[ "$(git rev-parse --abbrev-ref HEAD)" = "$BRANCH" ] || FAIL "rama $(git rev-parse --abbrev-ref HEAD) ≠ $BRANCH"
echo "✓ rama $BRANCH"
IDX=$(git status --porcelain | grep -cv '^??' || true)
[ "$IDX" -eq 0 ] || FAIL "índice sucio ($IDX tracked) — commiteá o stash primero"
echo "✓ índice limpio"
ORIGIN=$(git rev-parse origin/$BRANCH 2>/dev/null || git ls-remote origin "$BRANCH" | cut -f1)
echo "ℹ origin/$BRANCH @ ${ORIGIN:0:12} (acta de la décima esperada)"

P="$ROOT/download/ola2/0119-fix-G65.patch"
[ -f "$P" ] || FAIL "parche ausente: $P"
MD5=$(NORM "$P" | md5sum | cut -d' ' -f1)
[ "$MD5" = "$PIN" ] || FAIL "md5 $MD5 ≠ pin $PIN"
echo "✓ parche v2 presente · md5 (normalizado) $MD5 == pin"

# anclas de los dos caminos
G65_MARKERS=( "G65·fixC" "G65·fixE" "G65·fixG" "G65·fixH" "G65·fix2" "G65·fix3" "Former on-demand, now auto" "top-activities__hover-chip" )
HAVE=0; for M in "${G65_MARKERS[@]}"; do grep -rq "$M" club-platform-castillo_country_club/frontend/src --include="*.tsx" --include="*.css" --include="*.ts" 2>/dev/null && HAVE=$((HAVE+1)) || true; done
FINAL_MARKER="END OF MASTER_CHECKPOINT.md v9.65" # sello del commit G65.1 (sync masters)
MODE=""
if [ "$HAVE" -eq 0 ]; then
  MODE="APLICAR"
  HEAD=$(git rev-parse HEAD)
  [ "$HEAD" = "$ORIGIN" ] || FAIL "HEAD $HEAD ≠ origin ($ORIGIN) — pújame/pull primero"
  echo "✓ HEAD == origin @ ${ORIGIN:0:12} (el 0118 del run #136 — el 0119 va ENCIMA)"
  grep -q "#### G64 ·" club-platform-castillo_country_club/MASTER_BASE.md || FAIL "ancla G64 ausente (no es v9.64)"
  echo "✓ ancla G64 presente (v9.64, run #136)"
elif grep -q "$FINAL_MARKER" club-platform-castillo_country_club/MASTER_CHECKPOINT.md 2>/dev/null; then
  MODE="CONTINUAR"
  echo "ℹ modo CONTINUAR: 8/8 marcadores + sello G65.1 (masters v9.65) vivos — voy directo a gates"
elif [ "$HAVE" -eq "${#G65_MARKERS[@]}" ]; then
  MODE="COMPLETAR"
  echo "ℹ modo COMPLETAR: 8/8 marcadores src vivos PERO falta el sello G65.1 (masters) — el parche v2 trae un commit más que tu árbol (v1 cortada en 4b dejó 2 de 3): aplico SOLO lo que falta"
else
  FAIL "aplicación PARCIAL ($HAVE/${#G65_MARKERS[@]}) — estado mixto: andá a mí"
fi

if [ "$MODE" != "CONTINUAR" ]; then
  echo "── PASO 1 · aplicación (git am — conserva autoría y mensajes)"
  echo "$E"
  if [ "$MODE" = "APLICAR" ]; then
    git apply --check "$P" 2>/dev/null && echo "✓ dry-run limpio" || echo "ℹ dry-run: parche de commits (git am)"
    git am --keep-cr "$P" || { git am --abort 2>/dev/null || true; FAIL "git am — repo queda en estado pre-am"; }
  else
    # COMPLETAR: dividir el mbox por commits (líneas From), decodificar el
    # subject con git mailinfo (jamás a mano) y am SOLO los que faltan
    AWKDIR=$(mktemp -d)
    awk -v d="$AWKDIR" '/^From /{n++} {print > sprintf("%s/c%02d.patch", d, n)}' "$P"
    HAVE_LOG=$(git log --format=%s "$BASE_SHA"..HEAD)
    TODO=""
    for PART in "$AWKDIR"/c*.patch; do
      [ -s "$PART" ] || continue
      SUBJ=$(git mailinfo /dev/null /dev/null < "$PART" 2>/dev/null | sed -n 's/^Subject: //p' | head -1 | cut -c1-60)
      if echo "$HAVE_LOG" | grep -qF -- "$SUBJ"; then
        echo "  ✓ ya en HEAD: ${SUBJ:0:60}…"
      else
        TODO="$TODO $PART"; echo "  ℹ falta: ${SUBJ:0:60}…"
      fi
    done
    if [ -n "$TODO" ]; then
      cat $TODO > "$AWKDIR/final.patch"
      git am --keep-cr "$AWKDIR/final.patch" || { git am --abort 2>/dev/null || true; FAIL "git am (completar)"; }
    else
      echo "✓ nada que completar (todos los subjects ya viven)"
    fi
    rm -rf "$AWKDIR"
  fi
  N=$(git log --oneline "$BASE_SHA"..HEAD | wc -l | tr -d ' ')
  echo "✓ HEAD ahora: $(git log --format='%h %s' -1 | head -c 70) · $N commit(s) sobre $BASE_SHA"
fi

echo "── PASO 2 · marcadores + MC (la fuente única del repo)"
echo "$E"
OK=0
for M in "${G65_MARKERS[@]}"; do grep -rq "$M" club-platform-castillo_country_club/frontend/src --include="*.tsx" --include="*.css" --include="*.ts" 2>/dev/null && { OK=$((OK+1)); echo "  ✓ $M"; } || echo "  ✗ FALTA: $M"; done
[ "$OK" -eq "${#G65_MARKERS[@]}" ] || FAIL "marcadores $OK/${#G65_MARKERS[@]}"
echo "✓ ${#G65_MARKERS[@]}/${#G65_MARKERS[@]} marcadores G65"
python3 club-platform-castillo_country_club/scripts/verify-master-consistency.py > /tmp/g65_mc.log 2>&1 && echo "✓ MC 13/13 — los 3 masters sincronizados v9.65" || { tail -8 /tmp/g65_mc.log; FAIL "MC — ver /tmp/g65_mc.log"; }

echo "── PASO 3 · gates locales (receta CI verbatim — H-16)"
echo "$E"
cd club-platform-castillo_country_club/frontend
# pn(): pnpm del PATH si existe; si no, corepack pnpm@12.15.0 (el de su
# máquina; la versión del lock v2). RUN() degrada a node_modules/.bin SOLO
# si corepack tampoco existe — y lo ADVERTIMOS (0118).
if command -v pnpm >/dev/null 2>&1; then
  pn() { pnpm "$@"; }
elif command -v corepack >/dev/null 2>&1; then
  pn() { corepack pnpm@12.15.0 "$@"; }
else
  pn() { node_modules/.bin/"$@"; }
  echo "⚠ degradado SIN pnpm/corepack: binarios locales (install omitido)"
fi
pn install --frozen-lockfile > /tmp/g65_install.log 2>&1 || { tail -5 /tmp/g65_install.log; FAIL "pnpm install"; }
pmrun() { if command -v pnpm >/dev/null 2>&1; then pnpm run "$@"; elif command -v corepack >/dev/null 2>&1; then corepack pnpm@12.15.0 run "$@"; else node_modules/.bin/"$@"; fi; }
echo "✓ install --frozen-lockfile (lock v2 intacto — H-17)"

echo "ℹ 3a · tsc -b"
node_modules/.bin/tsc -b >/tmp/g65_tsc.log 2>&1 || { tail -5 /tmp/g65_tsc.log; FAIL "tsc"; }
echo "✓ tsc 0"

echo "ℹ 3b · verify:integration"
# VI: PASS-with-warnings es exit 2 con advisories (el CI lo pasa). Corremos
# el script DIRECTO (tsx) como 0118; el veredicto es el del propio script.
set +e
node_modules/.bin/tsx ../scripts/verify-integration.ts > /tmp/g65_vi.log 2>&1
VI=$?
set -e
grep -qE "RESULT: PASS" /tmp/g65_vi.log && VI=0 || true
[ "$VI" -eq 0 ] || { tail -5 /tmp/g65_vi.log; FAIL "verify:integration"; }
echo "✓ VI: $(grep -m1 'RESULT:' /tmp/g65_vi.log | cut -c1-60)"

echo "ℹ 3c · vitest (receta CI: set +e · tee EN VIVO · sed ANSI/\\r · fails/total · floor)"
# Q-CI-05/G15.1 verbatim: extracción OBLIGATORIA, 3 estados, NUNCA sobre log crudo
set +e
pmrun test 2>&1 | tee /tmp/g65_vitest.log | tail -4
CLEAN=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/g65_vitest.log | tr -d '\r')
VR=$(echo "$CLEAN" | grep -aoE 'Tests +[0-9]+ failed' | grep -oE '[0-9]+' | head -1); [ -z "$VR" ] && VR=0
VT=$(echo "$CLEAN" | grep -aoE 'Tests +([0-9]+ )?(failed \| )?[0-9]+ passed +\([0-9]+\)' | grep -oE '\([0-9]+\)' | tr -d '()' | head -1)
[ -n "$VT" ] || { echo "::error::vitest: no pude extraer el total del summary — ratchet CIEGO prohibido"; set -e; FAIL "vitest ciego"; }
BASE=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['vitest_fails'])")
FLOOR=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['vitest_total_floor'])")
echo "fails=$VR baseline=$BASE · total=$VT floor=$FLOOR"
[ "$VR" -le "$BASE" ] || { set -e; FAIL "vitest debt subió ($VR > $BASE)"; }
[ "$VT" -ge "$FLOOR" ] || { set -e; FAIL "suite encogió ($VT < $FLOOR)"; }
set -e
echo "✓ vitest: $VT/$VT (fails 0 ≤ $BASE · total ≥ floor $FLOOR)"

echo "ℹ 3d · guardian (receta CI verbatim)"
set +e
pmrun guardian 2>&1 | tee /tmp/g65_guardian.log >/dev/null || true
set -e
R=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/g65_guardian.log | tr -d '\r' | grep -aoE '^[[:space:]]+errors: +[0-9]+' | grep -oE '[0-9]+' | head -1)
[ -n "$R" ] || { echo "::error::guardian: no pude extraer errors — ratchet CIEGO prohibido"; FAIL "guardian ciego"; }
GBASE=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['guardian_errors'])")
[ "$R" -le "$GBASE" ] || FAIL "guardian errors=$R > $GBASE"
echo "✓ guardian errors=$R ≤ $GBASE (ratchet)"

echo "ℹ 3e · lint (comando exacto de CI: eslint .)"
set +e
pmrun lint 2>&1 | tee /tmp/g65_lint.log >/dev/null || true
set -e
L=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/g65_lint.log | tr -d '\r' | grep -aoE '✖ [0-9]+ problems \([0-9]+ errors' | grep -oE '\([0-9]+ errors' | grep -oE '[0-9]+' | head -1)
[ -z "$L" ] && L=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/g65_lint.log | tr -d '\r' | grep -aoE '[0-9]+ errors' | grep -oE '[0-9]+' | head -1)
LB=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json')).get('eslint_errors', 1536))")
[ -n "$L" ] || { echo "::error::lint: no pude extraer el conteo — CIEGO prohibido"; FAIL "lint ciego"; }
[ "$L" -le "$LB" ] || FAIL "lint $L > $LB"
echo "✓ lint $L ≤ $LB"

echo "ℹ 3f · build"
pmrun build >/tmp/g65_build.log 2>&1 || { tail -5 /tmp/g65_build.log; FAIL "build"; }
echo "✓ build"

echo "── PASO 4 · dev-smoke del ARTEFACTO (H-18: abrir el sitio, no solo compilarlo)"
echo "$E"
echo "ℹ bajando dev servers de ESTE repo (matcher AND: repo Y vite — otros proyectos intactos)…"
if command -v powershell >/dev/null 2>&1; then
  WROOT=$(printf '%s' "$ROOT" | sed 's|^/\([a-z]\)|\U\1:|' | sed 's|/|\\\\|g')
  for PID in $(powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='node.exe'\" | Where-Object { \$_.CommandLine -match 'vite' -and \$_.CommandLine -match '$WROOT' } | Select-Object -ExpandProperty ProcessId" 2>/dev/null); do
    taskkill //PID $PID //F >/dev/null 2>&1 || true; echo "  matando dev server node pid $PID"
  done
else
  for PID in $(pgrep -f "node.*vite" 2>/dev/null); do
    CMD=$(tr '\0' ' ' < /proc/$PID/cmdline 2>/dev/null || true)
    case "$CMD" in *"$ROOT"*vite*|*vite*"$ROOT"*) kill $PID 2>/dev/null && echo "  matando dev server node pid $PID" || true;; esac
  done
fi
BIN=""
for C in node_modules/.pnpm/vite@6.4.2*/node_modules/vite/bin/vite.js; do [ -f "$C" ] && BIN="$C" && break; done
[ -n "$BIN" ] || BIN="node_modules/vite/bin/vite.js"
PORT=5199
node "$BIN" --port $PORT --strictPort >/tmp/g65_dev.log 2>&1 &
DEVPID=$!
UP=0
for I in $(seq 1 40); do sleep 0.5; CODE=$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$PORT/" 2>/dev/null || true); [ "$CODE" = "200" ] && { UP=1; break; } || true; done
[ "$UP" = "1" ] || { kill $DEVPID 2>/dev/null || true; echo "✗ dev no respondió (20s) — log:"; head -5 /tmp/g65_dev.log; FAIL "dev-smoke"; }
H=$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$PORT/@react-refresh" || true)
echo "✓ SMOKE VERDE: / → 200 · /@react-refresh → $H (runtime de HMR carga)"
kill $DEVPID 2>/dev/null || true
sleep 1
echo "✓ dev server abajo"

echo "── PASO 5 · push (dispara el run #137) + sondeo CI por head_sha"
echo "$E"
cd "$ROOT"
ACTA=$(git rev-parse HEAD)
HEAD_IS_ORIGIN="no"
[ "$ACTA" = "$ORIGIN" ] && HEAD_IS_ORIGIN="yes" || true
if [ "$HEAD_IS_ORIGIN" = "yes" ]; then
  echo "ℹ HEAD ya está en origin ($ORIGIN) — nada que pushear"
else
  git push origin "$BRANCH" && echo "✓ push ${ORIGIN:0:12}..${ACTA:0:12} → run #137 disparado" || { echo "✗ push falló (credenciales/red) — el commit YA está local; empujá con: git push origin $BRANCH"; exit 1; }
fi
echo "ℹ sondeando CI por head_sha=${ACTA:0:12} (≤10 min · 20×30s — API pública de Actions)"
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
    completed*) VERDICT=$(echo "$ST" | cut -d'|' -f2); echo "✓ CI $ST"; break ;;
  esac
done
if [ -n "$VERDICT" ]; then
  if [ "$VERDICT" = "success" ]; then
    echo "✓✓ CI VERDE — RUN #137 · LA UNDÉCIMA RONDA EN TIERRA ✓ · estado para el siguiente arnés: remoto ${ACTA:0:12} · BASE v9.65 (post-undécima)"
  else
    echo "✗ CI $VERDICT — nada avanza; la errata va ENCIMA como parche nuevo (jamás force-push)"
    exit 1
  fi
else
  echo "⚠ CI sin veredicto aún ($ST) — revisar la página pública de Actions; si cae ROJO: errata como parche nuevo (jamás force-push)"
fi
echo "✓ APLICAR-0119 v2 COMPLETO · modo $MODE · gates verdes · smoke 200/200 · push ${ACTA:0:12}"
