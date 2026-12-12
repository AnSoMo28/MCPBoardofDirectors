#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# MERGE-H4-v3.sh — el merge de la era visible: audit/p2c3 → master
# (H-4 TERCERA ventana: la FASE 2 DEL FRONTEND completa, 0093→0099 —
# panel de confianza · pruebas · costos · HITL sellado · el guardian
# que lee el MISMO gobierno — sube a master con el FF puro de las
# dos ventanas anteriores, desde el estado que dejó la segunda
# ventana: master @ 1e1c396 · v9.42 G48).
#
# v3 CAMBIO vs v2 (que subió 6.5+6.6 · run #109 verde sobre master):
#   · ANCLAS DE ERA NUEVAS — la fuente debe ser v9.49 (G49, Fase 2
#     COMPLETA) con sus hechos vivos: las tres pantallas trust/
#     (panel · pruebas · costos), el sello HITL de 2.4, G-GOV-03 en
#     el manifest, ADR-0028 y la G49 de 2.5. Y master debe ser
#     EXACTAMENTE v9.42 (el estado post-segunda-ventana): cualquier
#     otra cosa es movimiento externo y se aborta con diagnóstico.
#   · YA-APLICADO idempotente — si master ya está en el acta, sale
#     limpio (exit 0) diciendo dónde ver el run.
#   · El CI se pesca por head_sha FILTRANDO head_branch == master:
#     el MISMO sha (9b0f3ea) ya corrió como run #116 sobre
#     audit/p2c3 — sin el filtro el arnés celebraría con el run
#     equivocado.
#   · FF local VERIFICADO (endurecido tras E2E): un master local
#     adelantado (con commits propios ENCIMA del acta) hace que
#     'merge --ff-only' exit 0 sin mover nada ("already up to
#     date") — el arnés ahora exige master local == acta ANTES de
#     pushear; si no calza, aborta con diagnóstico (jamás reset
#     --hard automático). El reintento de un push fallido (master
#     local ya en el acta) sigue fluyendo sin fusión.
#
# Nada de force-push: si algo no calza, ABORTA y master queda intacto.
#
# v3 · PROBADO POR EJECUCIÓN EN SANDBOX contra espejo local del repo
# público real — matriz E2E 23/23: happy FF+push (master remoto == acta
# tras el push · vuelta a audit/p2c3 · entra al polling) · ya-aplicado
# idempotente · no-FF (master remoto movido) · master local ADELANTADO
# (commits propios encima del acta — el caso que un 'ff-only' exit-0
# tapaba con 'already up to date'; cazado por el E2E, blindado: se
# exige master local == acta ANTES de pushear) · master en otra
# versión · era incompleta (fuente v9.48) · árbol sucio · HEAD local
# atrás · rama equivocada · push fallido (remoto INTACTO) · CI rojo
# sobre master. La lógica del poll validada con 5 payloads sintéticos
# (el run #116 de audit/p2c3 JAMÁS se pesca como run de master).
# ════════════════════════════════════════════════════════════════════════
set -u

RAMA_FUENTE='audit/p2c3'
RAMA_DESTINO='master'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — master INTACTO · nada pusheado\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — la historia debe ser la que decimos)'
echo '══ MERGE-H4 v3 · Fase 2 completa (0093→0099) → master (fast-forward PURO · anclas de era) · probado-en-sandbox ══'

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P) || fail 'no pude resolver la ubicación del script'
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null) || fail "este archivo no vive dentro de un repo git ($SCRIPT_DIR)"
cd -- "$REPO_ROOT" || fail "no pude entrar a $REPO_ROOT"
ok "raíz resuelta desde la ubicación del script: $REPO_ROOT"

MAL=$(git status --porcelain | grep -vE '^\?\? ' || true)
[ -z "$MAL" ] || { printf '✗ árbol/índice sucios (tracked modificados):\n%s\n' "$MAL" >&2; fail 'commit/stash primero (estado A requerido)'; }
ok "estado A — índice limpio · tracked intactos"

git fetch origin "$RAMA_FUENTE" "$RAMA_DESTINO" >/dev/null 2>&1 || git fetch origin >/dev/null 2>&1 || fail 'fetch falló — ¿red?'
FUENTE=$(git rev-parse "origin/$RAMA_FUENTE" 2>/dev/null) || fail "origin/$RAMA_FUENTE no existe"
DESTINO=$(git rev-parse "origin/$RAMA_DESTINO" 2>/dev/null) || fail "origin/$RAMA_DESTINO no existe"
ok "origin/$RAMA_FUENTE @ ${FUENTE:0:12} · origin/$RAMA_DESTINO @ ${DESTINO:0:12}"

# ── (0) ya aplicado — idempotente, sale limpio ──
if [ "$DESTINO" = "$FUENTE" ]; then
  ok "master YA está en el acta de la era (${FUENTE:0:12}) — ventana ya aplicada, nada por hacer"
  echo "  · el run de CI sobre master (head ${FUENTE:0:12}) lo ves en la pestaña Actions"
  exit 0
fi

# ── (1) el workflow de la fuente dispara sobre master (0090, en la línea desde la primera ventana) ──
if git show "$FUENTE:.github/workflows/ci.yml" 2>/dev/null | grep -q "branches: \[audit/\*\*, master\]"; then
  ok "requisito H-4-pre ✓ el workflow dispara sobre master (0090 en la línea)"
else
  fail "el ci.yml de la fuente NO dispara sobre master — estado imposible post-0090"
fi

# ── (2) la fuente es la ERA FASE 2 COMPLETA (anclas dinámicas, no shas) ──
git show "$FUENTE:$CLUB/MASTER_BASE.md" 2>/dev/null | grep -q "Version: 9.49" \
  || fail "la fuente no está en v9.49 — la Fase 2 no está completa (¿falta el 0099? esta ventana sube la era ENTERA)"
ok "fuente = v9.49 (Fase 2 completa · G49)"

for ANCLA in "PANEL-2.1|$CLUB/frontend/src/features/trust/TrustPage.css" \
             "PRUEBAS-2.2|$CLUB/frontend/src/features/trust/pruebas/PruebasPage.css" \
             "COSTOS-2.3|$CLUB/frontend/src/features/trust/costos/CostosPage.css" \
             "HITL-SELLADO-2.4|$CLUB/backend/src/club_mcp/hitl/sello.py" \
             "ADR-0028-2.5|$CLUB/docs/decisions/ADR-0028-guardian-lee-gobierno.md" \
             "GUIA-G49|$CLUB/docs/GUIA-CONSOLIDADA-G49.md"; do
  NOMBRE=${ANCLA%%|*}; ARCHIVO=${ANCLA#*|}
  if git cat-file -e "$FUENTE:$ARCHIVO" 2>/dev/null; then
    ok "ancla de la era viva: $NOMBRE ($ARCHIVO)"
  else
    fail "ancla de la era AUSENTE en la fuente: $NOMBRE ($ARCHIVO) — la era no está completa en el tip"
  fi
done
if git show "$FUENTE:$CLUB/frontend/architecture.manifest.ts" 2>/dev/null | grep -q "G-GOV-03"; then
  ok "ancla de la era viva: GUARDIAN-LEE-GOBIERNO (G-GOV-03 en el manifest)"
else
  fail "ancla de la era AUSENTE: G-GOV-03 en architecture.manifest.ts — sin el 0099 esto no es la era"
fi

# ── (3) master es EXACTAMENTE el estado que dejó la segunda ventana ──
if git show "$DESTINO:$CLUB/MASTER_BASE.md" 2>/dev/null | grep -q "Version: 9.42"; then
  ok "master = v9.42 (G48 · el estado post-segunda-ventana — la era sube LIMPIA desde ahí)"
else
  V=$(git show "$DESTINO:$CLUB/MASTER_BASE.md" 2>/dev/null | grep -m1 -o "Version: 9\.[0-9]*" || echo '?')
  fail "master no está en v9.42 (reporta $V) — algo externo a las ventanas lo movió. Pegame 'git log --oneline -3 origin/master' y lo miramos"
fi

# ── (4) fast-forward PURO: master ancestro estricto de la fuente ──
if git merge-base --is-ancestor "$DESTINO" "$FUENTE"; then
  ADELANTE=$(git rev-list --count "$DESTINO..$FUENTE")
  ok "master ES ancestro estricto — FF PURO: $ADELANTE commits adelante, 0 divergencia, sin conflictos posibles"
  git log --oneline "$DESTINO..$FUENTE" | sed 's/^/    /'
else
  NO_EN_FUENTE=$(git rev-list --count "$FUENTE..$DESTINO")
  fail "master tiene $NO_EN_FUENTE commit(s) que NO están en $RAMA_FUENTE — YA NO es fast-forward. NO lo fuerzo: pegame esto y diseñamos el merge de verdad"
fi

# ── (5) HEAD local == fuente ──
LOCAL=$(git rev-parse HEAD 2>/dev/null) || fail 'no estoy sobre un commit'
RAMA_ACTUAL=$(git rev-parse --abbrev-ref HEAD)
[ "$RAMA_ACTUAL" = "$RAMA_FUENTE" ] || fail "rama actual $RAMA_ACTUAL ≠ $RAMA_FUENTE"
[ "$LOCAL" = "$FUENTE" ] || fail "HEAD local ${LOCAL:0:12} ≠ origin/$RAMA_FUENTE ${FUENTE:0:12} — git pull --ff-only primero"

secc 'PASO 1 · el fast-forward (master → acta de la era, push a origin)'

if git show-ref --verify --quiet "refs/heads/$RAMA_DESTINO"; then
  git checkout -q "$RAMA_DESTINO" || fail "no pude cambiarme a $RAMA_DESTINO local"
  if [ "$(git rev-parse HEAD)" = "$FUENTE" ]; then
    ok "master local ya está en el acta (reintento de un push fallido) — nada que fusionar"
  elif git merge --ff-only "$FUENTE" >/dev/null 2>&1 && [ "$(git rev-parse HEAD)" = "$FUENTE" ]; then
    : # FF aplicado — verificado implícitamente por la condición
  else
    EN=$(git rev-parse HEAD)
    git checkout -q "$RAMA_FUENTE"
    fail "master local quedó en ${EN:0:12} ≠ acta ${FUENTE:0:12} — el FF no aplica (divergió o quedó adelantado del acta; un 'already up to date' NO es éxito). NO toco nada: pegame 'git log --oneline -5 master' y lo resolvemos"
  fi
else
  git branch "$RAMA_DESTINO" "$FUENTE" >/dev/null 2>&1 || fail "no pude crear $RAMA_DESTINO local"
  git checkout -q "$RAMA_DESTINO" || fail "no pude cambiarme a $RAMA_DESTINO"
fi
ok "master local == ${FUENTE:0:12} (fast-forward puro VERIFICADO — sin commit de merge)"

git push origin "$RAMA_DESTINO" || { git checkout -q "$RAMA_FUENTE"; printf '✗ push falló — master local en %s pero el REMOTO está intacto\n' "${FUENTE:0:12}" >&2; printf '  reintenta: git checkout master && git push origin master\n  vuelve:    git checkout %s\n' "$RAMA_FUENTE" >&2; exit 1; }
git checkout -q "$RAMA_FUENTE"
ok "push origin master: ${DESTINO:0:12} → ${FUENTE:0:12} — LA FASE 2 ESTÁ EN LA LÍNEA PRINCIPAL"

REMOTO_MASTER=$(git ls-remote origin "refs/heads/$RAMA_DESTINO" 2>/dev/null | awk '{print $1}')
[ "$REMOTO_MASTER" = "$FUENTE" ] || fail "master remoto ${REMOTO_MASTER:0:12} ≠ acta ${FUENTE:0:12} — algo externo movió master"
ok "verificado: origin/master == acta de la era (${FUENTE:0:12}) — íntegro"

secc 'PASO 2 · CI sobre master por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado: run #117 sobre master (head ${FUENTE:0:12}) · 5/5 VERDE — las MISMAS cifras del #116 (es el mismo sha): pytest 1631 · consistency 13/13 v9.49 · guardian 15087 · lint 1542 · vitest 539"

PY=$(command -v python || command -v python3) || fail 'python no disponible'
POLL=$(mktemp) || fail 'mktemp falló'
trap 'rm -f "$POLL"' EXIT
cat > "$POLL" <<'PYEOF'
import json, sys, urllib.request
sha = sys.argv[1]
try:
    u = f"https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha={sha}&per_page=10"
    with urllib.request.urlopen(u, timeout=20) as r:
        d = json.load(r)
    rs = [x for x in d.get("workflow_runs", []) if x.get("head_branch") == "master"]
    if not rs:
        print("sin-run|-|-|-"); sys.exit(0)
    x = rs[0]
    print(f'{x["run_number"]}|{x["status"]}|{x.get("conclusion") or "-"}|{x["html_url"]}')
except Exception as e:
    print(f"error|{type(e).__name__}|-|-")
PYEOF

i=1
while [ "$i" -le 20 ]; do
  L="$("$PY" "$POLL" "$FUENTE")"
  RN=$(printf '%s' "$L" | cut -d'|' -f1); ST=$(printf '%s' "$L" | cut -d'|' -f2)
  CC=$(printf '%s' "$L" | cut -d'|' -f3); URL=$(printf '%s' "$L" | cut -d'|' -f4)
  if [ "$RN" = "sin-run" ] || [ "$RN" = "error" ]; then
    echo "$i/20 · esperando el run sobre master…"
  else
    echo "$i/20 · run #$RN (master) · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓✓ CI VERDE SOBRE MASTER — H-4 TERCERA VENTANA CERRADA ✓✓"
        echo "  · master @ ${FUENTE:0:12} == acta de la Fase 2 (FF puro, $ADELANTE commits:"
        echo "    0093→0099 con los fixes #110/#111 absorbidos en el camino)."
        echo "  · Lo que quedó en la línea principal — LA CARA VISIBLE DEL GOBIERNO:"
        echo "      — PANEL DE CONFIANZA (2.1 · ADR-0024): el badge con el acta de"
        echo "        arranque, las skills atestadas y la raíz Merkle — cada métrica"
        echo "        con su sha y el comando que la re-deriva."
        echo "      — PRUEBAS con recibo por número (2.2 · ADR-0025) y COSTOS con"
        echo "        MG-04 en vivo (2.3 · ADR-0026): ASR, pisos y la factura del"
        echo "        atacante, cada número con su evento del ledger."
        echo "      — HITL SELLADO (2.4 · ADR-0027): las 15 llamadas cross-agent"
        echo "        con la aprobación humana como recibo sobre arranque atestado."
        echo "      — EL GUARDIAN QUE LEE EL MISMO GOBIERNO (2.5 · ADR-0028):"
        echo "        12 checks G-* (a11y WCAG 2.2 AA · actas imprimibles con"
        echo "        recibos EXPANDIDOS · gobierno-consumido) — y la G49 viajando"
        echo "        en el árbol con la era cerrada."
        echo "  · La tesis de la era, cerrada EN la línea principal: el gobierno"
        echo "    no se PROMETE en master — se VE: cada número con su recibo,"
        echo "    verificable offline por cualquier tercero."
        echo "  · La ruta que la G49 deja abierta (decisión del propietario):"
        echo "      la junta USA el panel (BFF detrás de auth · el print de"
        echo "      actas como insumo de la reunión mensual) · DV-007 bundle"
        echo "      offline en el frontend · DV-008 muestreo en línea (con la"
        echo "      pantalla de costos para VER el precio antes de aprobar)."
        echo "  · estado para el siguiente arnés: master == audit/p2c3 @ ${FUENTE:0:7} · BASE v9.49 · job-name 1631 · guardian 15087 · vitest floor 539"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "✗ el MISMO sha pasó 5/5 como run #116 sobre audit/p2c3 — un rojo sobre master es ESTRUCTURAL (mismo árbol, otra rama): pegame la URL del run"
        echo "✗ master YA apunta al acta — NO revertir a ciegas"
        exit 1
      fi
    fi
  fi
  sleep 30
  i=$((i+1))
done
echo "✗ timeout 10 min — master ya está en el acta; revisá la pestaña Actions (head ${FUENTE:0:12}, rama master) y pegame el resultado"
exit 1
