#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# CI-WAIT.sh · waiter del CI a prueba de rate-limit (lección S57)
#
# EL DEFECTO QUE SALDA: el PASO 2 de los APLICAR-00XX preguntaba
# api.github.com desde tu IP sin token (quota 60/hr compartida con
# todo lo que sale de tu red). Un 403 rate-limit era tragado como
# "sin-run" → 10 min de "esperando que arranque el run…" → timeout
# mentiroso aunque el run estuviera corriendo (sucedido real con el
# 0095: el run #112 salió VERDE mientras el waiter decía timeout).
#
# EL ARREGLO — 3 rutas, en este orden:
#   RUTA 1 (gate)   shields.io/github/check-runs/<repo>/<SHA>.json
#                   → consulta la API GitHub con LA QUOTA DE SHIELDS,
#                   no la tuya, y está keyed POR SHA (inmutable: nunca
#                   cache del run anterior, unlike el badge de rama).
#                   passing | failing | pending | no status.
#   RUTA 2 (info)   api.github.com runs?head_sha= SOLO para decorar
#                   (número de run + URL). Si 403: lo DICE en voz alta
#                   y sigue — nunca se confunde con "sin-run".
#   RUTA 3 (manual) URLs para abrir a mano si todo lo demás calla.
#
# Uso:   bash CI-WAIT.sh [SHA]     (default: HEAD)
# Sale:  0 = VERDE · 1 = ROJO/timeout (mensaje dice cuál)
# Probado contra el repo real: db3e69b → passing (run #112 VERDE)
# y 39a6789 → failing (run #111 ROJO, test negativo).
# ════════════════════════════════════════════════════════════════════════
set -u

REPO='AnSoMo28/MCPBoardofDirectors'
RAMA='audit/p2c3'

SHA=${1:-$(git rev-parse HEAD 2>/dev/null)}
[ -n "$SHA" ] || { printf '✗ no pude resolver el SHA (pasalo como arg)\n' >&2; exit 1; }
SHA=$(git rev-parse "$SHA" 2>/dev/null || printf '%s' "$SHA")   # normaliza a full

CHECKS_URL="https://github.com/$REPO/commit/$SHA/checks"

verde()  { printf '✓ %s\n' "$*"; }
rojo()   { printf '✗ %s\n' "$*" >&2; }

# ── RUTA 2 · decorado: número de run + URL (NO es el gate) ──────────────
run_info() {
  python3 - "$SHA" <<'PYEOF' 2>/dev/null || printf 'API-rate-limited|-'
import json, sys, urllib.request
try:
    u = f"https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha={sys.argv[1]}&per_page=10"
    req = urllib.request.Request(u, headers={"User-Agent": "ci-wait"})
    with urllib.request.urlopen(req, timeout=15) as r:
        d = json.load(r)
    rs = [x for x in d.get("workflow_runs", []) if x.get("head_branch") == "audit/p2c3"]
    if not rs:
        print("sin-run|-"); raise SystemExit
    x = rs[0]
    print(f'#{x["run_number"]}|{x["html_url"]}')
except Exception:
    print("API-rate-limited|-")   # se DICE, no se disfraza de "sin-run"
PYEOF
}

# ── RUTA 1 · el gate: shields por SHA (quota de ellos, keyed inmutable) ─
shields_estado() {
  curl -sS --max-time 20 "https://img.shields.io/github/check-runs/$REPO/$SHA.json" 2>/dev/null \
    | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get("message","sin-dato"))
except Exception: print("sin-dato")' 2>/dev/null || printf 'sin-dato'
}

printf '══ CI-WAIT · %s @ %s · gate: shields.io por SHA (inmune a rate-limit) ══\n' "$REPO" "${SHA:0:12}"

i=1
while [ "$i" -le 20 ]; do
  E=$(shields_estado)
  case "$E" in
    passing)
      INFO=$(run_info); RN=${INFO%%|*}; URL=${INFO#*|}
      verde "CI VERDE (passing por SHA ${SHA:0:12})"
      [ "$RN" != "API-rate-limited" ] && [ "$RN" != "sin-run" ] \
        && printf '  · run %s · %s\n' "$RN" "$URL" \
        || printf '  · run #: API de tu IP limitada — abrí %s\n' "$CHECKS_URL"
      printf '  · detalle por job y números de gates: logs del run (o CI-LOCAL.sh pre-push)\n'
      exit 0 ;;
    failing)
      INFO=$(run_info); RN=${INFO%%|*}; URL=${INFO#*|}
      rojo "CI ROJO (failing por SHA ${SHA:0:12})"
      [ "$RN" != "API-rate-limited" ] && [ "$RN" != "sin-run" ] \
        && printf '  · run %s · %s\n' "$RN" "$URL" >&2 \
        || printf '  · %s\n' "$CHECKS_URL" >&2
      rojo "NO revertir a ciegas: abrí el run, mirá qué job rompió y pega la salida"
      exit 1 ;;
    "ref or repo not found")
      printf '%d/20 · shields no ve ese SHA en el repo — ¿typo? (recién pusheado puede tardar un instante en indexarse)…\n' "$i" ;;
    pending|"no status"|sin-dato)
      printf '%d/20 · %s (el run puede estar en cola o recién arrancando)…\n' "$i" "$E" ;;
    *)
      printf '%d/20 · shields devolvió "%s" — reintando…\n' "$i" "$E" ;;
  esac
  sleep 30
  i=$((i+1))
done

rojo "timeout 10 min con el gate accesible (estado final: $E)"
printf '  · checks del commit: %s\n  · actions de la rama:  https://github.com/%s/actions?query=branch%%3A%s\n' "$CHECKS_URL" "$REPO" "${RAMA//\//%2F}" >&2
exit 1
