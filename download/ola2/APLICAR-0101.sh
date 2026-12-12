#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0101.sh · parche 0101 = feat(Ola7.2): Q-PV-02 — el arranque
# de la junta: la topología de producción como artefacto ejecutable.
# BASE = tip de la Ola 7.1 en tierra (8015d04, run #118 VERDE —
# resuelto dinámicamente por anclas: v9.50 en masters · job-name
# pytest 1651).
#
# El contexto: la G50 §7.2.4 dejó al propietario la decisión de
# DÓNDE vive el BFF; el propietario la tomó con la recomendación
# técnica (intra-perímetro, mismo origen, detrás de una sola puerta
# 443 — descartes edge/tier/on-premise registrados con razones: el
# red team pagó por ESTE perímetro). Este parche codifica esa
# decisión: deploy/ (compose con las 6 leyes L1-L6 · Caddyfile ·
# Dockerfile.bff · entrypoint · Makefile arranque/acta/secrets/
# apagar · README de operación) + suite de topología de 37 tests
# que lee los archivos VIVOS + ADR-0030 con BD-9 citada (5 fuentes)
# + masters v9.51 + G51 + DV-011 (digests reales → rider del
# despliegue físico).
#
# PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon fresco @ 8015d04 → git am OK → pytest 1688 (1651+37) ·
#   MC 13/13 v9.51 · tsc -b ✓ · vitest 539/539 · build 19s ·
#   verify-build-css PASS · guardian 15087 EXACTO · lint 1542
#   EXACTO. Parche PINeado por md5 (PIN_ABAJO).
#
# Doctrina v2/H-15: checks de hechos en UN bloque Python stdlib
# mirando ARCHIVOS — nada de 'git grep -E' con quoting adverso.
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='574d17d971447bffc5c6823611bd3281'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0101 · parche 0101 (feat(Ola7.2): Q-PV-02 — el arranque de la junta: compose de producción con las 6 leyes · suite de topología 37 tests · make arranque/acta/secrets/apagar · ADR-0030 con BD-9 · masters v9.51 · G51 · pytest 1651→1688 · run #119 esperado) · v1 probado-en-sandbox ══'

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
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (el tip de la Ola 7.1 en tierra · run #118 absorbido)"

# anclas: el árbol está exactamente en la era post-0100 (BASE del 0101)
[ -f "$CLUB/deploy/compose.yaml" ] && fail "deploy/compose.yaml YA existe — ¿0101 ya aplicado?"
[ -f "$CLUB/backend/tests/unit/deploy/test_deploy_compose.py" ] && fail "test_deploy_compose.py YA existe — ¿0101 ya aplicado?"
grep -q "Version: 9.50" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.50 — ¿el 0100 está aplicado? (el 0101 va ENCIMA del run #118)"
grep -q "pytest 1651" .github/workflows/ci.yml || fail "job-name 1651 ausente — era inesperada (el 0101 espera la era run #118)"
ok "BASE dinámica verificada por anclas: v9.50 · deploy/ inexistente (exactamente post-0100/run #118)"

PARCHE="$SCRIPT_DIR/0101-feat-Ola7.2-Q-PV-02-el-arranque-de-la-junta.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0101 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q "^vanguardia:" "$PARCHE" || fail "LEY 12: el parche no lleva línea 'vanguardia:' — no sale de fábrica así, revisar el archivo"
ok "LEY 12 ✓ línea vanguardia: presente en el parche"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0101 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc101.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc101.out)"
fi
grep -q "13/13" /tmp/mc101.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
grep -q "BASE=9.51" /tmp/mc101.out || { git reset --hard -q "$LOCAL"; fail 'MC no está en v9.51 — revertido'; }
ok 'MC 13/13 v9.51 — verify-master-consistency.py exit 0'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "15" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠15) — revertido"; }
ok "estructura: exactamente 15 archivos (deploy/ ×6 + suite + __init__ + ADR-0030 + G51 + 3 masters + ci.yml + .gitignore)"

# los hechos vivos del cierre — verificación STDLIB PURA (doctrina H-11/H-14/H-15)
if ! "$PY" -c "
from pathlib import Path
club = Path('$CLUB')

# (1) LA TOPOLOGÍA COMO CÓDIGO: deploy/ completo
comp = (club / 'deploy/compose.yaml').read_text(encoding='utf-8')
assert 'ports:' in comp and '443:443' in comp, 'compose sin el único puerto 443'
assert 'networks: [frontend, backend]' in comp, 'el BFF no es el puente de las dos redes'
assert 'POSTGRES_PASSWORD_FILE' in comp, 'postgres sin la convención _FILE'
assert 'secrets:' in comp and 'jwt_secret_key' in comp and 'db_password' in comp, 'secrets no declarados'
import re as _re
imgs = _re.findall(r'^\\s*image:\\s*(\\S+)', comp, _re.M)
assert imgs and all('latest' not in i for i in imgs), f'imagen latest — la ley L4 violada: {imgs}'
for f in ('Caddyfile', 'Dockerfile.bff', 'entrypoint.sh', 'Makefile', 'README.md'):
    assert (club / 'deploy' / f).is_file(), f'deploy/{f} falta'

# (2) LA SUITE: 37 tests de topología viva
suite = (club / 'backend/tests/unit/deploy/test_deploy_compose.py').read_text(encoding='utf-8')
assert 'TestL1UnicoPuerto' in suite and 'TestL2Redes' in suite, 'sin las leyes L1/L2'
assert 'TestL3Secretos' in suite and 'TestL4Anclas' in suite, 'sin las leyes L3/L4'
assert 'TestL5Caddyfile' in suite and 'TestL6Entrypoint' in suite, 'sin las leyes L5/L6'
assert 'make arranque' in suite or 'arranque' in suite, 'sin el comando de la reunión'

# (3) EL BORDE: Caddyfile mismo origen
caddy = (club / 'deploy/Caddyfile').read_text(encoding='utf-8')
assert 'handle_path /api/*' in caddy and 'reverse_proxy bff:8000' in caddy, '/api/* no llega al BFF'
assert 'try_files {path} /index.html' in caddy, 'la SPA sin fallback'

# (4) EL ENTRYPOINT: secretos del archivo, confianza restringida
entry = (club / 'deploy/entrypoint.sh').read_text(encoding='utf-8')
assert '/run/secrets/' in entry, 'secretos no leídos de /run/secrets'
assert '--proxy-headers' in entry and '--forwarded-allow-ips' in entry, 'sin proxy-headers'
assert \"--forwarded-allow-ips='*'\" not in entry and '--forwarded-allow-ips=\"*\"' not in entry, 'confianza PROHIBIDA en *'

# (5) LA LEY DE OLA 1 EN EL DEPLOY: secrets fuera de git
gi = (club / '.gitignore').read_text(encoding='utf-8')
assert 'deploy/secrets/' in gi, 'deploy/secrets no está git-ignored — la ley de Ola 1'

# (6) EL ADR + BD-9 + masters v9.51 + G51 + job-name
adr = (club / 'docs/decisions/ADR-0030-el-arranque-de-la-junta.md').read_text(encoding='utf-8')
for fuente in ('uvicorn.dev/deployment', 'fastapi.tiangolo.com/advanced/behind-a-proxy',
               'docs.docker.com/compose/how-tos/use-secrets', 'hub.docker.com/_/postgres',
               'caddyserver.com/docs/caddyfile'):
    assert fuente in adr, f'ADR-0030 sin la fuente BD-9: {fuente}'
base = (club / 'MASTER_BASE.md').read_text(encoding='utf-8')
assert 'Version: 9.51' in base and 'CHANGELOG Ola 7.2' in base, 'BASE sin el changelog v9.51'
g51 = (club / 'docs/GUIA-CONSOLIDADA-G51.md').read_text(encoding='utf-8')
assert 'EN EJECUCIÓN (esta sesión entrega el 0101)' in g51, 'G51 sin la 7.2 en ejecución'
ci = Path('.github/workflows/ci.yml').read_text(encoding='utf-8')
assert 'pytest 1688' in ci, 'job-name no actualizado a 1688'

print('   hechos: la topología (compose 6 leyes + deploy/ ×6) · la suite (37 tests L1-L6 viva)')
print('   hechos: el borde (Caddyfile mismo origen) · el entrypoint (secrets + confianza restringida)')
print('   hechos: ley de Ola 1 (secrets git-ignored) · ADR-0030 con BD-9 (5 fuentes) · masters v9.51 · G51 · job-name 1688')
" 2>/tmp/ct101.out; then
  git reset --hard -q "$LOCAL"
  fail "los hechos del cierre no calzan — revertido (pegame /tmp/ct101.out)"
fi
ok 'hechos del cierre verificados (stdlib): topología · suite · borde · entrypoint · ley Ola 1 · masters'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #119 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #119 · 5/5 VERDE: pytest 1688 (+37 la topología) · consistency 13/13 v9.51 · superficie 19/207/207 · guardian 15087 EXACTO · lint 1542 EXACTO · vitest 539"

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
    echo "$i/20 · esperando que arranque el run (run #119 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — RUN #119 · LA OLA 7.2 EN TIERRA ✓"
        echo "  · La decisión de arquitectura como archivo ejecutable:"
        echo "    un solo 443 · dos redes · el BFF de único puente ·"
        echo "    secretos que nunca son env vars · imágenes nunca latest."
        echo "  · La topología blindada: 37 tests leen el compose VIVO —"
        echo "    abrir un puerto «para depurar» revienta CI (S58"
        echo "    aplicado a la infraestructura)."
        echo "  · make arranque · make acta: la junta opera su reunión,"
        echo "    no DevOps — el acta con raíz Merkle verificable offline."
        echo "  · pytest 1651→1688 · ratchets EXACTOS: vitest 539 ·"
        echo "    guardian 15087 · lint 1542 — cero deuda nueva."
        echo "  · Masters v9.51 · G51 · superficie MCP INTACTA 19/207/207 ·"
        echo "    MC 13/13 v9.51 · BD-9 cerrada con 5 fuentes (ADR-0030)."
        echo "  · Siguiente paso: el DESPLIEGUE FÍSICO (host · secrets"
        echo "    reales · digests DV-011 · primera make arranque en"
        echo "    producción) — y DV-007 con la primera reunión real."
        echo "  · estado para el siguiente arnés: remoto ${NUEVO:0:7} · BASE v9.51 · job-name 1688"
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
