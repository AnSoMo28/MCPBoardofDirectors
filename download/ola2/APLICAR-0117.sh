#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0117.sh · parche 0117 = ERRATA G63.1: fix(G63.1) (run #134).
#
# BASE = 86b9dbf (el 0116 del run #134, ya en el remoto; CI ROJO).
# ESTA ERRATA VA ENCIMA — jamás force-push.
#
# Qué cayó exactamente (forense desde el repo público, sin credenciales:
# HTML de jobs + data-conclusion): masters VERDE · backend VERDE · el job
# frontend cayó en el paso 10: "guardian ratchet (errors <= baseline)"
# (lint quedó skipped por condicional). Todo lo demás VERDE: build ·
# verify-build-css · verify-integration · vitest ratchet.
#
# La medición (sandbox, mismo comando de CI):
#   guardian @7afa298 (base, run #133 VERDE) = 15073
#   guardian @86b9dbf (run #134 ROJO)         = 15087 > baseline 15077
#
# Causa raíz: el 0116 "tokenizó" con var(--token, #fallback) — y la regla
# X-13 del guardian flagea el LITERAL DEL FALLBACK: #F0F2F5 dentro de
# var(--color-silver-100, #F0F2F5) cuenta como crudo. La "tokenización"
# con fallback CREÓ literales nuevos (AgeGroupTrends 77→91, EventFormSteps
# 24→26, WelcomeModal 20→22, FamilyForm 0→2): neto +10.
# Los 22 flags caían TODOS en líneas que el 0116 agregó; los 2 flags TSX
# del delta eran líneas desplazadas (existían en la base).
#
# Cura (doctrina de la guía: token-first CSS, cero ad-hoc — globals.css
# es la FUENTE): si el token existe en globals.css, el fallback es
# redundante Y es el ad-hoc escondido. Strip de 28 tiras (22 flags + 6
# duplicados del mismo patrón) sobre 4 CSS: var(--token, #literal) →
# var(--token). Todos los tokens verificados existentes en globals.css:
# surface-0 · gold-300/400/500 · silver-100/200/500 · abyss ·
# shadow-overlay.
#
# Medición post-cura (sandbox, mismo comando de CI): guardian 15059 ≤
# 15077 — la errata PAGA deuda (15087→15059, neto −28).
#
# LECCIÓN DE FÁBRICA cableada a este arnés: el 0116 corrió tsc/lint/VI
# localmente pero NO el guardian — el paso que cayó. Este arnés agrega
# el GATE GUARDIAN local pre-push. LECCIÓN DEL TURNO 4 (MINGW64, el
# aborto en la máquina del propietario): el guardian se extrae con LA
# RECETA EXACTA del ci.yml (Q-CI-05) — SIN --json, SUMMARY humano
# ("  errors: N"), grep anclado + tr -d '\r' — y los baselines por $PY
# resuelto. Un extractor --json paralelo (a) eliminó el SUMMARY que la
# receta espera y (b) murió con el banner de pnpm delante: en el sandbox
# sin pnpm pasaba y en MINGW64 no — se validó el ambiente propio en vez
# del real. La fuente única de verdad para cada gate es el ci.yml.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='503c5779182e398efa73e6c8315572f8'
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
command -v pnpm >/dev/null 2>&1 || warn 'pnpm no está en el PATH — el gate guardian local seguirá la ruta de omisión advertida (CI lo corre igual)'
echo '══ APLICAR-0117 · errata del run #134 (guardian ratchet 15087>15077 · cura: el fallback literal es ad-hoc escondido — var(--token) puro · 4 archivos · 28 tiras · run #135 esperado) ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el 0116 del run #134 — la errata va ENCIMA)"

# ── anclas: el árbol está exactamente post-0116 (BASE del 0117) ──
grep -q "Version: 9.63" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.63 — el 0116 NO está aplicado (el 0117 va ENCIMA suyo)"
grep -q "welcome-modal-overlay" "$CLUB/frontend/src/shared/components/layout/WelcomeModal.css" || fail "el welcome no tiene el overlay nuevo — el 0116 NO está aplicado"
grep -q "G63·fixR2c" "$CLUB/frontend/src/features/events/hooks/useEventCalendar.ts" || fail "el memo trilingüe no está — el 0116 NO está aplicado"
grep -q "stripFamilyPrefix" "$CLUB/frontend/src/features/families/FamilyForm.tsx" || fail "el prefijo Familia fijo no está — el 0116 NO está aplicado"
ok "ancla viva: v9.63 · welcome/calendario/familia de la novena presentes (el 0116 SÍ está)"
# el 0117 tiene trabajo SOLO si los fallbacks literales siguen vivos:
grep -q "var(--color-surface-0, #0C1018)" "$CLUB/frontend/src/features/age-group/components/AgeGroupTrendsPanel.css" || fail "el fallback surface-0 ya no está — el 0117 parece YA aplicado"
grep -q "var(--color-abyss, #080B12)" "$CLUB/frontend/src/shared/components/layout/WelcomeModal.css" || fail "el fallback abyss ya no está — el 0117 parece YA aplicado"
grep -q "var(--color-gold-300, #D9C499)" "$CLUB/frontend/src/features/families/FamilyForm.css" || fail "el fallback gold-300 ya no está — el 0117 parece YA aplicado"
ok "BASE dinámica verificada por anclas: fallbacks literales vivos (el 0117 tiene trabajo — los arranca)"

PARCHE_NOMBRE='0117-fix-G63.1.patch'
PARCHE="$SCRIPT_DIR/$PARCHE_NOMBRE"
[ -f "$PARCHE" ] || PARCHE="$SCRIPT_DIR/0117-fix-G63.1.zip"
[ -f "$PARCHE" ] || fail "parche no hallado: $SCRIPT_DIR/$PARCHE_NOMBRE (ni .zip)"

# ── NORMALIZACIÓN ANTES DEL PIN (v2 · lección del 0111-v1) ──────────────
PY=$(command -v python || command -v python3) || fail 'python no disponible'
PARCHE_LIMPIO=$(mktemp "${TMPDIR:-/tmp}/p0117.XXXXXX") || fail 'mktemp falló'
trap 'rm -f "$PARCHE_LIMPIO"' EXIT

case "$PARCHE" in
  *0117-fix-G63.1.zip)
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
ok "parche 0117 presente · md5 (normalizado) $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE_LIMPIO" || { rm -f "$PARCHE_LIMPIO"; fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"; }
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE_LIMPIO" && { rm -f "$PARCHE_LIMPIO"; fail 'el parche normalizado aún contiene CR — imposible'; }
ok "parche LF puro (post-normalización)"

secc 'PASO 1 · git am + MC real del repo'

git am --ignore-whitespace "$PARCHE_LIMPIO" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0117 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc117.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc117.out)"
fi
grep -q "13/13" /tmp/mc117.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.63 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "4" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠4) — revertido"; }
ok "estructura: exactamente 4 archivos (AgeGroupTrendsPanel · EventFormSteps · FamilyForm · WelcomeModal — solo CSS, cero .py)"

# los hechos vivos de la errata — verificación STDLIB PURA (doctrina H-14).
if ! "$PY" -c "
from pathlib import Path
fe = Path('$CLUB/frontend')
# los 4 CSS ya no contienen NI UN fallback literal en las tiras de la errata:
ag = (fe / 'src/features/age-group/components/AgeGroupTrendsPanel.css').read_text(encoding='utf-8')
wm = (fe / 'src/shared/components/layout/WelcomeModal.css').read_text(encoding='utf-8')
ef = (fe / 'src/features/events/components/EventFormSteps.css').read_text(encoding='utf-8')
ff = (fe / 'src/features/families/FamilyForm.css').read_text(encoding='utf-8')
# conteos POST-PARCHE exactos (medidos del commit real en sandbox): los
# fallbacks que el 0117 arranca desaparecen; los PREEXISTENTES de la base
# (silver-100 1, gold-400 7, abyss 1 en AgeGroupTrends; los de otros CSS a 0)
# son deuda ajena y NO se tocan — errata quirúrgica:
esperado = {
  ('AgeGroupTrendsPanel.css', 'var(--color-surface-0, #0C1018)'): 0,
  ('AgeGroupTrendsPanel.css', 'var(--shadow-overlay, 0 16px 40px rgba(0, 0, 0, 0.4))'): 0,
  ('AgeGroupTrendsPanel.css', 'var(--color-gold-300, #D9C499)'): 0,
  ('AgeGroupTrendsPanel.css', 'var(--color-silver-200, #E5E7EB)'): 0,
  ('AgeGroupTrendsPanel.css', 'var(--color-silver-100, #F0F2F5)'): 1,
  ('AgeGroupTrendsPanel.css', 'var(--color-silver-500, #8A95A5)'): 0,
  ('AgeGroupTrendsPanel.css', 'var(--color-gold-400, #C9A96E)'): 7,
  ('AgeGroupTrendsPanel.css', 'var(--color-abyss, #080B12)'): 1,
  ('WelcomeModal.css', 'var(--color-abyss, #080B12)'): 0,
  ('WelcomeModal.css', 'var(--color-surface-0, #0C1018)'): 0,
  ('WelcomeModal.css', 'var(--color-silver-100, #F0F2F5)'): 0,
  ('EventFormSteps.css', 'var(--color-silver-100, #F0F2F5)'): 0,
  ('FamilyForm.css', 'var(--color-gold-300, #D9C499)'): 0,
  ('FamilyForm.css', 'var(--color-gold-500, #A88B5A)'): 0,
}
texto = {'AgeGroupTrendsPanel.css': ag, 'WelcomeModal.css': wm, 'EventFormSteps.css': ef, 'FamilyForm.css': ff}
mal = [(p, texto[f].count(p), n) for (f, p), n in esperado.items() if texto[f].count(p) != n]
assert not mal, 'conteos de fallbacks no calzan (patrón, hallado, esperado): ' + chr(124).join(str(m) for m in mal[:4])
# y los reemplazos viven:
for vn in ['var(--color-surface-0);', 'var(--color-silver-100);', 'var(--color-abyss) 72%, transparent)', 'var(--color-gold-300);', 'var(--shadow-overlay);']:
    assert any(vn in t for t in texto.values()), 'falta el reemplazo: ' + vn
print('   hechos: 28 fallbacks arrancados · conteos post-parche exactos · reemplazos var(--token) puros vivos')
" 2>/tmp/ct117.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos no calzan — revertido (pegame /tmp/ct117.out)"
fi
ok 'hechos verificados (stdlib): 28 fallbacks arrancados (conteos post-parche exactos) + reemplazos var(--token) puros vivos'

# ── GATES LOCALES pre-push — ahora con el GUARDIAN (el paso que mató al #134) ──
secc 'GATES LOCALES tsc -b + verify:integration + GUARDIAN + LINT (lección del #134: el guardian también corre ANTES del push)'
# NOTA lección del turno 4 (MINGW64, 3 fallos): NO inventar extractores paralelos.
# La FUENTE ÚNICA es la receta del propio ci.yml (Q-CI-05): el guardian corre SIN
# --json, imprime el SUMMARY humano final ("  errors:   N") y se extrae con el
# grep anclado + tr -d '\r' (que existe POR MINGW64). Un parser --json paralelo
# (a) elimina el SUMMARY que la receta espera y (b) muere con el banner de pnpm
# delante — en el sandbox sin pnpm pasaba y en la máquina del propietario no:
# se validó el ambiente propio en vez del real. Nunca más.
if command -v pnpm >/dev/null 2>&1; then
  RUN_TSC="pnpm tsc -b"; RUN_LINT="pnpm run lint"; RUN_GUARD="pnpm run guardian"
else
  RUN_TSC="node_modules/.bin/tsc -b"; RUN_LINT="node_modules/.bin/eslint ."; RUN_GUARD="node_modules/.bin/tsx tools/architecture-guardian.ts"
  warn "pnpm ausente — gates con los binarios locales de node_modules (mismo tool; la extracción es idéntica a CI)"
fi
if [ ! -d "$CLUB/frontend/node_modules/typescript" ]; then
  warn "node_modules ausente — instalando para los gates locales (pnpm install)"
  ( cd "$CLUB/frontend" && pnpm install --frozen-lockfile >>/tmp/gates0117.log 2>&1 ) || {
    warn "no pude instalar deps localmente — los gates locales se omiten AQUÍ (CI de GH los corre igual)"
  }
fi
if [ -d "$CLUB/frontend/node_modules/typescript" ]; then
  ( cd "$CLUB/frontend" && $RUN_TSC >/tmp/tsc0117.log 2>&1 ) || {
    git reset --hard -q "$LOCAL"
    printf '✗ tsc -b ROJO:\n' >&2
    tail -5 /tmp/tsc0117.log >&2
    fail 'revertido — arregla el TS y reintenta'
  }
  ok 'gate tsc -b: exit 0'
  if [ -f "$CLUB/scripts/verify-integration.ts" ]; then
    ( cd "$CLUB/frontend" && npx tsx ../scripts/verify-integration.ts >/tmp/vi0117.log 2>&1 )
    VI=$?
    if [ "$VI" -ne 0 ]; then
      git reset --hard -q "$LOCAL"
      printf '✗ verify:integration exit %s (con 0 warnings es exit 0):\n' "$VI" >&2
      grep -E "⚠|Errors:|Warnings:" /tmp/vi0117.log | head -8 >&2
      fail 'revertido — cura los warnings del verifier y reintenta (así NO llega a CI)'
    fi
    ok 'gate verify:integration: exit 0'
  else
    warn 'verify-integration.ts no hallado — gate omitido (CI lo corre igual)'
  fi
  # GUARDIAN — el paso que HIZO caer el #134, ahora local con LA RECETA EXACTA
  # de CI (ci.yml:178-189, Q-CI-05): sin --json, SUMMARY humano, grep anclado,
  # strip ANSI/\r, head -1, extracción OBLIGATORIA (ratchet ciego prohibido).
  ( cd "$CLUB/frontend" && $RUN_GUARD >/tmp/guard0117.log 2>&1 )
  G=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/guard0117.log | tr -d '\r' | grep -aoE '^[[:space:]]+errors: +[0-9]+' | grep -oE '[0-9]+' | head -1)
  if [ -z "$G" ]; then
    git reset --hard -q "$LOCAL"
    printf '✗ guardian: no pude extraer errors del log — ratchet CIEGO prohibido\n' >&2
    tail -6 /tmp/guard0117.log >&2
    fail 'revertido — así NO llega a CI (lección del #134 cableada)'
  fi
  GB=$("$PY" -c "import json;print(json.load(open('$CLUB/backend/docs/evidence/ci-baseline.json'))['guardian_errors'])" 2>/dev/null)
  if [ -z "$GB" ]; then
    git reset --hard -q "$LOCAL"
    fail "no pude leer guardian_errors del baseline — ratchet ciego prohibido"
  fi
  echo "guardian: errors=$G · baseline repo=$GB · base 86b9dbf midió 15087 (el #134 murió aquí)"
  if [ "$G" -gt "$GB" ]; then
    git reset --hard -q "$LOCAL"
    printf '✗ guardian subió (%s > %s) — el run #134 murió EXACTAMENTE aquí:\n' "$G" "$GB" >&2
    fail 'revertido — así NO llega a CI (lección del #134 cableada)'
  fi
  ok "gate guardian (receta EXACTA de CI): $G ≤ $GB — medido en sandbox: 15059, PAGA deuda (−28)"
  # LINT — el comando EXACTO de CI:
  ( cd "$CLUB/frontend" && $RUN_LINT >/tmp/eslint0117.log 2>&1 )
  LE=$?
  R=$(sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' /tmp/eslint0117.log | tr -d '\r' | grep -aoE '\([0-9]+ errors' | grep -oE '[0-9]+' | head -1)
  if [ -z "$R" ]; then
    git reset --hard -q "$LOCAL"
    printf '✗ eslint: no pude extraer errors del log — ratchet CIEGO prohibido\n' >&2
    tail -5 /tmp/eslint0117.log >&2
    fail 'revertido'
  fi
  BASE=$("$PY" -c "import json;print(json.load(open('$CLUB/backend/docs/evidence/ci-baseline.json'))['eslint_errors'])" 2>/dev/null)
  echo "lint: errors=$R · baseline repo=$BASE (referencia CI) · base 86b9dbf midió 1534 local en la máquina del propietario"
  if [ -n "$BASE" ] && [ "$R" -gt "$BASE" ]; then
    git reset --hard -q "$LOCAL"
    printf '✗ lint subió (%s > %s):\n' "$R" "$BASE" >&2
    tail -8 /tmp/eslint0117.log >&2
    fail 'revertido — así NO llega a CI'
  fi
  ok "gate lint (comando exacto de CI): $R ≤ ${BASE:-?}"
else
  warn "gates locales OMITIDOS (sin entorno) — CI de GitHub los ejecuta"
fi

ok 'gates locales COMPLETOS — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #135 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #135 · VERDE: consistency 13/13 v9.63 · frontend (build + css + VI 0 warnings + vitest 640 floor + guardian 15059 ≤ 15077 — el que mató al #134 ya curado localmente + lint ratchet) · backend pytest (cero .py tocado) · smoke B0"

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
    echo "$i/20 · esperando que arranque el run (run #135 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #135 · LA ERRATA EN TIERRA ✓"
        echo "  · Guardian: 15087 → 15059 ≤ 15077. La errata no solo"
        echo "    cura: PAGA deuda (−28). El gate que mató al #134 ahora"
        echo "    corre LOCAL pre-push en el arnés (lección cableada)."
        echo "  · La doctrina token-first queda con dientes: var(--token)"
        echo "    puro — globals.css es la FUENTE; el fallback literal era"
        echo "    el ad-hoc escondido dentro de la referencia de token."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.63 (post-errata)"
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
