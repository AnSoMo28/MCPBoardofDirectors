#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0093.sh · parche 0093 = feat(Fase2.1): Q-FE-01 — el panel de
# confianza (BASE = tip del 0092 EN MASTER: 1e1c396, resuelto dinámicamente
# por anclas: v9.42 en masters · arranque.py + skills presentes).
#
# La Fase 2 arranca por su pantalla insignia: el gobierno de IA con cara
# visible — endpoint READ-ONLY que sirve el acta completa + feature trust/
# (badge con recibo, checklist dinámica, skills atestadas, audit trail).
#
# v2 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 1e1c396 → git am OK · MC 13/13 v9.43 · pytest 1599
#   medido con config de CI · vitest 478 · tsc/build/verify-build-css
#   VERDES. Parche PINeado por md5 (b037e196296d4d1cf1b206f9ea374634).
#
#   v2 (2026-12-01, post-corrida-real): los checks de hechos migrados a
#   UN bloque Python stdlib (doctrina H-11/H-14 — la del 0092 probada
#   en MINGW64). La v1 murió en Git Bash por 'git grep -E' con comillas
#   embebidas/escapes: el quoting no sobrevive MSYS→git.exe y el check
#   truena CON EL PARCHE PERFECTAMENTE APLICADO. El fail-closed hizo
#   lo correcto (abortó, reset, árbol intacto) — el patrón era el
#   equivocado. LECCIÓN registrada: el arnés jamás falla por quoting.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='b037e196296d4d1cf1b206f9ea374634'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0093 · parche 0093 (feat(Fase2.1): Q-FE-01 panel de confianza · ADR-0024 · endpoint /api/gobierno/confianza + feature trust/ · run #110 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip del 0092 · en master tras el H-4 v2)"

# anclas: el árbol está exactamente en la era post-6.6 (BASE del 0093)
grep -q "Version: 9.42" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.42 — ¿estás donde el 0092 está aplicado?"
[ -f "$CLUB/backend/src/club_mcp/gobierno/skills.py" ] || fail "gobierno/skills.py ausente — la era 6.6 no está aplicada"
[ -f "$CLUB/backend/src/club_mcp/api/routes/gobierno.py" ] && fail "api/routes/gobierno.py YA existe — ¿0093 ya aplicado?"
[ -d "$CLUB/frontend/src/features/trust" ] && fail "features/trust YA existe — estado inesperado"
grep -q "pytest 1591" .github/workflows/ci.yml || fail "job-name 1591 ausente — el 0092 no está aplicado"
ok "BASE dinámica verificada por anclas: v9.42 · skills presente · gobierno.py/trust ausentes (exactamente post-0092)"

PARCHE="$SCRIPT_DIR/0093-feat-Fase2.1-Q-FE-01-panel-de-confianza.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0093 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

# LEY 12: el parche lleva su línea vanguardia (el pipeline la exige)
grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0093 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc93.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc93.out)"
fi
grep -q "13/13" /tmp/mc93.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.43 — verify-master-consistency.py exit 0 (Fase 2.1 absorbida)'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "19" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠19) — revertido"; }
ok "estructura: exactamente 19 archivos (endpoint + wire + suite backend + ADR-0024 + 13 frontend + 3 masters + ci.yml)"

# los hechos vivos de la Fase 2.1 — verificación STDLIB PURA (doctrina
# H-11/H-14, la del 0092 probada en MINGW64): UN solo bloque Python que
# mira los ARCHIVOS del árbol. v2: nada de 'git grep -E' con comillas
# embebidas ni escapes — en Git Bash (MSYS→git.exe) ese quoting no
# sobrevive y el check truena con el parche perfectamente aplicado
# (lección de la corrida real del 2026-12-01: fail-closed correcto,
# patrón incorrecto — el arnés nunca debe fallar por QUOTING).
if ! "$PY" -c "
import sys
from pathlib import Path
club = Path('$CLUB')

app = (club / 'backend/src/club_mcp/api/app.py').read_text(encoding='utf-8')
assert 'from club_mcp.api.routes import agents, auth, chat, gobierno, health' in app, 'import del router ausente en app.py'
assert 'include_router(gobierno.router' in app and '/api/gobierno' in app, 'include_router(gobierno.router, /api/gobierno) ausente en app.py'

router = (club / 'backend/src/club_mcp/api/routes/gobierno.py').read_text(encoding='utf-8')
assert 'def confianza' in router, 'el handler confianza() ausente en el router'
assert '/confianza' in router, 'la ruta /confianza ausente en el router'
assert 'medir_arranque' in router and 'verificar_skills' in router, 'el endpoint no consume el gobierno (una sola fuente)'
assert 'verificacion' in router, 'sin audit trail (comandos del tercero)'

fe = (club / 'frontend/src/app/router.tsx').read_text(encoding='utf-8')
assert 'admin/confianza' in fe, 'la ruta admin/confianza no está registrada en el router del frontend'

for pieza in [
    'frontend/src/features/trust/TrustPage.tsx',
    'frontend/src/features/trust/TrustPage.css',
    'frontend/src/features/trust/components/TrustBadge.tsx',
    'frontend/src/features/trust/components/ActaGuardianes.tsx',
    'frontend/src/features/trust/components/SkillsAtestadas.tsx',
    'frontend/src/features/trust/components/VerificacionTercero.tsx',
    'frontend/src/features/trust/hooks/usePanelConfianza.ts',
    'frontend/src/features/trust/lib/panel.ts',
    'frontend/src/features/trust/types.ts',
    'frontend/src/features/trust/lib/__tests__/panel.test.ts',
    'backend/tests/unit/api/test_gobierno_confianza.py',
    'docs/decisions/ADR-0024-panel-de-confianza.md',
]:
    assert (club / pieza).is_file(), f'falta {pieza}'

suite = (club / 'backend/tests/unit/api/test_gobierno_confianza.py').read_text(encoding='utf-8')
assert 'test_el_endpoint_es_el_acta' in suite, 'la suite de contrato no es la de fábrica'

print('   hechos Fase 2.1: cableado app.py+router · /confianza · una sola fuente · audit trail')
print('   ruta admin/confianza · feature trust/ 12 archivos · suite contrato · ADR-0024')
" 2>/tmp/ct93.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos de la Fase 2.1 no calzan — revertido (pegame /tmp/ct93.out)"
fi
ok 'hechos Fase 2.1 verificados (stdlib): cableado · ruta · contrato · feature 12 archivos · ADR-0024'
ok 'endpoint cableado: include_router(gobierno.router, /api/gobierno) en app.py (bridge BFF, NO tool MCP)'
ok 'feature trust/ completa (badge + acta + skills + verificación + página + CSS)'

git grep -q "pytest 1599" HEAD -- .github/workflows/ci.yml || { git reset --hard -q "$LOCAL"; fail 'job-name 1599 ausente'; }
ok 'job-name actualizado: pytest 1599 (1591+8 · medido en sandbox con config de CI)'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #110 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #110 · 5/5 VERDE: pytest 1599 · consistency 13/13 v9.43 · superficie 19/207/207 · ruff ≤ 1282"

POLL=$(mktemp) || fail 'mktemp falló'
trap 'rm -f "$POLL"' EXIT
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
    echo "$i/20 · esperando que arranque el run (run #110 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — FASE 2.1 CERRADA EN TIERRA · Q-FE-01 ✓"
        echo "  · El PANEL DE CONFIANZA está en el árbol: el gobierno de IA"
        echo "    con cara visible. Ruta /admin/confianza (ADMIN/JUNTA)."
        echo "  · Endpoint /api/gobierno/confianza READ-ONLY: el acta COMPLETA"
        echo "    desde la única fuente (medir_arranque) — 6 guardianes con"
        echo "    sha, skills atestadas, y los comandos del tercero embebidos."
        echo "  · Feature trust/: TrustBadge con afirmación honesta (partial"
        echo "    success — '6/6' o '5/6 con hallazgos', según el acta REAL)"
        echo "    + checklist dinámica + audit trail copiable."
        echo "  · La junta tiene la pantalla del auditor: ¿qué corría? ·"
        echo "    ¿qué sabía hacer? · ¿cómo lo verifico? — en un scroll."
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1591→1599 ·"
        echo "    vitest 470→478 · MC 13/13 v9.43."
        echo "  · Siguiente paso: Fase 2.2 (Q-FE-02) — la pantalla de"
        echo "    PRUEBAS: la familia de veredictos con recibo por número"
        echo "    (ASR por vector · pisos 85/70/70 · factura del atacante)."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.43 · job-name 1599"
        exit 0
      else
        echo "✗ CI $CC en run #$RN — $URL"
        echo "✗ commit ${NUEVO:0:12} ya pusheado — NO revertir a ciegas: revisa el run y pega la salida"
        exit 1
      fi
    fi
  fi
  sleep 30
  i=$((i+1))
done
echo "✗ timeout 10 min — revisa la pestaña Actions (commit ${NUEVO:0:12}) y pegame el resultado"
exit 1
