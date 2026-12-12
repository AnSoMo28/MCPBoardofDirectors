#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# REPARAR-0118.sh — Errata del 0118 v1 → v2 · G64 décima ronda
# ═══════════════════════════════════════════════════════════════════════════
# QUÉ PASÓ (errata, diagnósticada en sandbox):
#   El 0118 v1 tenía un pnpm-lock.yaml editado A MANO: la entrada
#   thinking-orbs@0.3.2 quedó solo como snapshot sin su gemela en
#   packages: → "Lockfile has a snapshot entry with no matching metadata
#   entry" y pnpm install abortó. Mi error de fabricación, no del repo.
# LA CURA (no otro parche a mano):
#   El lock se REGENERÓ con el pnpm real (corepack pnpm@9 → 9.15.9, la
#   misma línea que CI instala) con --lockfile-only: thinking-orbs ahora
#   vive en importers + packages(sha512-QZFeBa…) + snapshots, formato
#   9.15.9 íntegro. El resto del diff del lock es SOLO formato (sufijos
#   supports-color y campos libc que 9.15.9 ya no escribe) — cero cambio
#   de versiones de paquetes.
# ADEMÁS (segunda errata menor cazada por los gates en sandbox):
#   lint +1 (react-refresh en ThinkingOrbInline por export de constante)
#   → ya no se exporta. lint 1536 = baseline 1536.
# GATES medidos en sandbox contra este parche (todos VERDES):
#   frozen-lockfile ✓ · build tsc+vite ✓ · verify:build-css ✓ ·
#   verify:integration ✓ · vitest 640/640 ✓ · guardian 15061≤15077 ✓ ·
#   lint 1536=baseline ✓ · MC 13/13 v9.64 ✓
# ═══════════════════════════════════════════════════════════════════════════
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"
PIN_V2="b5757704e534b878969e82f9929dc4d4"   # md5 normalizado del 0118 v2
BASE_SHA="46e4a53ccac6ae57960c5dfce529012472d66da5"
BAD_SHA="c6e26ca2e3c4a19a2b28d0f4e0c1b9c0f3a4b5c6"  # se detecta por mensaje, no por sha
BRANCH="audit/p2c3"
E="══ REPARAR-0118 · errata v1→v2 · lock regenerado con pnpm 9.15.9 (jamás a mano) · run #136 esperado ══"
NORM() { tr -d '\r' < "$1"; }

echo "── PASO 0 · preflight (solo lectura)"
echo "$E"
[ -d .git ] || { echo "✗ no es un repo git"; exit 1; }
BR=$(git rev-parse --abbrev-ref HEAD)
[ "$BR" = "$BRANCH" ] || { echo "✗ rama $BR ≠ $BRANCH"; exit 1; }
IDX=$(git status --porcelain | grep -cv '^??' || true)
[ "$IDX" -eq 0 ] || { echo "✗ índice sucio ($IDX tracked) — hacé commit/stash primero"; exit 1; }
ORIGIN=$(git rev-parse origin/$BRANCH 2>/dev/null || git ls-remote origin "$BRANCH" | cut -f1)
[ "${ORIGIN:0:12}" = "46e4a53ccac6" ] || { echo "✗ origin no es 46e4a53 (${ORIGIN:0:12}) — esperado: el 0118 v1 NO se pushó"; exit 1; }
echo "✓ origin sigue en 46e4a53 (el v1 quedó local — nada llegó a remoto)"
HEAD_MSG=$(git log -1 --format=%s)
HEAD=$(git rev-parse HEAD)
if [ "$HEAD" = "$ORIGIN" ]; then
  echo "✗ HEAD == origin: el v1 no está aplicado. Corré APLICAR-0118.sh con el parche v2."
  exit 1
fi
# detectar el v1 (por mensaje y contenido del lock roto)
if echo "$HEAD_MSG" | grep -q "fix(G64)"; then
  echo "✓ detectado el commit v1 (${HEAD:0:12}) — a reemplazar"
else
  echo "✗ HEAD no parece el v1 ($HEAD_MSG) — revisá manualmente"; exit 1
fi
if grep -q "thinking-orbs" club-platform-castillo_country_club/frontend/pnpm-lock.yaml; then
  LOCK_OK=$(awk '/^packages:/{p=1} /^snapshots:/{s=1} /thinking-orbs@0.3.2:/{if(s){snap=1}else if(p){pkg=1}} END{print (snap&&pkg)?"both":(snap?"snap-only":(pkg?"pkg-only":"none"))}' club-platform-castillo_country_club/frontend/pnpm-lock.yaml)
  echo "ℹ lock actual: thinking-orbs en $LOCK_OK (el v1 roto era snap-only)"
fi
P="$ROOT/download/ola2/0118-fix-G64-v2.patch"
[ -f "$P" ] || { echo "✗ parche v2 ausente: $P"; exit 1; }
MD5=$(NORM "$P" | md5sum | cut -d' ' -f1)
[ "$MD5" = "$PIN_V2" ] || { echo "✗ md5 $MD5 ≠ pin v2 $PIN_V2"; exit 1; }
echo "✓ parche v2 presente · md5 (normalizado) $MD5 == pin (fabricado en sandbox @ f7f0157)"
grep -q "thinking-orbs@0.3.2:" <(NORM "$P" | grep -A2 "^packages:" ) && echo "ℹ v2 contiene la entrada packages del paquete"

echo "── PASO 1 · reset al base + am del v2"
git reset --hard "$BASE_SHA"
git am --keep-cr "$P" || { git am --abort 2>/dev/null || true; echo "✗ git am del v2 falló"; exit 1; }
ACTA=$(git rev-parse HEAD)
echo "✓ v2 aplicado @ ${ACTA:0:12} (era c6e26ca del v1 — este commit lo reemplaza)"
python3 club-platform-castillo_country_club/scripts/verify-master-consistency.py > /tmp/mc.log 2>&1 && echo "✓ MC 13/13 v9.64 — exit 0" || { tail -5 /tmp/mc.log; echo "✗ MC falló — NO pushear"; exit 1; }
git show --stat --format= HEAD | tail -1

echo "── PASO 2 · gates locales (los MISMOS que abortaron el v1 — H-16 verbatim)"
cd club-platform-castillo_country_club/frontend
if [ ! -x "$(command -v pnpm)" ]; then echo "✗ pnpm no está en PATH — instalalo con corepack enable"; exit 1; fi
pnpm install --frozen-lockfile || { echo "✗ pnpm install falló — NO pushear"; exit 1; }
echo "✓ gate 1/7 pnpm install --frozen-lockfile (el que cazó al v1)"
pnpm run build > /tmp/build.log 2>&1 || { tail -5 /tmp/build.log; echo "✗ build"; exit 1; }
echo "✓ gate 2/7 build (tsc -b && vite build)"
pnpm run verify:build-css > /tmp/css.log 2>&1 || { tail -5 /tmp/css.log; echo "✗ css"; exit 1; }
echo "✓ gate 3/7 verify:build-css"
pnpm run verify:integration > /tmp/vi.log 2>&1 || { tail -5 /tmp/vi.log; echo "✗ VI"; exit 1; }
echo "✓ gate 4/7 verify:integration"
pnpm run test > /tmp/vitest.log 2>&1 || { tail -5 /tmp/vitest.log; echo "✗ vitest"; exit 1; }
echo "✓ gate 5/7 vitest ($(grep -aoE 'Tests[[:space:]]+[0-9]+ passed' /tmp/vitest.log | head -1))"
pnpm run guardian 2>&1 | tee /tmp/guardian.log >/dev/null || true
R=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/guardian.log | tr -d '\r' | grep -aoE '^[[:space:]]+errors: +[0-9]+' | grep -oE '[0-9]+' | head -1)
[ -z "$R" ] && { echo "::error::guardian: no pude extraer errors — ratchet CIEGO prohibido"; exit 1; }
BASE_G=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['guardian_errors'])")
[ "$R" -le "$BASE_G" ] && echo "✓ gate 6/7 guardian: $R ≤ $BASE_G" || { echo "✗ guardian $R > $BASE_G"; exit 1; }
pnpm run lint 2>&1 | tee /tmp/eslint.log >/dev/null || true
L=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/eslint.log | tr -d '\r' | grep -aoE '\([0-9]+ errors' | grep -oE '[0-9]+' | head -1)
[ -z "$L" ] && { echo "::error::eslint: no pude extraer errors — ratchet CIEGO prohibido"; exit 1; }
BASE_L=$(python3 -c "import json;print(json.load(open('../backend/docs/evidence/ci-baseline.json'))['eslint_errors'])")
[ "$L" -le "$BASE_L" ] && echo "✓ gate 7/7 lint: $L ≤ $BASE_L" || { echo "✗ lint $L > $BASE_L"; exit 1; }
echo "✓ LOS 7 GATES VERDES — el v1 se rompía en el 1; el v2 los pasa todos"

echo "── PASO 3 · push + encuesta CI (run #136)"
cd "$ROOT"
echo "acta $ACTA · $(git log -1 --format='%an <%ae>')"
git push origin "$BRANCH" && echo "✓ push $(git rev-parse --short "$BASE_SHA")..$(git rev-parse --short HEAD) $BRANCH -> $BRANCH (run #136 esperado)" || { echo "✗ push falló — el commit YA está local: git push origin $BRANCH"; exit 1; }
SHA=$(git rev-parse HEAD)
N=0; CONC=pending
while [ $N -lt 20 ]; do
  N=$((N+1)); echo "$N/20 · esperando el run (run #136 esperado)…"; sleep 30
  J=$(curl -s "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha=$SHA&per_page=1")
  ST=$(echo "$J" | python3 -c "import json,sys; r=json.load(sys.stdin).get('workflow_runs',[]); print(r[0]['status']+'|'+str(r[0].get('conclusion')) if r else 'none')" 2>/dev/null || echo none)
  case "$ST" in completed*) CONC=$(echo "$ST" | cut -d'|' -f2); break ;; in_progress*|queued*|none) : ;; esac
done
[ "$CONC" = "success" ] && echo "✓ CI VERDE — RUN #136 · LA DÉCIMA RONDA EN TIERRA ✓ · estado para el siguiente arnés: remoto $(git rev-parse --short HEAD) · BASE v9.64 (post-décima)" || echo "⚠ CI sin veredicto aún ($ST) — revisá la pestaña pública de Actions; si cae ROJO: nada avanza, la errata va ENCIMA como parche nuevo (jamás force-push)"
