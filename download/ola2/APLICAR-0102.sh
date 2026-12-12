#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0102.sh · parche 0102 = feat(Ola7.3): Q-DV-09 — los pins
# bajo la raíz: el registry de modelos como componente del bundle +
# el corpus documental tras identidad (rider DV-010).
# BASE = tip de la Ola 7.2 en tierra (c8c6b79, run #119 VERDE —
# resuelto dinámicamente por anclas: v9.51 en masters · job-name
# pytest 1688 · deploy/compose.yaml existente).
#
# El contexto: la G51 §8 condicionó el rider a «SOLO si 7.1/7.2
# cierran limpios» — cerraron (runs #118/#119 VERDE). Este parche
# cierra los dos últimos registros alcanzables sin decisión del
# propietario: (1) DV-009 — el registry de pins 5.2 viaja como
# componente `modelos` del bundle v4 (PUERTO_VERSION 4), amarrado
# por doble hash al evento veredicto_evals que ahora sella
# registry_sha256 (la marca de la era — un veredicto 6.3 sin marca
# produce v3 como siempre: la historia no se invalida) · (2) el GAP
# REAL hallado al diseñar el rider: la CLI standalone del tercero
# solo aceptaba v1/v2 — un bundle v3 (el formato de la Ola 6.5, el
# ACTUAL de la plataforma) reventaba en la máquina del auditor; la
# CLI ahora verifica los 4 formatos offline (checks 9+10) ·
# (3) DV-010 remanente — documents.py, el último router preexistente
# sin auth: require_roles(admin,junta) + suite deny-by-default.
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ c8c6b79 → git am OK → pytest 1718 (1688+30) ·
#   MC 13/13 v9.52 · vitest 539/539 · lint 1542 EXACTO ·
#   guardian 15087 EXACTO (corridas ×2: árbol + clon E2E). Parche
#   PINeado por md5 (PIN_ABAJO).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='41691ed730557b5531c123f68032cb66'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0102 · parche 0102 (feat(Ola7.3): Q-DV-09 — los pins bajo la raíz: bundle v4 con el registry como componente amarrado al veredicto_evals · CLI del tercero completa v1-v4 (gap v3 cerrado) · guardián modelos sella sha256_registry · rider documents.py tras identidad (S58 completo) · ADR-0031 · masters v9.52 · G52 · pytest 1688→1718 · run #120 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip de la Ola 7.2 en tierra · run #119 absorbido)"

# anclas: el árbol está exactamente en la era post-0101 (BASE del 0102)
[ -f "$CLUB/deploy/compose.yaml" ] || fail "deploy/compose.yaml NO existe — el 0101 no está aplicado (el 0102 va ENCIMA del run #119)"
[ -f "$CLUB/backend/tests/unit/gobierno/test_puerto_evidencia_modelos.py" ] && fail "test_puerto_evidencia_modelos.py YA existe — ¿0102 ya aplicado?"
grep -q "Version: 9.51" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.51 — ¿el 0101 está aplicado? (el 0102 espera la era run #119)"
grep -q "pytest 1688" .github/workflows/ci.yml || fail "job-name 1688 ausente — era inesperada (el 0102 espera la era run #119)"
ok "BASE dinámica verificada por anclas: v9.51 · deploy/ presente · suite modelos inexistente (exactamente post-0101/run #119)"

PARCHE="$SCRIPT_DIR/0102-feat-Ola7.3-Q-DV-09-los-pins-bajo-la-raiz.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0102 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0102 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc102.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc102.out)"
fi
grep -q "13/13" /tmp/mc102.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.52" /tmp/mc102.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.52 — revertido'; }
ok 'MC 13/13 v9.52 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "14" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠14) — revertido"; }
ok "estructura: exactamente 14 archivos (puerto + evals + arranque + documents + CLI + 2 suites + suite familia + ADR-0031 + G52 + 3 masters + ci.yml)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-11/H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')

# (1) EL PUERTO v4: el registry como componente amarrado al veredicto
pe = (club / 'backend/src/club_mcp/gobierno/puerto_evidencia.py').read_text(encoding='utf-8')
assert 'FORMATO_BUNDLE_V4 = \"gobierno-evidencia-v4\"' in pe, 'sin el formato v4'
assert 'NOMBRE_MODELOS = \"modelos\"' in pe, 'sin el componente modelos'
assert '_verificar_modelos_componente' in pe, 'sin la verificación del componente modelos'
assert 'registry_sha256' in pe, 'sin el amarrado al sha del registry'
assert 'PUERTO_VERSION = 4' in pe, 'PUERTO_VERSION no bumpeó a 4'

# (2) EL VEREDICTO SELLA EL REGISTRY: la marca de la era 7.3
ev = (club / 'backend/src/club_mcp/ai/evals_engine.py').read_text(encoding='utf-8')
assert 'registry_sha256' in ev and 'sha256_registry' in ev, 'veredicto_evals sin el sha del registry'
assert 'registry_version' in ev, 'veredicto_evals sin la versión del registry'

# (3) LA CLI DEL TERCERO COMPLETA: v1-v4 (el gap v3 cerrado)
cli = (club / 'backend/src/club_mcp/gobierno/verificar_bundle.py').read_text(encoding='utf-8')
for fmt in ('gobierno-evidencia-v1', 'gobierno-evidencia-v2', 'gobierno-evidencia-v3', 'gobierno-evidencia-v4'):
    assert f'\"{fmt}\"' in cli, f'CLI sin el formato {fmt} — la puerta del tercero incompleta'
assert '_verificar_arranque' in cli and '_verificar_modelos' in cli, 'CLI sin los checks 9/10'

# (4) EL GUARDIÁN MODELOS SELLA SU CANON
ar = (club / 'backend/src/club_mcp/gobierno/arranque.py').read_text(encoding='utf-8')
assert 'sha256_registry()' in ar, 'el guardián modelos no sella el sha del registry'

# (5) EL RIDER documents.py: deny-by-default (S58 completo)
doc = (club / 'backend/src/club_mcp/api/routes/documents.py').read_text(encoding='utf-8')
assert 'require_roles' in doc and 'admin\", \"junta' in doc.replace(chr(39), chr(34)), 'documents.py sin require_roles(admin,junta)'
assert 'Depends(_documents)' in doc, 'documents.py sin la dependencia aplicada'
assert doc.count('dependencies=[Depends(_documents)]') == 2, 'no son exactamente 2 endpoints con la puerta'

# (6) LAS SUITES: modelos (17) + documents deny-by-default (13)
sm = (club / 'backend/tests/unit/gobierno/test_puerto_evidencia_modelos.py').read_text(encoding='utf-8')
assert 'TestLaMarcaDeLaEra' in sm and 'TestTamperEvident' in sm and 'TestCLI' in sm, 'suite modelos incompleta'
assert 'FORMATO_BUNDLE_V3' in sm, 'suite modelos sin el test del gap v3'
sd = (club / 'backend/tests/unit/api/test_documents_auth.py').read_text(encoding='utf-8')
assert 'TestSinIdentidad' in sd and 'TestRolInsuficiente' in sd and 'TestLosDestinatarios' in sd, 'suite documents sin la matriz'
assert '401' in sd and '403' in sd, 'suite documents sin la matriz 401/403'

# (7) EL ADR + masters v9.52 + G52 + job-name
adr = (club / 'docs/decisions/ADR-0031-los-pins-bajo-la-raiz.md').read_text(encoding='utf-8')
assert 'DV-009' in adr and 'documents.py' in adr and 'v3' in adr, 'ADR-0031 incompleto'
base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.52' in base and 'CHANGELOG Ola 7.3' in base, 'BASE sin el changelog v9.52'
g52 = (club / 'docs/GUIA-CONSOLIDADA-G52.md').read_text(encoding='utf-8')
assert 'EN EJECUCIÓN (esta sesión entrega el 0102)' in g52, 'G52 sin la 7.3 en ejecución'
assert 'CERRADA en Ola 7.3' in g52, 'G52 sin DV-009 cerrada'
ci = Path('.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1718' in ci, 'job-name no actualizado a 1718'

print('   hechos: el puerto v4 (componente modelos + amarrado doble + PUERTO_VERSION 4)')
print('   hechos: el veredicto_evals sella registry_sha256 (la marca de la era) · guardián modelos sella su canon')
print('   hechos: la CLI del tercero completa (v1-v4 — el gap v3 cerrado) · documents.py tras identidad (S58 completo)')
print('   hechos: suites modelos 17 + documents 13 · ADR-0031 · masters v9.52 · G52 · job-name 1718')
" 2>/tmp/ct102.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del cierre no calzan — revertido (pegame /tmp/ct102.out)"
fi
ok 'hechos del cierre verificados (stdlib): puerto v4 · veredicto sella registry · CLI completa · rider S58 · masters'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #120 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #120 · 5/5 VERDE: pytest 1718 (+17 modelos · +13 documents) · consistency 13/13 v9.52 · superficie 19/207/207 · guardian 15087 EXACTO · lint 1542 EXACTO · vitest 539"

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
    echo "$i/20 · esperando que arranque el run (run #120 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #120 · LA OLA 7.3 EN TIERRA ✓"
        echo "  · El bundle de evidencia que lleva su PROPIA cadena"
        echo "    de suministro de inteligencia: quién dice «medido»"
        echo "    dice «medido con ESTE registro de pins» — y el"
        echo "    registro viaja amarrado por doble hash en el acta."
        echo "  · El gap que el propio rider halló y cerró: la CLI"
        echo "    del tercero completa (v1-v4) — el formato actual"
        echo "    de la plataforma ya no revienta en el auditor."
        echo "  · El último router sin auth tras identidad: S58"
        echo "    completo de punta a punta (documents.py)."
        echo "  · pytest 1688→1718 · ratchets EXACTOS: vitest 539 ·"
        echo "    guardian 15087 · lint 1542 — cero deuda nueva."
        echo "  · Masters v9.52 · G52 · superficie MCP INTACTA"
        echo "    19/207/207 · MC 13/13 v9.52 · DV-009 CERRADA."
        echo "  · La era Ola 7 cierra su registro: queda la cola"
        echo "    heredada (despliegue físico · DV-011 digests ·"
        echo "    DV-007 primera reunión · DV-008 presupuesto)."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.52 · job-name 1718"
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
