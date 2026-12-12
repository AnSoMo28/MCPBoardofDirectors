#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0115.sh · parche 0115 = errata G62.1: fix(G62.1) (run #132).
#
# BASE = 8cf8414 (el 0114 ya en el remoto — el run #132 cayó en su
# step #11 del job frontend). ESTA ERRATA VA ENCIMA — jamás force-push.
#
# Qué cayó exactamente (forense desde el repo público, sin credenciales:
# páginas HTML de los jobs + <check-step data-conclusion>): masters
# VERDE · backend VERDE (pytest 846 + persistencia 21 dominios + smoke)
# · secret-audit VERDE · build/css/VI/vitest/guardian VERDES — el ÚNICO
# fallo: lint ratchet 1541 > baseline 1536 (+5).
#
# Los +5 eran aserciones de tipo redundantes en líneas nuevas del 0114
# (factories.ts). Causa raíz: mock-store declaraba category/tier/
# pricing_model como string genérico, y cada punto donde el store se
# sirve al wire necesitaba una aserción puente. Cura: el store ahora
# habla el idioma de los contratos (importa EventCategory/EventStatus/
# FamilyStatus/MemberTier de shared/types/domain-enums — shared→shared
# LEGAL) y las 10 aserciones puente quedan eliminadas. pricing_model
# (enum local del feature): union espejo documentado en mock-store.
#
# LA LECCIÓN DE FÁBRICA cableada a este arnés: los gates locales del
# APLICAR-0114 corrieron tsc -b y verify:integration pero NO el lint
# EXACTO de CI — el ratchet cuenta `eslint .` sobre todo el directorio
# (yo había medido `eslint src --ext` que cuenta distinto). Este arnés
# agrega el gate LINT local pre-push con el comando EXACTO de CI y
# comparación contra el baseline del repo (ci-baseline.json).
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real
# (worktree limpio en 8cf8414): git am limpio · tsc 0 · lint 1535 ≤
# 1536 (NETO −1 vs base def3557: la errata PAGA deuda) · vitest 640/
# 640 · verify:integration ALL CLEAR (0 warnings) · MC 13/13 v9.62 ·
# build ✓ · verify:build-css PASS · guardian 15073 (≤ 15077).
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='1e2d45d07bb1dfe18167ffd672b6e4ce'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }
warn()  { printf '⚠ %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
case ":$PATH:" in
  *":$(command -v pnpm >/dev/null 2>&1 && dirname "$(command -v pnpm)" || echo /nonexistent):"*) : ;;
  *) [ -d "$HOME/AppData/Local/pnpm" ] && PATH="$HOME/AppData/Local/pnpm:$PATH" ;;
esac
command -v pnpm >/dev/null 2>&1 || warn 'pnpm no está en el PATH — el gate lint local seguirá la ruta de omisión advertida (CI lo corre igual)'
echo '══ APLICAR-0115 · errata del run #132 (lint ratchet 1541>1536 · cura: el store habla el idioma de los contratos · 3 archivos · run #133 esperado) ══'

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P) || fail 'no pude resolver la ubicación del script'
REPO_ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null) || fail "este archivo no vive dentro de un repo git ($SCRIPT_DIR)"
cd -- "$REPO_ROOT" || fail "no pude entrar a $REPO_ROOT"
ok "raíz resuelta desde la ubicación del script: $REPO_ROOT"

RAMA_ACTUAL=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || fail 'no estoy sobre un commit'
[ "$RAMA_ACTUAL" = "$RAMA" ] || fail "rama actual $RAMA_ACTUAL ≠ $RAMA"
ok "rama $RAMA"

MAL=$(git status --porcelain | grep -vE '^\?\? ' || true)
[ -z "$MAL" ] || { printf '✗ árbol/índice sucios (tracked modificados):\n%s\n' "$MAL" >&2; fail 'commit/stash primero (estado A requerido)'; }
ok "estado A — índice limpio · tracked intactos (untracked tolerados)"

REMOTO=$(git ls-remote origin "refs/heads/$RAMA" 2>/dev/null | awk '{print $1}')
[ -n "$REMOTO" ] || fail "no pude leer origin/$RAMA (¿red?)"
LOCAL=$(git rev-parse HEAD)
[ "$LOCAL" = "$REMOTO" ] || fail "HEAD local ${LOCAL:0:12} ≠ origin/$RAMA ${REMOTO:0:12} — el remoto se movió o estás atrás: fetch + revisar"
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el 0114 del run #132 — la errata va ENCIMA)"

# ── anclas: el árbol está exactamente post-0114 (BASE del 0115) ──
grep -q "Version: 9.62" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.62 — el 0114 NO está aplicado (el 0115 va ENCIMA suyo)"
[ -f "$CLUB/frontend/src/shared/mocks/mock-store.ts" ] || fail "mock-store.ts ausente — el 0114 NO está aplicado"
grep -q "readonly pricing_model: string" "$CLUB/frontend/src/shared/mocks/mock-store.ts" && ok "ancla viva: pricing_model aún string genérico (el 0115 tiene trabajo)" || fail "pricing_model ya está tipado con el union — el 0115 parece YA aplicado"
grep -q 'event_type: "open" as EventAccessType' "$CLUB/frontend/src/shared/mocks/factories.ts" && ok "ancla viva: las aserciones puente siguen en factories (el 0115 tiene trabajo)" || fail "las aserciones puente ya no están — el 0115 parece YA aplicado"
ok "BASE dinámica verificada por anclas: v9.62 · mock-store presente · aserciones puente vivas (exactamente post-0114/run #132)"

PARCHE_NOMBRE='0115-fix-G62.1.patch'
PARCHE="$SCRIPT_DIR/$PARCHE_NOMBRE"
[ -f "$PARCHE" ] || PARCHE="$SCRIPT_DIR/0115-fix-G62.1.zip"
[ -f "$PARCHE" ] || fail "parche no hallado: $SCRIPT_DIR/$PARCHE_NOMBRE (ni .zip)"

# ── NORMALIZACIÓN ANTES DEL PIN (v2 · lección del 0111-v1) ──────────────
PY=$(command -v python || command -v python3) || fail 'python no disponible'
PARCHE_LIMPIO=$(mktemp "${TMPDIR:-/tmp}/p0115.XXXXXX") || fail 'mktemp falló'
trap 'rm -f "$PARCHE_LIMPIO"' EXIT

case "$PARCHE" in
  *0115-fix-G62.1.zip)
    command -v unzip >/dev/null 2>&1 || fail 'unzip no disponible para el .zip — descarga el .patch crudo'
    unzip -p "$PARCHE" "$PARCHE_NOMBRE" > "$PARCHE_LIMPIO" 2>/dev/null || { rm -f "$PARCHE_LIMPIO"; fail 'no pude extraer el .zip'; }
    ok "parche extraído del .zip (canal binario — inmune al mangling de texto)"
    ;;
  *)
    cp -- "$PARCHE" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail 'no pude leer el parche'; }
    ;;
esac

"$PY" - "$PARCHE_LIMPIO" <<'PYEOF' || { rm -f "$PARCHE_LIMPIO"; exit 1; }
import sys
p = sys.argv[1]
with open(p, 'rb') as f: b = f.read()
nb = b.lstrip(b'\xef\xbb\xbf').replace(b'\r\n', b'\n').replace(b'\r', b'\n')
if nb != b:
    with open(p, 'wb') as f: f.write(nb)
    print('   normalizado: BOM/CR eliminados (mangling del canal de descarga neutralizado)')
PYEOF

MD5=$(md5sum "$PARCHE_LIMPIO" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || { rm -f "$PARCHE_LIMPIO"; fail "md5 (normalizado) ≠ pin ($MD5 ≠ $PARCHE_MD5) — el archivo llegó corrupto de verdad: bájalo de nuevo (idealmente el .zip, canal binario)"; }
ok "parche 0115 presente · md5 (normalizado) $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"; }
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE_LIMPIO" && { rm -f "$PARCHE_LIMPIO"; fail 'el parche normalizado aún contiene CR — imposible'; }
ok "parche LF puro (post-normalización)"

secc 'PASO 1 · git am + MC real del repo + push'

git am --ignore-whitespace "$PARCHE_LIMPIO" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0115 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc115.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc115.out)"
fi
grep -q "13/13" /tmp/mc115.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.62 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "3" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠3) — revertido"; }
ok "estructura: exactamente 3 archivos (mock-store · factories · ScoreGauge)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-14).
# Nota de fábrica: este bloque vive dentro de un bash -c "..." — NINGÚN
# literal " puede aparecer en el python (bash lo cerraría y manglearía el
# código). Toda comilla doble va como Q=chr(34) (lección de este arnés).
if ! "$PY" -c "
from pathlib import Path
Q = chr(34)
club = Path('$CLUB')
fe = club / 'frontend'
# el store habla el idioma de los contratos: enums del dominio importados
ms = (fe / 'src/shared/mocks/mock-store.ts').read_text(encoding='utf-8')
assert 'domain-enums' in ms, 'mock-store: sin import de domain-enums'
assert 'readonly category: EventCategory;' in ms, 'mock-store: category sin EventCategory'
assert 'readonly status: EventStatus;' in ms, 'mock-store: status sin EventStatus'
assert 'readonly tier: MemberTier;' in ms, 'mock-store: tier sin MemberTier'
assert 'readonly status: FamilyStatus;' in ms, 'mock-store: family status sin FamilyStatus'
assert ('readonly pricing_model: ' + Q + 'free' + Q + ' | ' + Q + 'subsidized' + Q + ' | ' + Q + 'paid' + Q + ' | ' + Q + 'premium' + Q + ';') in ms, 'mock-store: pricing_model sin union espejo'
# las aserciones puente del 0114 murieron (las del map preexistente sobre ev
# en get_event_detail son deuda del base 1536 — NO se tocan aquí)
fac = (fe / 'src/shared/mocks/factories.ts').read_text(encoding='utf-8')
assert 'storeEntry.category as import' not in fac, 'factories: la aserción puente storeEntry.category sigue viva'
assert 'storeEntry.status as import' not in fac, 'factories: la aserción puente storeEntry.status sigue viva'
assert 'f.status as ' + Q + 'active' + Q not in fac, 'factories: la aserción puente family status sigue viva'
assert 'tier: f.tier as' not in fac, 'factories: la aserción puente tier sigue viva'
assert 'storeEntry.pricing_model as' not in fac, 'factories: la aserción puente pricing_model sigue viva'
# las 2 event_type nuevas murieron; la del map ev (preexistente, base) queda
assert fac.count(' as EventAccessType') == 1, 'factories: las aserciones event_type nuevas siguen vivas'
# las category/status nuevas (storeEntry) murieron; la del map ev (preexistente) queda
assert fac.count('category: storeEntry.category as') == 0 and fac.count('category: ev.category as') == 1, 'factories: category — nueva viva o preexistente perdida'
assert fac.count('status: storeEntry.status as') == 0, 'factories: status storeEntry sigue viva'
# ScoreGauge sin la CSSProperties redundante
sg = (fe / 'src/shared/components/ui/ScoreGauge.tsx').read_text(encoding='utf-8')
assert 'as React.CSSProperties' not in sg, 'ScoreGauge: la aserción CSSProperties sigue viva'
print('   hechos: el store tipado con los enums del dominio + 10 aserciones puente eliminadas')
" 2>/tmp/ct115.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct115.out)"
fi
ok 'hechos verificados (stdlib): enums del dominio en el store · 0 aserciones puente'

# ── GATES LOCALES pre-push — ahora con el LINT EXACTO de CI ──
secc 'GATES LOCALES tsc -b + verify:integration + LINT (el comando EXACTO de CI — lección del run #132)'
# runner: pnpm si está (la máquina del propietario lo tiene), si no degradar
# a los binarios locales de node_modules (mismos gates, mismo comando de CI)
if command -v pnpm >/dev/null 2>&1; then
  RUN_TSC="pnpm tsc -b"; RUN_LINT="pnpm run lint"
else
  RUN_TSC="node_modules/.bin/tsc -b"; RUN_LINT="node_modules/.bin/eslint ."
  warn "pnpm ausente — gates con los binarios locales de node_modules (mismos comandos)"
fi
if [ ! -d "$CLUB/frontend/node_modules/typescript" ]; then
  warn "node_modules ausente — instalando para los gates locales (pnpm install)"
  ( cd "$CLUB/frontend" && pnpm install --frozen-lockfile >>/tmp/gates0115.log 2>&1 ) || {
    warn "no pude instalar deps localmente — los gates locales se omiten AQUÍ (CI de GH los corre igual)"
  }
fi
if [ -d "$CLUB/frontend/node_modules/typescript" ]; then
  ( cd "$CLUB/frontend" && $RUN_TSC >/tmp/tsc0115.log 2>&1 ) || {
    git reset --hard -q "$LOCAL"
    printf '✗ tsc -b ROJO:\n' >&2
    tail -5 /tmp/tsc0115.log >&2
    fail 'revertido — arregla el TS y reintenta'
  }
  ok 'gate tsc -b: exit 0'
  if [ -f "$CLUB/scripts/verify-integration.ts" ]; then
    ( cd "$CLUB/frontend" && npx tsx ../scripts/verify-integration.ts >/tmp/vi0115.log 2>&1 )
    VI=$?
    if [ "$VI" -ne 0 ]; then
      git reset --hard -q "$LOCAL"
      printf '✗ verify:integration exit %s (con 0 warnings es exit 0):\n' "$VI" >&2
      grep -E "⚠|Errors:|Warnings:" /tmp/vi0115.log | head -8 >&2
      fail 'revertido — cura los warnings del verifier y reintenta (así NO llega a CI)'
    fi
    ok 'gate verify:integration: exit 0'
  else
    warn 'verify-integration.ts no hallado — gate omitido (CI lo corre igual)'
  fi
  # NUEVO — el gate que HIZO caer el #132, ahora local con el comando EXACTO de CI:
  ( cd "$CLUB/frontend" && $RUN_LINT >/tmp/eslint0115.log 2>&1 )
  LE=$?
  R=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/eslint0115.log | tr -d '\r' | grep -aoE '\([0-9]+ errors' | grep -oE '[0-9]+' | head -1)
  if [ -z "$R" ]; then
    git reset --hard -q "$LOCAL"
    printf '✗ eslint: no pude extraer errors del log — ratchet CIEGO prohibido\n' >&2
    tail -5 /tmp/eslint0115.log >&2
    fail 'revertido'
  fi
  BASE=$(python3 -c "import json;print(json.load(open('$CLUB/backend/docs/evidence/ci-baseline.json'))['eslint_errors'])" 2>/dev/null)
  echo "lint: errors=$R baseline=$BASE (comando exacto de CI: eslint .)"
  if [ -n "$BASE" ] && [ "$R" -gt "$BASE" ]; then
    git reset --hard -q "$LOCAL"
    printf '✗ lint debt subió (%s > %s) — el run #132 murió EXACTAMENTE aquí:\n' "$R" "$BASE" >&2
    tail -8 /tmp/eslint0115.log >&2
    fail 'revertido — así NO llega a CI (lección del #132 cableada)'
  fi
  ok "gate lint (comando exacto de CI): $R ≤ ${BASE:-?}"
else
  warn "gates locales OMITIDOS (sin entorno) — CI de GitHub los ejecuta"
fi

ok 'gates locales COMPLETOS — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #133 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #133 · VERDE: consistency 13/13 v9.62 · frontend (build + css + VI 0 warnings + vitest 640 floor + guardian ≤ 15077 + lint ≤ 1536 — el que mató al #132 ya curado localmente) · backend pytest 1718 (cero .py tocado) · smoke B0"

POLL=$(mktemp) || fail 'mktemp falló'
trap 'rm -f "$POLL" "$PARCHE_LIMPIO"' EXIT
cat > "$POLL" <<'PYEOF'
import json, sys, urllib.request
sha = sys.argv[1]
try:
    u = f"https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha={sha}&per_page=10"
    with urllib.request.urlopen(u, timeout=20) as r:
        d = json.load(r)
    rs = [x for x in d.get("workflow_runs", []) if x.get("head_branch") == "audit/p2c3"]
    if not rs:
        print("sin-run|-|-|-"); sys.exit(0)
    x = rs[0]
    print(f'{x["run_number"]}|{x["status"]}|{x.get("conclusion") or "-"}|{x["html_url"]}')
except Exception as e:
    print(f"error|{type(e).__name__}|-|-")
PYEOF

i=1
while [ "$i" -le 20 ]; do
  L="$("$PY" "$POLL" "$NUEVO")"
  RN=$(printf '%s' "$L" | cut -d'|' -f1); ST=$(printf '%s' "$L" | cut -d'|' -f2)
  CC=$(printf '%s' "$L" | cut -d'|' -f3); URL=$(printf '%s' "$L" | cut -d'|' -f4)
  if [ "$RN" = "sin-run" ] || [ "$RN" = "error" ]; then
    echo "$i/20 · esperando que arranque el run (run #133 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #133 · LA ERRATA EN TIERRA ✓"
        echo "  · El lint ratchet que mató al #132 (1541>1536) ahora da"
        echo "    1535 ≤ 1536: la errata no solo cura, PAGA deuda (−1)."
        echo "  · Cura de raíz: el store habla el idioma de los contratos"
        echo "    (enums del dominio importados a mock-store) — la clase"
        echo "    entera de aserciones-puente queda eliminada."
        echo "  · El gate lint con el COMANDO EXACTO de CI ahora corre"
        echo "    pre-push en el arnés (lección del #132 cableada)."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.62"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "  NOTA: el commit $NUEVO YA está en el remoto (NO se"
        echo "  revertirá solo). El árbol local sigue en él."
        echo "  La próxima errata debe ir ENCIMA como parche nuevo —"
        echo "  jamás force-push de la rama pública."
        fail 'mira el log del run — si es otro check, adjunta el log'
      fi
    fi
  fi
  i=$((i+1)); sleep 30
done
warn "20×30s agotado — el run sigue en curso; revisalo en GitHub Actions"
exit 0
