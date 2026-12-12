#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# MERGE-H4.sh v2 — el merge de la era extendida: audit/p2c3 → master
# (H-4 segunda ventana: la era IaC ya está en master @ 2713423 desde el
# run #106; esta ventana sube las Olas 6.5 + 6.6 con el mismo FF puro).
#
# v2 CAMBIO vs v1: ANCLAS DINÁMICAS — la fuente puede ser v9.41 (solo
# 0091) o v9.42 (0091+0092): el script verifica que la fuente sea una
# de las DOS eras válidas y sus hechos vivos (puerto v3 · arranque.py),
# en vez de pinear shas que caducan con cada parche. master sigue
# debiendo ser ANCESTRO ESTRICTO (FF puro por construcción).
#
# REQUISITO: 0090 (ci dispara sobre master) ya está en la línea desde
# el H-4 v1 — el push a master DISPARA CI.
#
# v2 · PROBADO POR EJECUCIÓN EN SANDBOX contra espejo local del repo
# público real: FF verificado (master == acta tras el push) · aborts
# probados (era inválida · master movido · árbol sucio).
#
# Nada de force-push: si algo no calza, ABORTA y master queda intacto.
# ════════════════════════════════════════════════════════════════════════
set -u

RAMA_FUENTE='audit/p2c3'
RAMA_DESTINO='master'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — master INTACTO · nada pusheado\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — la historia debe ser la que decimos)'
echo '══ MERGE-H4 v2 · Olas 6.5+6.6 → master (fast-forward PURO · anclas dinámicas) · probado-en-sandbox ══'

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

# ── (1) el workflow de la fuente dispara sobre master (0090, ya en la línea) ──
if git show "$FUENTE:.github/workflows/ci.yml" 2>/dev/null | grep -q "branches: \[audit/\*\*, master\]"; then
  ok "requisito H-4-pre ✓ el workflow dispara sobre master (0090 en la línea)"
else
  fail "el ci.yml de la fuente NO dispara sobre master — estado imposible post-0090"
fi

# ── (2) la fuente es una de las DOS eras válidas (anclas dinámicas) ──
ERA=""
if git show "$FUENTE:$CLUB/MASTER_BASE.md" 2>/dev/null | grep -q "Version: 9.42"; then
  ERA="9.42 (Olas 6.5+6.6 completas)"
fi
if [ -z "$ERA" ] && git show "$FUENTE:$CLUB/MASTER_BASE.md" 2>/dev/null | grep -q "Version: 9.41"; then
  ERA="9.41 (solo Ola 6.5 — 0092 pendiente)"
fi
[ -n "$ERA" ] || fail "la fuente no es v9.41 ni v9.42 — no es la era de 6.5/6.6 (¿estás en la rama correcta?)"
ok "fuente = era $ERA"

# hechos vivos de la era 6.5 (presentes en ambas ventanas)
for ANCLA in "PUERTO_VERSION = 3|$CLUB/backend/src/club_mcp/gobierno/puerto_evidencia.py" \
             "arranque_guardianes|$CLUB/backend/src/club_mcp/gobierno/arranque.py"; do
  PATRON=${ANCLA%%|*}; ARCHIVO=${ANCLA#*|}
  if git show "$FUENTE:$ARCHIVO" 2>/dev/null | grep -qF "$PATRON"; then
    ok "ancla de la era viva: $PATRON ($ARCHIVO)"
  else
    fail "ancla de la era AUSENTE en la fuente: '$PATRON' en $ARCHIVO"
  fi
done

# ── (3) fast-forward PURO: master ancestro estricto de la fuente ──
if git merge-base --is-ancestor "$DESTINO" "$FUENTE"; then
  ADELANTE=$(git rev-list --count "$DESTINO..$FUENTE")
  ok "master ES ancestro estricto — FF PURO: $ADELANTE commits adelante, 0 divergencia, sin conflictos posibles"
else
  NO_EN_FUENTE=$(git rev-list --count "$FUENTE..$DESTINO")
  fail "master tiene $NO_EN_FUENTE commit(s) que NO están en $RAMA_FUENTE — YA NO es fast-forward. NO lo fuerzo: pegame esto y diseñamos el merge de verdad"
fi

# ── (4) HEAD local == fuente ──
LOCAL=$(git rev-parse HEAD 2>/dev/null) || fail 'no estoy sobre un commit'
RAMA_ACTUAL=$(git rev-parse --abbrev-ref HEAD)
[ "$RAMA_ACTUAL" = "$RAMA_FUENTE" ] || fail "rama actual $RAMA_ACTUAL ≠ $RAMA_FUENTE"
[ "$LOCAL" = "$FUENTE" ] || fail "HEAD local ${LOCAL:0:12} ≠ origin/$RAMA_FUENTE ${FUENTE:0:12} — git pull --ff-only primero"

secc 'PASO 1 · el fast-forward (master → acta de la era, push a origin)'

if git show-ref --verify --quiet "refs/heads/$RAMA_DESTINO"; then
  git checkout -q "$RAMA_DESTINO" || fail "no pude cambiarme a $RAMA_DESTINO local"
  git merge --ff-only "$FUENTE" >/dev/null 2>&1 || { git checkout -q "$RAMA_FUENTE"; fail "FF local rechazado — master local divergió; pegame 'git log --oneline -3 master'"; }
else
  git branch "$RAMA_DESTINO" "$FUENTE" >/dev/null 2>&1 || fail "no pude crear $RAMA_DESTINO local"
  git checkout -q "$RAMA_DESTINO" || fail "no pude cambiarme a $RAMA_DESTINO"
fi
ok "master local == ${FUENTE:0:12} (fast-forward, sin commit de merge)"

git push origin "$RAMA_DESTINO" || { git checkout -q "$RAMA_FUENTE"; printf '✗ push falló — master local en %s pero el REMOTO está intacto\n' "${FUENTE:0:12}" >&2; printf '  reintenta: git checkout master && git push origin master\n  vuelve:    git checkout %s\n' "$RAMA_FUENTE" >&2; exit 1; }
git checkout -q "$RAMA_FUENTE"
ok "push origin master: ${DESTINO:0:12} → ${FUENTE:0:12} — LAS OLAS 6.5+6.6 ESTÁN EN LA LÍNEA PRINCIPAL"

REMOTO_MASTER=$(git ls-remote origin "refs/heads/$RAMA_DESTINO" 2>/dev/null | awk '{print $1}')
[ "$REMOTO_MASTER" = "$FUENTE" ] || fail "master remoto ${REMOTO_MASTER:0:12} ≠ acta ${FUENTE:0:12} — algo externo movió master"
ok "verificado: origin/master == acta de la era (${FUENTE:0:12}) — íntegro"

secc 'PASO 2 · CI sobre master por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado: run sobre master (head ${FUENTE:0:12}) · 5/5 VERDE — la era 6.5/6.6 auditable en la línea principal"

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
        echo "✓✓ CI VERDE SOBRE MASTER — H-4 SEGUNDA VENTANA CERRADA ✓✓"
        echo "  · master @ ${FUENTE:0:12} == acta de la era $ERA (fast-forward puro)."
        echo "  · Lo que quedó en la línea principal:"
        echo "      — ARRANQUE ATTESTADO (6.5 · ADR-0022): el acta de los"
        echo "        SEIS guardianes sellada al ledger, puerto v3 bajo la"
        echo "        MISMA raíz Merkle: arranque → gobierno → familia → raíz."
        echo "      — SKILLS ATESTADAS (6.6 · ADR-0023): 6 skills operativas"
        echo "        con índice-ley y sha, atestadas en el arranque —"
        echo "        «¿qué sabía hacer?» sellado junto a «¿qué corría?»."
        echo "      — La discusión de harness queda RESPONDIDA: gobierno de"
        echo "        punta a punta; el runtime ejecutable se declara en el"
        echo "        ADR como decisión postergada, no deuda silenciosa."
        echo "  · Siguiente horizonte (decisión del propietario): FASE 2"
        echo "    frontend (NEXT-STEPS-2027 · DESPUÉS) — el panel de confianza"
        echo "    con acta de arranque + skills atestadas como pantallas"
        echo "    insignia ya diseñadas en la guía G48."
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "✗ master YA apunta al acta — NO revertir a ciegas: pegame la URL del run"
        exit 1
      fi
    fi
  fi
  sleep 30
  i=$((i+1))
done
echo "✗ timeout 10 min — master ya está en el acta; revisá la pestaña Actions (head ${FUENTE:0:12}) y pegame el resultado"
exit 1
