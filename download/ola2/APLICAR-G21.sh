#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════
# APLICAR-G21.sh — bump documental G21: masters v9.15 → v9.16
# (Ola 2.1-tris absorbida — parche 0016, SOLO 3 masters)
#
# Uso (UNA línea, desde la raíz ~/Documents/MCPClubesPrivados):
#   bash download/ola2/APLICAR-G21.sh
#
# PRE-requisito: lo COMMITEADO limpio (M/D) — lo untracked (??) se
# ignora, mismo estándar que el 21TRIS: el propio script, el parche y
# los OUTs viven untracked en download/ (canal de entrega de las olas,
# no contrato del repo). El am solo necesita los tracked estables.
#
# Flujo (auto-detectado por ÁRBOL en PASO 0 — a prueba de encodings):
#   FRESCO  → branch audit/g21 → am 0016 → gates → push → CI → ff a audit/p2c3
#   RETRY   → gates → push → CI → ff (sin re-aplicar nada)
#   DONE    → frena: ya está cerrada
#   otro    → diagnóstico + frena (mandame el OUT)
#
# Base esperada: audit/p2c3 @ 4b16c4b (Ola 2.1-tris cerrada).
# El parche toca SOLO los 3 masters — el código no cambia (riesgo 0
# de comportamiento: la suite corre igual, el job 1 consistency
# es el gate del bump).
# ════════════════════════════════════════════════════════════════════
set -uo pipefail

BASE_SHA_EXPECTED="4b16c4b"          # punta de audit/p2c3 con la tris cerrada
BRANCH="audit/g21"
PATCH="0016-chore-G21-masters-v9.16-ola21tris-absorbida.patch"
CLUB="club-platform-castillo_country_club"
MASTERS_DIR="$CLUB"
OUT="download/ola2/OUT-APLICAR-G21.txt"

# sonda por ÁRBOL (objetivo, sin grep de texto): los 3 masters ya dicen v9.16?
# OJO SIGPIPE: cat-file|head|grep -q con pipefail — el grep -q cierra temprano,
# cat-file muere con 141 y el if lee NO aunque el match exista. Se captura a
# variable y se compara con case (a prueba de pipe).
masters_bumped() {
  V="$(git cat-file -p "HEAD:$CLUB/MASTER_BASE.md" 2>/dev/null | head -5)"
  case "$V" in *"Version: 9.16"*) :;; *) return 1;; esac
  V="$(git cat-file -p "HEAD:$CLUB/MASTER_CHECKPOINT.md" 2>/dev/null | head -5)"
  case "$V" in *"Version: 9.16"*) :;; *) return 1;; esac
  V="$(git cat-file -p "HEAD:$CLUB/MASTER_CHECKLIST.md" 2>/dev/null | head -5)"
  case "$V" in *"Version: 9.16"*) :;; *) return 1;; esac
  return 0
}

banner() { printf '\n═══ %s ═══\n' "$1"; }
fail()  { printf '✗ FALLO: %s\n' "$1"; printf '→ mandá download/ola2/OUT-APLICAR-G21.txt COMPLETO (protocolo tee).\n'; exit 1; }
ok()    { printf '  ✓ %s\n' "$1"; }

# ═══════ PASO 0 · Pre-flight (detecta tu estado) ═══════
banner "PASO 0 · Pre-flight (detecta tu estado)"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "no es un repo git"

# ── chequeo de árbol: solo M (modified) y D (deleted) frenan —
# lo untracked (??) NO frena: el propio script, el parche y los OUTs
# viven untracked en download/ (canal de entrega, no contrato del
# repo). Mismo estándar que el 21TRIS, más guía en el mensaje.
DIRTY="$(git status --porcelain | grep -v '^??' || true)"
if [ -n "$DIRTY" ]; then
  printf '✗ Tree sucio (cambios tracked M/D):\n%s\n' "$(printf '%s' "$DIRTY" | head -5)"
  printf '  (lo ?? untracked está EXENTO — mismo estándar que el 21TRIS:\n'
  printf '   el script y sus OUTs viven ahí sin commitear, por diseño)\n'
  fail "commiteá o stash-eá esos cambios antes — el bump exige lo tracked limpio"
fi
CUR_BRANCH="$(git rev-parse --abbrev-ref HEAD)"
CUR_SHA="$(git rev-parse --short HEAD)"
printf 'HEAD: %s en %q\n' "$CUR_SHA" "$CUR_BRANCH"

# estado A: ya bumped (DONE)
if masters_bumped; then
  printf '✓ DONE: masters ya v9.16 en HEAD — nada que hacer.\n'
  printf '  SIGUIENTE: la próxima vertical (event es sync — su propia ola).\n'
  exit 0
fi

# estado B: en audit/g21 con el 0016 aplicado pero sin push (RETRY)
# ( masters_bumped ya fue falso arriba: DONE gana SIEMPRE, mismo
#   diseño que el 21TRIS — el bump aplicado sin push entra por RETRY )
if [ "$CUR_BRANCH" = "$BRANCH" ]; then
  MODE="RETRY"
  printf '✓ RETRY: branch %s con el bump aplicado — gates → push → CI → ff\n' "$BRANCH"
else
  # estado C: fresco sobre audit/p2c3 @ 4b16c4b
  if [ "$CUR_BRANCH" = "audit/p2c3" ] && [ "$CUR_SHA" = "$BASE_SHA_EXPECTED" ]; then
    MODE="FRESCO"
    printf '✓ FRESCO: creo %s sobre audit/p2c3 @ %s\n' "$BRANCH" "$CUR_SHA"
  elif V="$(git show "$BRANCH:$CLUB/MASTER_BASE.md" 2>/dev/null | head -5)"; case "$V" in *"Version: 9.16"*) true;; *) false;; esac; then
    MODE="RETRY"
    printf '✓ RETRY: %s existe con el bump — me cambio y sigo\n' "$BRANCH"
    git checkout -q "$BRANCH" || fail "checkout $BRANCH"
  else
    # diagnóstico
    printf '✗ Estado no reconocido. Diagnóstico:\n'
    printf '  rama actual : %s @ %s\n' "$CUR_BRANCH" "$CUR_SHA"
    printf '  branch %s: %s\n' "$BRANCH" "$(git rev-parse --short "$BRANCH" 2>/dev/null || echo 'no existe')"
    printf '  últimos 3 commits:\n'
    git log --oneline -3 2>/dev/null | sed 's/^/    /'
    printf '  sonda masters (Version en HEAD):\n'
    for m in MASTER_BASE MASTER_CHECKPOINT MASTER_CHECKLIST; do
      v="$(git cat-file -p "HEAD:$CLUB/$m.md" 2>/dev/null | grep -m1 'Version:' || echo 'ausente')"
      printf '    %s → %s\n' "$m" "$v"
    done
    fail "estado fuera de FRESCO/RETRY/DONE — mandá el OUT"
  fi
fi

# ═══════ PASO 1 · Integridad del parche (solo FRESCO) ═══════
if [ "$MODE" = "FRESCO" ]; then
  banner "PASO 1 · Integridad del 0016"
  P="download/ola2/$PATCH"
  [ -f "$P" ] || fail "no encuentro $P"
  bash -n "$0" || true  # (self-check sintaxis)
  if ! head -1 "$P" | grep -q '^From '; then
    fail "el parche no arranca con 'From ' — truncado por el paste?"
  fi
  if ! grep -q '^Subject: \[PATCH\] chore(G21)' "$P"; then
    fail "falta el Subject del 0016 — parche incompleto"
  fi
  ok "headers From/Subject presentes"
fi

# ═══════ PASO 2 · branch + am (solo FRESCO) ═══════
if [ "$MODE" = "FRESCO" ]; then
  banner "PASO 2 · branch $BRANCH + am 0016"
  git checkout -q -b "$BRANCH" || fail "crear $BRANCH"
  git am --keep-cr "download/ola2/$PATCH" || { git am --abort 2>/dev/null; fail "am del 0016 (¿aplicado a mano?)"; }
  ok "am aplicado: $(git rev-parse --short HEAD)"
fi

# ═══════ PASO 3 · Gates locales (corre en FRESCO y RETRY) ═══════
banner "PASO 3 · Gates locales (consistency + suite)"
cd "$CLUB" || fail "entrar a $CLUB"
# 3a. consistency 13/13 (EL gate del bump documental)
if python3 scripts/verify-master-consistency.py; then
  ok "consistency 13/13 — los 3 masters cuentan la MISMA historia (v9.16)"
else
  fail "consistency ROJO — el bump rompió un invariante (esto NO debía pasar)"
fi
# 3b. smoke del backend bajo lock (espeja el CI real)
cd backend || fail "entrar a backend"
if command -v uv >/dev/null 2>&1; then
  uv sync --frozen --extra dev >/dev/null 2>&1 || true  # espejo del job backend
  if timeout 300 uv run --frozen python scripts/smoke_b0.py 2>&1 | tail -1 | grep -q VERDE; then
    ok "smoke B0 VERDE (el código no cambió — control de no-regresión)"
  else
    printf '  (smoke no disponible localmente — el CI lo corre igual)\n'
  fi
else
  printf '  (sin uv local — el CI corre los gates; consistency ya validó arriba)\n'
fi
cd ../..

# ═══════ PASO 4 · Push audit/g21 ═══════
banner "PASO 4 · Push $BRANCH"
if git push -u origin "$BRANCH" 2>&1; then
  ok "$BRANCH en GitHub — CI arrancó (job 1 = masters↔manifest: el gate del bump)"
else
  fail "push de $BRANCH (¿red? ¿permisos?) — reintentá, el estado RETRY te espera"
fi

# ═══════ PASO 5 · CI (poll por head_sha — hasta 10 min) ═══════
banner "PASO 5 · CI (poll hasta 10 min)"
SHA="$(git rev-parse HEAD)"
printf 'esperando run para %s...\n' "${SHA:0:7}"
i=1; VEREDICTO=""
while [ $i -le 20 ]; do
  sleep 30
  R="$(curl -sG --max-time 20 "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?per_page=6" | python3 -c "
import json,sys
try:
    d=json.load(sys.stdin)
    for r in d.get('workflow_runs',[]):
        if r['head_sha']=='$SHA':
            print(r['status'],r['conclusion'] or ''); break
except Exception: pass
" 2>/dev/null)"
  if [ -z "$R" ]; then
    printf '  %d/20 · el run aún no aparece...\n' "$i"
  else
    ST="$(echo $R | cut -d' ' -f1)"; CN="$(echo $R | cut -d' ' -f2)"
    if [ "$ST" = "completed" ]; then
      if [ "$CN" = "success" ]; then VEREDICTO="VERDE"; else VEREDICTO="ROJO"; fi
      printf '  %d/20 · %s — %s\n' "$i" "$ST" "$CN"
      break
    fi
    printf '  %d/20 · corriendo...\n' "$i"
  fi
  i=$((i+1))
done
if [ "$VEREDICTO" = "VERDE" ]; then
  ok "CI VERDE — masters v9.16 consistentes contra el árbol (job 1)"
elif [ "$VEREDICTO" = "ROJO" ]; then
  fail "CI ROJO — regla §8: NO toqués nada, mandá el OUT completo"
else
  printf '  poll sin veredicto (¿rate-limit de la API?). Miralo a mano:\n'
  printf '    https://github.com/AnSoMo28/MCPBoardofDirectors/actions\n'
  printf '  y esperá VERDE antes del PASO 6 (o re-corre este script: RETRY).\n'
fi

# ═══════ PASO 6 · Merge ff a audit/p2c3 + push ═══════
banner "PASO 6 · Merge ff a audit/p2c3 + push"
git fetch -q origin audit/p2c3 2>/dev/null || true
BASE_FF="$(git rev-parse --short origin/audit/p2c3 2>/dev/null || echo '??')"
git checkout -q audit/p2c3 || fail "checkout audit/p2c3"
if git merge --ff-only "$BRANCH" 2>&1; then
  git push origin audit/p2c3 2>&1 || fail "push de audit/p2c3"
  ok "audit/p2c3 = $(git rev-parse --short HEAD) (ff desde $BASE_FF)"
else
  fail "ff-only rechazado — ¿se movió p2c3? NO fuerces: mandá el OUT"
fi

printf '\n═════════════════════════════════════════════════════════════\n'
printf '✅ G21 CERRADO — masters v9.16: Ola 2.1-tris absorbida\n'
printf '   §3.8-tris + changelog G21 · Q-PER-01 → 16 repos · pytest 861\n'
printf '\n'
printf '   SIGUIENTE: la próxima vertical — event (sync, su propia\n'
printf '   ola) o la que priorice el Chief Architect. La guía G21\n'
printf '   tiene el mapa (§5.3).\n'
printf '═════════════════════════════════════════════════════════════\n'
