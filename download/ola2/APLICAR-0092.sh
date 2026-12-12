#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# APLICAR-0092.sh · parche 0092 = feat(Ola6.6): Q-SK-01 — skills operativas
# gobernadas (BASE = tip del 0091, se resuelve dinámicamente: v9.41 en
# masters + arranque.py presente + skills ausentes = exactamente el estado
# post-0091).
#
# La segunda mitad de la secuencia: el guardian skills del acta pasa de
# 'ausente' a VERDE — el conocimiento procedural del club viaja atestado.
#
# v1 · PROBADO POR EJECUCIÓN EN SANDBOX contra el repo público real:
#   clon @ 2713423 + 0091 + 0092 → am OK · MC 13/13 v9.42 (bump G48) ·
#   acta con los SEIS guardianes VERDES (smoke ejecutado) · pytest
#   1591 passed medido con config de CI. Parche PINeado por md5
#   (02aa9425c411c1d3412fcd9aa5c6c8f3).
#
# LEY 12 ✓ — el commit del parche lleva su línea 'vanguardia:'.
# ════════════════════════════════════════════════════════════════════════
set -u

PARCHE_MD5='02aa9425c411c1d3412fcd9aa5c6c8f3'
RAMA='audit/p2c3'
CLUB='club-platform-castillo_country_club'

fail()  { printf '✗ %s\n' "$1" >&2; printf '✗ ABORTADO — sin commit · sin push · árbol intacto\n' >&2; exit 1; }
ok()    { printf '✓ %s\n' "$*"; }
secc()  { printf '\n── %s\n' "$*"; }

secc 'PASO 0 · preflight (solo lectura — aborta si algo no calza)'
echo '══ APLICAR-0092 · parche 0092 (feat(Ola6.6): Q-SK-01 skills operativas gobernadas · ADR-0023 · guardian skills → VERDE · run #108 esperado) · v1 probado-en-sandbox ══'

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

# BASE dinámica: el tip remoto DEBE ser exactamente HEAD del 0091
# (verificado por anclas de árbol: 0091 presente, 0092 ausente)
REMOTO=$(git ls-remote origin "refs/heads/$RAMA" 2>/dev/null | awk '{print $1}')
[ -n "$REMOTO" ] || fail "no pude leer origin/$RAMA (¿red?)"
LOCAL=$(git rev-parse HEAD)
[ "$LOCAL" = "$REMOTO" ] || fail "HEAD local ${LOCAL:0:12} ≠ origin/$RAMA ${REMOTO:0:12} — el remoto se movió o estás atrás: fetch + revisar"
ok "HEAD local == origin/$RAMA @ ${LOCAL:0:12} (dinámico: el tip del 0091)"

# anclas: el árbol está exactamente entre 0091 y 0092
grep -q "Version: 9.41" "$CLUB/MASTER_BASE.md" || fail "masters no están en v9.41 — ¿se aplicó el 0091? (corré APLICAR-0091.sh primero)"
[ -f "$CLUB/backend/src/club_mcp/gobierno/arranque.py" ] || fail "arranque.py ausente — el 0091 no está aplicado"
[ -f "$CLUB/backend/src/club_mcp/gobierno/skills.py" ] && fail "gobierno/skills.py YA existe — ¿0092 ya aplicado?"
[ -f "$CLUB/backend/src/club_mcp/skills/INDICE.json" ] && fail "skills/INDICE.json YA existe — estado inesperado"
grep -q "pytest 1576" .github/workflows/ci.yml || fail "job-name 1576 ausente — el 0091 no está aplicado"
ok "BASE dinámica verificada por anclas: v9.41 · arranque.py presente · skills ausentes (exactamente post-0091)"

PARCHE="$SCRIPT_DIR/0092-feat-Ola6.6-Q-SK-01-skills-gobernadas.patch"
[ -f "$PARCHE" ] || fail "parche no hallado: $PARCHE"
MD5=$(md5sum "$PARCHE" 2>/dev/null | awk '{print $1}')
[ "$MD5" = "$PARCHE_MD5" ] || fail "md5 del parche ≠ pin ($MD5 ≠ $PARCHE_MD5) — descargalo de nuevo"
ok "parche 0092 presente · md5 $MD5 == pin (compuesto y verificado en sandbox contra el repo público)"

grep -q $'\r' "$PARCHE" && fail 'el parche contiene CR — descargalo de nuevo'
ok "parche LF puro"

PY=$(command -v python || command -v python3) || fail 'python no disponible'

secc 'PASO 1 · git am + MC real del repo + push'

git am "$PARCHE" || { git am --abort >/dev/null 2>&1; fail 'git am rechazó el parche — repo intacto'; }
NUEVO=$(git rev-parse HEAD)
ok "0092 aplicado @ ${NUEVO:0:12} · autor $(git log -1 --format='%an <%ae>')"

if ! "$PY" "$CLUB/scripts/verify-master-consistency.py" >/tmp/mc92.out 2>&1; then
  git reset --hard -q "$LOCAL"
  fail "MC del repo ROJO — revertido (pegame /tmp/mc92.out)"
fi
grep -q "13/13" /tmp/mc92.out || { git reset --hard -q "$LOCAL"; fail 'MC no reportó 13/13 — revertido'; }
ok 'MC 13/13 v9.42 — verify-master-consistency.py exit 0 (bump G48 absorbido)'

NARCH=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d '[:space:]')
[ "$NARCH" = "14" ] || { git reset --hard -q "$LOCAL"; fail "el commit tocó $NARCH archivos (≠14) — revertido"; }
ok "estructura: exactamente 14 archivos (módulo + 6 skills + índice + suite + ADR-0023 + 3 masters + ci.yml)"

# el golden de la ola: las 6 skills declaradas con sha que calzan.
# Verificación STDLIB PURA (doctrina H-11 de las CLI standalone): no
# importa club_mcp — re-deriva los shas del índice contra los archivos
# vivos con hashlib+json solos. Funciona con CUALQUIER python ≥3.8, sin
# venv, sin deps, sin red. (El guardian completo con acta corre en CI.)
if ! "$PY" -c "
import hashlib, json, sys
from pathlib import Path
base = Path('$CLUB/backend/src/club_mcp/skills')
idx = json.loads((base / 'INDICE.json').read_text(encoding='utf-8'))
declaradas = idx['skills']
archivos = {p.name for p in base.glob('*.md')}
assert set(declaradas) == archivos, f'conjunto ≠: {set(declaradas) ^ archivos}'
assert len(declaradas) == 6, f'{len(declaradas)} ≠ 6 skills'
for nombre, sha in declaradas.items():
    vivo = hashlib.sha256((base / nombre).read_text(encoding='utf-8').encode()).hexdigest()
    assert vivo == sha, f'{nombre}: sha mutado'
print('   índice-ley VERDE · 6 skills · shas calzan')
" 2>/tmp/sk92.out; then
  git reset --hard -q "$LOCAL"
  fail "verificar_skills ROJO — revertido (pegame /tmp/sk92.out)"
fi
ok 'guardian skills VERDE: 6 skills verificadas · índice-ley calza (verificación stdlib del arnés; el acta completa corre en CI)'

git grep -q "pytest 1591" HEAD -- .github/workflows/ci.yml || { git reset --hard -q "$LOCAL"; fail 'job-name 1591 ausente'; }
ok 'job-name actualizado: pytest 1591 (1576+15 · medido en sandbox con config de CI)'

ok 'MC local COMPLETO — seguro pushear'
git show --stat --format='acta %H · %an <%ae> · %s' HEAD | head -5

git push origin "$RAMA" || { printf '✗ push falló — commit %s quedó LOCAL\n' "${NUEVO:0:12}"; printf '  reintenta: git push origin %s\n  descarta:  git reset --hard %s\n' "$RAMA" "$LOCAL" >&2; exit 1; }
ok "push ${LOCAL:0:7}..${NUEVO:0:7} $RAMA -> $RAMA (run #108 esperado)"

secc 'PASO 2 · CI por head_sha vía API pública (≤10 min · 20×30s)'
echo "esperado run #108 · 5/5 VERDE: pytest 1591 · consistency 13/13 v9.42 · superficie 19/207/207 · ruff ≤ 1282"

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
    echo "$i/20 · esperando que arranque el run (run #108 esperado)…"
  else
    echo "$i/20 · run #$RN · $ST"
    if [ "$ST" = "completed" ]; then
      if [ "$CC" = "success" ]; then
        echo ''
        echo "✓ CI VERDE — OLA 6.6 CERRADA EN TIERRA · Q-SK-01 ✓"
        echo "  · La secuencia 6.5→6.6 queda COMPLETA: arranque atestado +"
        echo "    skills atestadas. Las 6 skills operativas (aplicar-parche ·"
        echo "    responder-hit-red-team · rotar-pin-modelo · renovar-"
        echo "    presupuesto · exportar-bundle-evidencia · atender-"
        echo "    solicitud-tercero) viajan con sha en el índice-LEY, y el"
        echo "    guardian skills del acta las atestigua en el arranque."
        echo "  · «¿Qué sabía hacer?» se responde con el MISMO artefacto que"
        echo "    «¿qué estaba cargado?» — el evento del ledger los sella"
        echo "    juntos (ADR-0023)."
        echo "  · El índice es la ley: skill mutada/ausente/huérfana = DENY"
        echo "    nombrado — default-DENY de la era, aplicado al conocimiento."
        echo "  · Markdown, no runtime: legible por el director, blindado por"
        echo "    la suite. El harness ejecutable futuro se gobernaría desde"
        echo "    esta misma capa (declarado en ADR-0023, no bloqueado)."
        echo "  · Superficie MCP INTACTA 19/207/207 · pytest 1576→1591 · MC 13/13 v9.42"
        echo "  · Siguiente paso: bash download/ola2/MERGE-H4.sh (la era con"
        echo "    6.5+6.6 a master, FF puro) y Fase 2 tras él."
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
