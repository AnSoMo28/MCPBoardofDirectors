#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# REPARAR-DEV-0118.sh — Cura del ENOENT refresh-runtime.js tras el run #136
# ═══════════════════════════════════════════════════════════════════════════
# QUÉ PASÓ (forense CERRADO y crackeado — WORKLOG-S78/S79/S80 · H-20/H-21):
#   El incidente fue SPLIT-BRAIN, no "era mixta" en disco (errata H-21 a mi
#   lectura S78): su DISCO ya era de la era actual — ambas corridas lo muestran
#   (un solo dir plugin-react con su archivo, y sin ningún dir 4717196f) — pero
#   el DEV SERVER venía de la era previa: cargó su plugin con los paths de esa
#   era, el install del relevo borró el dir viejo, y al recargar pidió
#   refresh-runtime.js en un path que el disco nuevo ya no tiene → ENOENT.
#   (Por lo mismo "descubrió" thinking-orbs a las 22:43: su scan cacheado era
#   de la era previa.)
#   ALGORITMO (H-21, crackeado con los 3 hashes reales de su máquina): Windows
#   abrevia los dirs .pnpm a  full[:27]+"_"+sha256(full)[:32]  (60 chars; Linux
#   usa el nombre completo), y `full` lo determina el LOCK:
#     · plugin-react: la clausura de peers cambió entre locks (supports-color@7.2.0
#       figura en la clave del lock pre-décima y no en la regenerada) →
#       4717196f = era previa · d61ca4d9 = era actual  ← el ÚNICO que discrimina
#     · vite: la clausura NO cambió → 026315d en AMBAS eras (era-neutral)
#   El CÓDIGO y el LOCK están SANOS (E2E con su pnpm 12.15.0: install rc=0 ·
#   archivo presente · GET /@react-refresh → 200). Lo roto era el ESTADO FÍSICO:
#   un install que dio vuelta el disco dejando vivo el server de la era previa.
# LA CURA (higiene física — jamás edición a mano):
#   0) Diagnóstico SOLO LECTURA: usted ve qué tiene ANTES de tocar un byte.
#   1) Dev servers de ESTE repo abajo (matcher AND: repo+vite — no toca
#      otros proyectos) · rm node_modules · verificar que desapareció.
#   2) Reinstall fresh --frozen-lockfile (el lock v2 es la única verdad);
#      si el archivo sigue ausente → rama de escalada: store prune + retry.
#   3) Smoke del ARTEFACTO (el gate que faltaba): GET /@react-refresh → 200
#      y GET / → 200 — abrir el sitio, no solo compilarlo. Server abajo al
#      final (un install futuro con el server vivo es el fallo que curamos).
#   4) Nada toca git ni remoto: esto no es un parche, es higiene de máquina.
# ═══════════════════════════════════════════════════════════════════════════
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FE="$ROOT/club-platform-castillo_country_club/frontend"
cd "$ROOT" || exit 1
E="══ REPARAR-DEV-0118 · ENOENT refresh-runtime.js · cura: server abajo + node_modules limpio + reinstall fresh ══"
say() { printf '%s\n' "$*"; }
# pnpm: el de PATH (12.15.0 en su máquina); fallback corepack con la misma línea
pn() { if command -v pnpm >/dev/null 2>&1; then pnpm "$@"; else corepack pnpm@12.15.0 "$@"; fi; }

say "── PASO 0 · diagnóstico (SOLO LECTURA — nada se toca aún)"
say "$E"
[ -d "$FE" ] || { say "✗ no encuentro $FE"; exit 1; }

# hecho 1: HEAD = acta de la décima
HM=$(git log -1 --format=%s 2>/dev/null)
case "$HM" in *"décima ronda"*) say "✓ HEAD = acta de la décima (7fe1a1b esperado)";;
  *) say "✗ HEAD no es el acta de la décima: $HM"; exit 1;; esac

# hecho 2: lock v2 en árbol
LOCK="$FE/pnpm-lock.yaml"
grep -q "thinking-orbs" "$LOCK" || { say "✗ el lock no trae thinking-orbs — ¿árbol equivocado?"; exit 1; }
LOCK_OK=$(awk '/^packages:/{p=1} /^snapshots:/{s=1} /thinking-orbs@0.3.2/{if(s){snap=1}else if(p){pkg=1}} END{print (snap&&pkg)?"both":(snap?"snap-only":(pkg?"pkg-only":"none"))}' "$LOCK")
[ "$LOCK_OK" = "both" ] || { say "✗ lock con thinking-orbs en $LOCK_OK (esperado both) — ¿árbol equivocado?"; exit 1; }
say "✓ lock v2: thinking-orbs en packages+snapshots"

# hecho 3: discriminación de ERA por hash (H-21): solo el hash de plugin-react
# distingue eras (vite es era-neutral: 026315d en ambas). El dir 4717196f es
# firma de ERA PREVIA genuina; el 026315d también lo produce el install actual.
PR_DIRS=$(ls -d "$FE/node_modules/.pnpm/@vitejs+plugin-react@4.7.0"* 2>/dev/null | wc -l | tr -d ' ')
RR_COUNT=$(ls "$FE"/node_modules/.pnpm/@vitejs+plugin-react@4.7.0*/node_modules/@vitejs/plugin-react/dist/refresh-runtime.js 2>/dev/null | wc -l | tr -d ' ')
say "ℹ dirs plugin-react@4.7.0: $PR_DIRS · con refresh-runtime.js: $RR_COUNT"
VIEJA=$(ls -d "$FE/node_modules/.pnpm/"*4717196f3273695483fbef4c56e6b5cd* 2>/dev/null | head -1)
NEUTRAL=$(ls -d "$FE/node_modules/.pnpm/"*026315d87d1c917aef70a879713ce809* 2>/dev/null | head -1)
[ -n "$VIEJA" ] && { say "  ⚠ dir de ERA PREVIA (hash 4717196f — el del ENOENT): $VIEJA"; VEREDICTO="PREVIA_EN_DISCO"; }
[ -n "$NEUTRAL" ] && say "  ℹ dir vite 026315d presente (era-NEUTRAL: también lo produce el lock actual — no es firma de era previa)"
VEREDICTO="${VEREDICTO:-SANO}"
if [ "$PR_DIRS" -eq 0 ]; then
  VEREDICTO="AUSENTE"; say "ℹ plugin-react ausente — install incompleto; la cura aplica igual"
elif [ "$PR_DIRS" -gt 1 ] || { [ "$RR_COUNT" -lt "$PR_DIRS" ]; }; then
  VEREDICTO="MIXTA"; say "✓ diagnóstico CONFIRMADO: era mixta (dirs sin su archivo) — hay que limpiar"
else
  say "ℹ un solo dir y con archivo — disco de era actual; si hubo ENOENT, el causante fue el SERVER VIVO de la era previa (split-brain; lo bajo abajo)"
fi

say ""
say "── PASO 1 · cura física: servers de ESTE repo abajo + node_modules eliminado"
say "$E"
say "ℹ buscando dev servers de este repo (matcher AND: repo Y vite — otros proyectos no se tocan)…"
FOUND=0
if command -v powershell >/dev/null 2>&1; then
  PIDS=$(powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='node.exe'\" | Where-Object { \$_.CommandLine -match 'MCPClubesPrivados' -and \$_.CommandLine -match 'vite' } | Select-Object -ExpandProperty ProcessId" 2>/dev/null | tr -d '\r' | grep -E '^[0-9]+$' | head -10) || true
  for pid_ in $PIDS; do
    say "  matando dev server node pid $pid_"
    powershell -NoProfile -Command "Stop-Process -Id $pid_ -Force" 2>/dev/null || true
    FOUND=1
  done
else
  for pid_ in $(pgrep -f node 2>/dev/null | head -20); do
    CL=$(ps -p "$pid_" -o command= 2>/dev/null) || continue
    case "$CL" in *"$ROOT"*|*MCPClubesPrivados*) case "$CL" in *vite*) say "  matando dev server pid $pid_ (${CL:0:70})"; kill "$pid_" 2>/dev/null || true; FOUND=1;; esac;; esac
  done
fi
[ "$FOUND" -eq 0 ] && say "  ℹ ninguno vivo (bien — o ya lo cerraste)"
sleep 2

rm -rf "$FE/node_modules" || true
if [ -e "$FE/node_modules" ]; then
  say "✗ node_modules NO se pudo borrar (un proceso lo sujeta). Cerrá ventanas de terminal con dev/vite y volvé a correr este script."
  exit 1
fi
say "✓ node_modules eliminado (era mixta fuera)"

say ""
say "── PASO 2 · reinstall fresh (lock v2 = única verdad) · escalada si el store está dañado"
say "$E"
cd "$FE" || exit 1
pn install --frozen-lockfile || { say "✗ install falló — salida arriba"; exit 1; }
PRD=$(ls -d node_modules/.pnpm/@vitejs+plugin-react@4.7.0* 2>/dev/null | head -1)
RR="$PRD/node_modules/@vitejs/plugin-react/dist/refresh-runtime.js"
if [ ! -f "$RR" ]; then
  say "⚠ archivo ausente tras install limpio → rama de escalada: store dañado"
  say "  pnpm store prune (huérfanos) + segundo intento"
  pn store prune || true
  rm -rf node_modules || true
  pn install --frozen-lockfile || { say "✗ segundo install falló — reportá esto tal cual"; exit 1; }
  PRD=$(ls -d node_modules/.pnpm/@vitejs+plugin-react@4.7.0* 2>/dev/null | head -1)
  RR="$PRD/node_modules/@vitejs/plugin-react/dist/refresh-runtime.js"
fi
[ -f "$RR" ] || { say "✗ refresh-runtime.js AUSENTE tras DOS installs limpios — store corrupto: borrá la carpeta del store (pnpm store path) y repetí. Reportá esto tal cual."; exit 1; }
say "✓ refresh-runtime.js presente ($(wc -c < "$RR") bytes) en ${PRD##*/.pnpm/}"

say ""
say "── PASO 3 · smoke del ARTEFACTO (el gate que faltaba): ABRIR el sitio"
say "$E"
# arranque por BIN DIRECTO (el camino que funciona en MINGW64: 1021ms probado por
# el propietario); el wrapper `pnpm run dev` puede tragarse la salida en background.
# Orden: vite/bin/vite.js (entry JS real, portable) → shim sh → shim cmd (Windows).
VITE_ENTRY="$FE/node_modules/vite/bin/vite.js"
VITE_SH="$FE/node_modules/.bin/vite"
VITE_CMD="$FE/node_modules/.bin/vite.cmd"
if [ -f "$VITE_ENTRY" ]; then
  say "ℹ arrancando dev por bin directo: node vite/bin/vite.js (entry real)"
  : > /tmp/rd_vite.out
  ( cd "$FE" && exec node "$VITE_ENTRY" ) > /tmp/rd_vite.out 2>&1 &
  DEVPID=$!
elif [ -f "$VITE_SH" ]; then
  say "ℹ arrancando dev por shim: node_modules/.bin/vite"
  : > /tmp/rd_vite.out
  ( cd "$FE" && exec "$VITE_SH" ) > /tmp/rd_vite.out 2>&1 &
  DEVPID=$!
elif [ -f "$VITE_CMD" ]; then
  say "ℹ arrancando dev por shim cmd (Windows): vite.cmd"
  : > /tmp/rd_vite.out
  ( cd "$FE" && cmd //c "$VITE_CMD" ) > /tmp/rd_vite.out 2>&1 &
  DEVPID=$!
else
  say "✗ no encuentro vite (ni bin/vite.js ni .bin/vite) — el install quedó a medias; repetí desde el PASO 2"
  exit 1
fi
# H-19: detección por SONDEO de puertos (jamás parseo de logs — H-19 nació
# del log vacío del wrapper en MINGW64: 60s esperando un banner que nunca llegó)
URL=""
for i in $(seq 1 45); do
  sleep 2
  for P in $(seq 5173 5187); do
    if curl -s -o /dev/null --max-time 1 "http://localhost:$P/" 2>/dev/null; then URL="http://localhost:$P"; break; fi
  done
  [ -n "$URL" ] && break
done
if [ -z "$URL" ]; then
  say "✗ dev server no responde en 5173..5187 tras 90s — diagnósticos:"
  say "  · proceso: $(kill -0 $DEVPID 2>/dev/null && echo "vivo (pid $DEVPID)" || echo "muerto")"
  [ -s /tmp/rd_vite.out ] && { say "  · stdout/stderr del server:"; sed 's/^/    /' /tmp/rd_vite.out | tail -12; } || say "  · stdout vacío (el server murió sin hablar)"
  say "  · puertos node escuchando:"; (ss -ltnp 2>/dev/null || netstat -ano 2>/dev/null) | grep -E ":(517[3-9]|518[0-7])" | sed 's/^/    /' || say "    (ninguno)"
  exit 1
fi
P="${URL##*:}"
say "ℹ dev server en $URL (pid $DEVPID, puerto $P)"
sleep 3
CODE=$(curl -s -o /tmp/rd_rr.txt -w '%{http_code}' "$URL/@react-refresh" 2>/dev/null)
CODE2=$(curl -s -o /tmp/rd_root.html -w '%{http_code}' "$URL/" 2>/dev/null)
say "ℹ GET /@react-refresh → $CODE ($(wc -c < /tmp/rd_rr.txt) bytes) · GET / → $CODE2 ($(wc -c < /tmp/rd_root.html) bytes)"
[ "$CODE" = "200" ] && [ "$CODE2" = "200" ] || { say "✗ smoke falló ($CODE/$CODE2) — dev arriba pero transform erróneo; tail:"; sed 's/^/    /' /tmp/rd_vite.out | tail -8; exit 1; }
say "✓ SMOKE VERDE: /@react-refresh 200 (runtime de HMR carga — el archivo del ENOENT) y / 200 (el sitio abre)"

# server abajo: un install futuro con el server vivo es el fallo que curamos
if command -v powershell >/dev/null 2>&1; then
  TP=$(powershell -NoProfile -Command "(Get-NetTCPConnection -LocalPort $P -State Listen -ErrorAction SilentlyContinue).OwningProcess" 2>/dev/null | tr -d '\r' | grep -E '^[0-9]+$' | head -3) || true
  for pid_ in $TP; do powershell -NoProfile -Command "Stop-Process -Id $pid_ -Force" 2>/dev/null || true; done
else
  kill "$DEVPID" 2>/dev/null || true
  pkill -P "$DEVPID" 2>/dev/null || true
  command -v ss >/dev/null 2>&1 && { TP=$(ss -ltnp 2>/dev/null | grep -E ":$P[[:space:]]" | grep -oE 'pid=[0-9]+' | grep -oE '[0-9]+' | sort -u | head -3); for pid_ in $TP; do kill "$pid_" 2>/dev/null || true; done; } || true
fi
sleep 2
if curl -s -o /dev/null --max-time 2 "$URL/" 2>/dev/null; then
  say "⚠ el puerto $P sigue ocupado — cerralo (Ctrl+C en la ventana del dev o Task Manager → node.exe) antes de correr otro arnés"
else
  say "✓ dev server abajo (puerto $P libre)"
fi

say ""
say "── PASO 4 · cierre"
say "$E"
say "✓ REPARAR-DEV COMPLETO · diagnóstico: $VEREDICTO → curado · install fresh del lock v2 · sitio ABRE (200/200)"
say "ℹ arrancá su sitio como siempre: cd club-platform-castillo_country_club/frontend && pnpm dev"
say "  estado para el siguiente arnés: remoto 7fe1a1b · BASE v9.64 (post-décima)"
