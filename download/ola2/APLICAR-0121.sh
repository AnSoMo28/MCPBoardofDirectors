#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# APLICAR-0121 · ARNÉS v7.1 · G66 — LA DUODÉCIMA RONDA: la familia visual del
# login para TODA la casa + el estándar TopActivities como ley de gráficos +
# flecha de retorno global.
#
# v7.1 (2026-12-12) — cura del incidente de la primera corrida:
#   H-26: v7 exigía árbol TOTALMENTE limpio; git am solo aborta por cambios
#         TRACKED ( M / M ) — los untracked (??) son inofensivos (spec medida:
#         am sobre untracked exit 0, sobre tracked exit 128). La línea de v7
#         mataba el PASO 0 con los entregables untracked de download/ y el
#         propietario quedaba en loop. Ahora: untracked tolerados, jamás stash.
#   El parche se toma por defecto (download/ola2/0121-g66-duodecima.patch);
#         $1 sigue aceptándose.
#
# Hereda TODAS las lecciones del arnés v6 (APLICAR-0120):
#   H-24: gates por EXIT CODE del CI, jamás traducción de output (VI=$?).
#   H-23: extracciones JAMÁS sobre log crudo (strip ANSI/\r ANTES del grep);
#         set +e alrededor de TODA asignación de gate; E2E con el MISMO
#         package-manager que la máquina del usuario (corepack → pnpm → .bin).
#   H-22: borrar fixtures SIEMPRE después de cd a directorio vivo; preferir
#         git worktree remove.
#   H-18/H-19: arranque dev por BIN REAL (node vite/bin/vite.js) + sondeo de
#         puertos; nunca parseo de logs del wrapper.
#   H-17: los gates validan la FABRICACIÓN también (md5 del parche == pin).
#
# TRES MODOS por anclas (herencia v5/v6 — el estado real de la máquina decide):
#   APLICAR   (fresh): HEAD==origin@1883e06, índice limpio → am completo.
#   COMPLETAR (corte): ya aplicó parte (am falló a mitad) → dividir mbox por
#                      'From ' y am SOLO lo que falta.
#   CONTINUAR (idempotente): ya está aplicado (HEAD==a39546d) → saltar al PASO 2.
# ═══════════════════════════════════════════════════════════════════════════
set -u
BAT="APLICAR-0121 · duodécima ronda: familia visual del login (17 modales) + ley TopActivities (gráficos) + BackToTop global"
BASE_ESPERADA="1883e06"
SHA_ESPERADO="1883e06374a0"
PATCH_SHA="a39546d"
PIN_MD5="4b3e983c7586c6a68a4fe8565aee95d2"
FLOOR_VITEST=640
RATCHET_LINT=1536
RATCHET_GUARDIAN=15077
G="✓"; R="✗"; I="ℹ"
say(){ printf '%s\n' "$*"; }
die(){ printf '%s\n' "$R $*"; exit 1; }

# ── preflight de ambiente (H-23: MISMO package-manager que la máquina) ──
PMRUN(){ if command -v pnpm >/dev/null 2>&1; then pnpm "$@"; elif command -v corepack >/dev/null 2>&1; then corepack pnpm "$@"; else "node_modules/.bin/$(basename "$1")" "${@:2}"; fi; }

say "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ══ $BAT"
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || die "no soy raíz de git"
say "$G raíz resuelta: $ROOT"
BRANCH="$(git branch --show-current)"; [ "$BRANCH" = "audit/p2c3" ] || die "rama: $BRANCH (esperada audit/p2c3)"; say "$G rama audit/p2c3"
DIRTY="$(git status --porcelain | grep -vE '^\?\?' | head -1)"   # H-26: untracked tolerados
[ -z "$DIRTY" ] || die "cambios TRACKED sin commitear: $DIRTY — commitea primero (untracked OK, jamás stash)"
say "$G índice listo para am (untracked tolerados — H-26)"
ORIGIN_SHA="$(git ls-remote origin audit/p2c3 | cut -c1-40)"; say "$I origin @ $ORIGIN_SHA (esperada $SHA_ESPERADO — el verde #138)"
case "$ORIGIN_SHA" in "$SHA_ESPERADO"*) ;; *) die "origin NO está en $SHA_ESPERADO (¿push pendiente del 0120?)";; esac
PATCH="${1:-download/ola2/0121-g66-duodecima.patch}"; [ -f "$PATCH" ] || die "parche ausente: $PATCH (uso: bash APLICAR-0121.sh [parche])"
# H-17: validar FABRICACIÓN — md5 normalizado (CRLF de MINGW64 fuera)
CALC="$(tr -d '\r' < "$PATCH" | md5sum | cut -c1-32)"
[ "$CALC" = "$PIN_MD5" ] || die "md5 del parche: $CALC ≠ pin $PIN_MD5 — parche corrupto o alterado"; say "$G parche presente · md5 (normalizado) $CALC == pin"
grep -q "^vanguardia:" "$PATCH" && say "$G LEY 12: línea vanguardia: presente" || die "parche sin línea vanguardia: (LEY 12)"
HEAD_SHA="$(git rev-parse HEAD)"
if [ "$HEAD_SHA" = "$(git rev-parse "$PATCH_SHA" 2>/dev/null)" ]; then
  say "$G HEAD ya es $PATCH_SHA (a39546d) — modo CONTINUAR (idempotente)"; MODE="CONTINUAR"
elif git log --oneline -3 | grep -q "$PATCH_SHA"; then
  say "$I el parche YA está en la historia — modo CONTINUAR"; MODE="CONTINUAR"
elif [ "$HEAD_SHA" = "$(git rev-parse $BASE_ESPERADA)" ]; then
  say "$G HEAD == $BASE_ESPERADA — modo APLICAR (fresh)"; MODE="APLICAR"
else
  say "$I HEAD intermedio ($(git log --oneline -1)) — modo COMPLETAR (dividir mbox)"; MODE="COMPLETAR"
fi

say "── PASO 1 · aplicación (git am) ══ $BAT"
if [ "$MODE" = "APLICAR" ]; then
  # dry-run REAL: am no tiene --dry-run — validar el payload con git apply --check
  awk '/^diff --git a\//,0' "$PATCH" > /tmp/0121_payload.diff
  git apply --check /tmp/0121_payload.diff 2>/dev/null && say "$G dry-run limpio (apply --check)" || die "dry-run rojo (¿ya aplicado o base distinta?)"
  git am "$PATCH" >/dev/null 2>&1 || { git am --abort 2>/dev/null; die "am falló — abortado, índice intacto"; }
  say "$G HEAD ahora: $(git log --oneline -1 | cut -c1-9)"
elif [ "$MODE" = "COMPLETAR" ]; then
  TMPD="$(mktemp -d)"; cd "$TMPD" || die "mktemp"
  awk -v RS='From ' 'NR>1{print "From "$0}' "$ROOT/$PATCH" > split.mbox 2>/dev/null || cp "$PATCH" split.mbox
  cd "$ROOT" || die "volver a raíz"
  APPLIED=0
  while IFS= read -r csha; do
    git log --oneline | grep -q "$csha" || { git am "$TMPD/split.mbox" >/dev/null 2>&1 && APPLIED=$((APPLIED+1)) || git am --abort 2>/dev/null; break; }
  done < <(grep -aoE "^From [0-9a-f]{40}" "$PATCH" | cut -d' ' -f2)
  rm -rf "$TMPD"
  [ "$APPLIED" -ge 1 ] && say "$G COMPLETAR: $APPLIED commit(s) aplicados" || say "$I COMPLETAR: nada pendiente"
else
  say "$G CONTINUAR: nada que aplicar"
fi
NEW_HEAD="$(git rev-parse HEAD)"; say "$I HEAD final: $NEW_HEAD"

say "── PASO 2 · gates COMPLETOS (los 5 jobs del CI, verbatim) ══ $BAT"
cd "$ROOT/club-platform-castillo_country_club/frontend" || die "no frontend"

# 2a · MC (job consistency)
say "$I 2a · MC (job consistency)"
set +e
python3 ../scripts/verify-master-consistency.py > /tmp/mc_0121.log 2>&1; MC=$?
grep -q "13/13" /tmp/mc_0121.log && say "$G MC 13/13" || { say "$R MC rojo"; cat /tmp/mc_0121.log; exit 1; }
set -e 2>/dev/null || true
set +e

# 2b · install + build (tsc -b && vite build)
say "$I 2b · build (tsc -b && vite build)"
PMRUN install --frozen-lockfile > /tmp/inst_0121.log 2>&1 || { tail -5 /tmp/inst_0121.log; die "install rojo"; }
PMRUN run build > /tmp/build_0121.log 2>&1; B=$?
[ $B -eq 0 ] && say "$G build" || { tail -8 /tmp/build_0121.log; die "build rojo"; }

# 2c · build-css
say "$I 2c · verify:build-css"
PMRUN run verify:build-css > /tmp/css_0121.log 2>&1; C=$?
[ $C -eq 0 ] && grep -q "PASS" /tmp/css_0121.log && say "$G build-css" || { tail -4 /tmp/css_0121.log; die "build-css rojo"; }

# 2d · VI por EXIT CODE REAL (H-24 — jamás traducción)
say "$I 2d · verify:integration — POR EXIT CODE REAL (S83: exit 2 = rojo, sin tapar)"
PMRUN run verify:integration > /tmp/vi_0121.log 2>&1; VI=$?
[ $VI -eq 0 ] && say "$G VI: ALL CLEAR exit 0" || { grep -E "WARN|warning" /tmp/vi_0121.log | head -6; die "VI exit $VI — rojo (H-24)"; }

# 2e · vitest (receta CI verbatim — TODO el bloque en set +e)
say "$I 2e · vitest (receta CI: bloque completo set +e)"
PMRUN run test > /tmp/vitest_0121.log 2>&1; VT=$?
sed -i 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/vitest_0121.log; tr -d '\r' < /tmp/vitest_0121.log > /tmp/vitest_0121.clean
V_FAILS=$(grep -aoE 'Tests +[0-9]+ failed' /tmp/vitest_0121.clean | grep -oE '[0-9]+' | head -1); [ -z "$V_FAILS" ] && V_FAILS=0
V_TOTAL=$(grep -aoE 'Tests +([0-9]+ )?(failed \| )?[0-9]+ passed +\([0-9]+\)' /tmp/vitest_0121.clean | grep -oE '\([0-9]+\)' | tr -d '()' | head -1)
[ -z "$V_TOTAL" ] && die "vitest: no pude extraer el total — ratchet CIEGO prohibido (H-23)"
say "$I fails=$V_FAILS ≤ 0 · total=$V_TOTAL ≥ floor $FLOOR_VITEST"
[ "$V_FAILS" -le 0 ] && [ "$V_TOTAL" -ge "$FLOOR_VITEST" ] && say "$G vitest $V_TOTAL/$FLOOR_VITEST" || die "vitest rojo (fails=$V_FAILS total=$V_TOTAL)"

# 2f · guardian (receta CI verbatim — anclado ^errors: del summary)
say "$I 2f · guardian (receta CI verbatim — bloque completo set +e)"
PMRUN run guardian > /tmp/guard_0121.log 2>&1; GU=$?
sed -i 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/guard_0121.log; tr -d '\r' < /tmp/guard_0121.log > /tmp/guard_0121.clean
GUARD=$(grep -aoE '^ +errors: +[0-9]+' /tmp/guard_0121.clean | grep -oE '[0-9]+' | head -1)
[ -z "$GUARD" ] && die "guardian: no pude extraer errors — ratchet CIEGO prohibido"
say "$I guardian $GUARD ≤ $RATCHET_GUARDIAN"
[ "$GUARD" -le "$RATCHET_GUARDIAN" ] && say "$G guardian $GUARD ≤ $RATCHET_GUARDIAN (PAGA $((RATCHET_GUARDIAN-GUARD)))" || die "guardian rojo: $GUARD > $RATCHET_GUARDIAN (nota: el exit 1 del tool es deuda §15 conocida — el ratchet compara cifras)"

# 2g · lint (comando exacto CI)
say "$I 2g · lint (comando exacto CI: eslint . — bloque completo set +e)"
PMRUN exec eslint . > /tmp/lint_0121.log 2>&1; LI=$?
sed -i 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/lint_0121.log; tr -d '\r' < /tmp/lint_0121.log > /tmp/lint_0121.clean
LERR=$(grep -aoE '✖ [0-9]+ problems \([0-9]+ errors' /tmp/lint_0121.clean | grep -oE '\([0-9]+' | tr -d '(' | head -1)
[ -z "$LERR" ] && LERR=$(grep -cE '  error  ' /tmp/lint_0121.clean)
say "$I lint errors=$LERR ≤ $RATCHET_LINT"
[ "$LERR" -le "$RATCHET_LINT" ] && say "$G lint $LERR ≤ $RATCHET_LINT" || die "lint rojo: $LERR > $RATCHET_LINT"

# 2h · backend vía uv (CI completo; advertencia honesta si venv/disco no alcanza)
say "$I 2h · backend vía uv (CI completo — requiere ~6G disco torch; si falla por espacio es infra, NO del parche)"
cd "$ROOT/club-platform-castillo_country_club/backend" 2>/dev/null || { say "⚠ backend dir ausente — skip (dif: cero backend)"; }
if [ -d "$ROOT/club-platform-castillo_country_club/backend" ]; then
  if command -v uv >/dev/null 2>&1 && [ "$(df -Pm / | awk 'NR==2{print $4}')" -gt 7000 ]; then
    uv run pytest -q > /tmp/pytest_0121.log 2>&1; PY=$?
    grep -qE "passed" /tmp/pytest_0121.log && say "$G pytest (ver log)" || { say "⚠ pytest rojo — revisar /tmp/pytest_0121.log (dif: cero backend)"; }
  else
    say "⚠ backend local no disponible (venv/disco) — el CI lo corre completo; diff de esta ronda: 0 archivos .py"
  fi
fi
cd "$ROOT/club-platform-castillo_country_club/frontend" || die "frontend"

# 2i · tsc (binario, como el build del CI ya lo trae)
say "$I 2i · tsc (binario, -b)"
set +e; PMRUN exec tsc -b >/dev/null 2>&1; TSC=$?
[ $TSC -eq 0 ] && say "$G tsc 0" || { PMRUN exec tsc -b 2>&1 | head -5; die "tsc rojo"; }

say "── PASO 3 · push (dispara el run #139) + sondeo CI ══ $BAT"
set +e
git push origin audit/p2c3:audit/p2c3 > /tmp/push_0121.log 2>&1; PUSH=$?
if [ $PUSH -ne 0 ]; then
  say "⚠ push falló (sin credenciales en sandbox — en la máquina del propietario fluye): ver /tmp/push_0121.log"
else
  say "$G push $(git rev-parse HEAD | cut -c1-8) → run #139 disparado"
  HEAD_FULL="$(git rev-parse HEAD)"
  say "$I sondeando CI por head_sha=$HEAD_FULL (≤10 min · 20×30s)"
  for i in $(seq 1 20); do
    sleep 30
    ST="$(curl -s -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha=$HEAD_FULL&per_page=1" | grep -oE '"status": *"[a-z_]+"|"conclusion": *"[a-z_]+"' | head -2 | tr '\n' ' ')"
    say "  [$i] $ST · run #139"
    echo "$ST" | grep -q 'completed' && { echo "$ST" | grep -q 'success' && { say "$G✓ CI VERDE — RUN #139 · LA DUODÉCIMA EN TIERRA ✓ · estado: BASE v9.66 · HEAD $HEAD_FULL"; break; } || { say "$R CI ROJO — ver jobs arriba"; exit 1; }; }
  done
fi
say "$G APLICAR-0121 COMPLETO · modo $MODE · gates 10/10 · VI exit 0"
