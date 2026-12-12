#!/usr/bin/env bash
# APLICAR-21TRIS.sh — v2.1 · Ola 2.1-tris: vertical member_engagement (5 entidades)
# Todo el output a download/ola2/OUT-APLICAR-21TRIS.txt (protocolo tee).
#
#   FLUJOS (auto-detectados en PASO 0 — POR ÁRBOL, no por subject del
#   commit: objetivo y a prueba de encoding/Windows/logOutputEncoding):
#     A · FRESCO: estás en audit/p2c3 @ ab176ab (G20.1 cerrado) →
#         branch audit/ola2tris → am 0015 → gates → push → CI → ff a p2c3.
#     B · RETRY: ya estás en audit/ola2tris con el 0015 aplicado
#         (4/4 archivos del vertical en el árbol) → re-verifica gates
#         (PASO 3 corre en AMBOS modos) → push → CI → ff. Sin re-am.
#   DONE-detect en ambos: si el vertical ya está en audit/p2c3, frena.
#   Estado no reconocido → imprime diagnóstico (últimos commits + sonda)
#   y frena: mandame el OUT.
#
#   0015: vertical member_engagement — el dominio membership que el
#   master v9.15 fijó primero (event es sync, su propia ola):
#   5 tablas (engagement_profiles · reactivation_campaigns ·
#   loyalty_rewards · member_feedback · referrals) + repo async
#   contrato EXACTO del in-memory + alembic 0003 + bootstrap swap +
#   CI persistence + suite 6 (write→restart→read REAL) + evidencia.
set -uo pipefail
export PYTHONUTF8=1 PYTHONIOENCODING=utf-8
REPO_SLUG="AnSoMo28/MCPBoardofDirectors"
BASE_SHA="${BASE_SHA:-ab176ab}"  # punta del G20.1 cerrado (run #23 VERDE)
APP="club-platform-castillo_country_club"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }

mkdir -p download/ola2
OUT="download/ola2/OUT-APLICAR-21TRIS.txt"
exec > >(tee "$OUT") 2>&1
say(){ printf '\n═══ %s ═══\n' "$*"; }
fail(){ printf '\n⛔ %s\n   Pará acá y mandame download/ola2/OUT-APLICAR-21TRIS.txt (lo tiene TODO).\n' "$*"; exit 1; }
PY="$(command -v python 2>/dev/null || command -v python3 2>/dev/null || true)"
[ -n "$PY" ] || fail "no encontré python en PATH"

say "PASO 0 · Pre-flight (detecta tu estado)"
[ -z "$(git status --porcelain | grep -v '^??')" ] || fail "tree sucio — commiteá o stash-eá antes"
BR="$(git branch --show-current)"
P2C3="$(git rev-parse -q --verify --short audit/p2c3 2>/dev/null || echo "")"
TRIS="$(git rev-parse -q --verify --short audit/ola2tris 2>/dev/null || echo "")"
[ -n "$P2C3" ] || fail "no existe la rama audit/p2c3"
HEAD7="$(git rev-parse --short HEAD)"

MODE=""
# Sonda por ÁRBOL (v2.1): el vertical son estos 4 archivos nuevos — existen
# o no existen. Objetivo, sin grep del subject (que en MINGW64/Windows puede
# no matchear por encoding) y sin depender del nombre de la rama.
has_tris(){ git cat-file -e "HEAD:$APP/backend/src/club_mcp/db/orm/engagement_orm.py" 2>/dev/null \
         && git cat-file -e "HEAD:$APP/backend/src/club_mcp/db/orm/repositories/engagement_repo.py" 2>/dev/null \
         && git cat-file -e "HEAD:$APP/backend/alembic/versions/0003_engagement.py" 2>/dev/null \
         && git cat-file -e "HEAD:$APP/backend/tests/unit/persistence/test_engagement_persistence.py" 2>/dev/null; }
# DONE-detect PRIMERO (defensivo: gana aunque BASE_SHA esté mal seteado)
if git cat-file -e "audit/p2c3:$APP/backend/src/club_mcp/db/orm/engagement_orm.py" 2>/dev/null; then
  fail "la 2.1-tris YA está cerrada en audit/p2c3 — no re-corras nada. El siguiente paso es el bump G21 de masters (v9.15 → v9.16)"
elif has_tris; then
  MODE="RETRY"
  echo "HEAD: $(git rev-parse --short HEAD) en '$BR' — 4/4 archivos del vertical presentes (0015 aplicado)"
  echo "✓ RETRY: gates locales (PASO 3) → push → CI → ff — SIN re-aplicar el parche"
elif [ "$BR" = "audit/p2c3" ] && [ "$HEAD7" = "$BASE_SHA" ]; then
  MODE="FRESH"
  echo "HEAD: $HEAD7 — esperado $BASE_SHA (punta del G20.1 cerrado, run #23 VERDE)"
  echo "✓ FRESCO: creo audit/ola2tris y aplico el 0015 (vertical engagement)"
else
  REMQ="$(git ls-remote origin -h refs/heads/audit/p2c3 2>/dev/null | cut -c1-7)"
  say "PASO 0 · Diagnóstico de estado (no reconocido)"
  echo "  estás en '$BR' @ $HEAD7 — audit/p2c3 local: ${P2C3:-?} · remoto: ${REMQ:-inaccesible}"
  echo "  últimos commits de '$BR':"
  git log --oneline -3 2>/dev/null | sed 's/^/    /'
  echo "  sonda por árbol (v2.1):"
  for f in "src/club_mcp/db/orm/engagement_orm.py" "src/club_mcp/db/orm/repositories/engagement_repo.py" "alembic/versions/0003_engagement.py" "tests/unit/persistence/test_engagement_persistence.py"; do
    if git cat-file -e "HEAD:$APP/backend/$f" 2>/dev/null; then echo "    ✓ $f"; else echo "    ✗ $f"; fi
  done
  fail "estado no reconocido: parate en audit/p2c3 @ $BASE_SHA (fresco) o en audit/ola2tris con el 0015 aplicado. Con el diagnóstico de arriba decime cuál es tu situación"
fi
REM="$(git ls-remote origin -h refs/heads/audit/p2c3 2>/dev/null | cut -c1-7)"
if [ -n "$REM" ] && [ "$REM" != "$BASE_SHA" ]; then
  echo "  · NOTE: origin/audit/p2c3 está en $REM (local $BASE_SHA) — hacé git pull --ff-only antes si hace falta"
fi

if [ "$MODE" = "FRESH" ]; then
say "PASO 1 · Integridad del parche"
bash -n download/ola2/APLICAR-21TRIS.sh || fail "APLICAR-21TRIS.sh llegó truncado del paste"
P15="download/ola2/0015-feat-Ola2.1tris-vertical-member_engagement-5-tablas-repo-async-suite.patch"
[ -f "$P15" ] || fail "falta el 0015 en download/ola2/"
grep -q "^diff --git" "$P15" || fail "$P15 sin diff — truncado"
grep -q "^From " "$P15" || fail "$P15 sin From-line — mbox corrupto"
echo "  ✓ 0015 íntegro ($(grep -c '^diff --git' "$P15") archivos)"

say "PASO 2 · am 0015 en audit/ola2tris"
git checkout -b audit/ola2tris || fail "creación de audit/ola2tris falló"
git am --keep-cr "$P15" \
  || { git am --abort 2>/dev/null; fail "git am falló — mandame el OUT"; }
echo "✓ vertical aplicado @ $(git rev-parse --short HEAD)"
git log --oneline -2
fi  # FRESH (pasos 1-2)

say "PASO 3 · Verificación local (py_compile + suite · corre en FRESCO y RETRY)"
cd "$APP/backend" || fail "no encuentro $APP/backend/"
"$PY" - <<'PYEOF' || { cd ../..; fail "py_compile falló — traceback arriba, mandame el OUT"; }
import glob, py_compile
files = (glob.glob("src/club_mcp/db/orm/engagement_orm.py")
         + glob.glob("src/club_mcp/db/orm/repositories/engagement_repo.py")
         + glob.glob("alembic/versions/0003_engagement.py")
         + glob.glob("tests/unit/persistence/test_engagement_persistence.py"))
n = 0
for f in files:
    py_compile.compile(f, doraise=True); n += 1
print("py_compile OK (%d archivos)" % n)
PYEOF
echo "  ✓ py_compile completo"
# PASO 3 (v2): espeja el CI real — uv sync --frozen --extra dev (lock exacto
# + extra dev, donde vive aiosqlite>=0.20 desde Ola 2.1e). Sin extra, uv run
# sincroniza el .venv al set base y PODA aiosqlite → 6/6 tests mueren en el
# fixture (_reset_backend → create_async_engine) sin tocar el repo: ese rojo
# es del ARNÉS, no del 0015 (verificado contra GitHub @ ab176ab: pyproject
# dev extra + uv.lock 0.22.1 + ci.yml "uv sync --frozen --extra dev").
UVARGS="--frozen --extra dev"
if command -v uv >/dev/null 2>&1 && uv sync $UVARGS >/dev/null 2>&1; then
  uv run --no-sync pytest tests/unit/persistence/test_engagement_persistence.py -q -p no:unraisableexception \
    && echo "  ✓ suite engagement VERDE local (6 tests · sqlite async real)" \
    || fail "suite engagement ROJA local — el gate dice la verdad, NO avances"
  uv run --no-sync pytest tests/unit/agents/test_member_engagement_agent.py -q -p no:unraisableexception \
    && echo "  ✓ contrato agente 42/42 (radio 0)" \
    || fail "contrato agente engagement rompió — algo tocó el in-memory"
else
  echo "  · NOTE v2: sin env uv local usable (sync falló o uv ausente) — CI corre el gate duro (persistence contra pgvector real con --extra dev)."
fi
cd ../..

say "PASO 4 · Push audit/ola2tris"
export HEAD_FULL="$(git rev-parse HEAD)"
git push -u origin audit/ola2tris || fail "push rechazado — NO fuerces; mandame el OUT"
echo "✓ audit/ola2tris en GitHub — CI arrancó (5 jobs · persistence auth+family+engagement)"

say "PASO 5 · CI (poll por head_sha — hasta 10 min)"
v=""; noapi=0
for i in $(seq 1 20); do
  v=$(curl -sG --max-time 15 "https://api.github.com/repos/${REPO_SLUG}/actions/runs" \
        --data-urlencode "branch=audit/ola2tris" \
        --data-urlencode "head_sha=${HEAD_FULL}" \
        --data-urlencode "per_page=5" \
      | "$PY" -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    print("NOAPI"); raise SystemExit
if not isinstance(d, dict) or "workflow_runs" not in d:
    print("NOAPI"); raise SystemExit
runs = [r for r in d.get("workflow_runs", []) if r.get("name") == "CI"]
if not runs:
    print("PENDING"); raise SystemExit
r = runs[0]
if r.get("status") != "completed":
    print("RUNNING"); raise SystemExit
print("GREEN" if r.get("conclusion") == "success" else "RED " + r.get("html_url", ""))
' 2>/dev/null)
  case "$v" in
    GREEN) break ;;
    RED*)  echo "$v"; fail "CI ROJO — regla §8: no toqués nada, mandame el OUT completo (sospechá del paso persistence: engagement contra pgvector real)" ;;
    RUNNING) echo "  $i/20 · corriendo..." ;;
    PENDING) echo "  $i/20 · el run aún no aparece..." ;;
    NOAPI)  noapi=$((noapi+1)); echo "  $i/20 · sin acceso API (rate limit — puedo verificarlo yo desde afuera si me avisás)"; [ "$noapi" -ge 3 ] && break ;;
    *) echo "  $i/20 · $v" ;;
  esac
  sleep 30
done
if [ "$v" != "GREEN" ]; then
  echo
  echo "No pude confirmarlo solo. Abrí:"
  echo "  https://github.com/${REPO_SLUG}/actions"
  echo "rama audit/ola2tris — el paso persistence ahora dice"
  echo "'auth + family + engagement' (15 tests de persistencia)."
  read -r -p "¿Los 5 jobs están verdes? [s/N] " ans
  case "$ans" in s|S) ;; *) fail "CI no confirmado en verde" ;; esac
fi
echo "✓ CI VERDE — engagement persiste contra pgvector REAL (write→restart→read)"

say "PASO 6 · Merge ff a audit/p2c3 + push"
git checkout audit/p2c3 || fail "checkout audit/p2c3 falló"
git merge --ff-only audit/ola2tris >/dev/null 2>&1 || fail "ff falló — mandame el OUT"
git push origin audit/p2c3 || fail "push de audit/p2c3 rechazado — NO fuerces"
echo "✓ audit/p2c3 = $(git rev-parse --short HEAD)"

printf '\n═════════════════════════════════════════════════════════════\n'
printf '✅ OLA 2.1-TRIS CERRADA — vertical member_engagement persistente\n'
printf '   5 entidades en tablas (profiles · campaigns · rewards ·\n'
printf '   feedback · referrals) · alembic 0003 · contrato 42/42\n'
printf '   swap opt-in (junto a family) · Q-PER-01 → 16 repos\n\n'
printf '   SIGUIENTE: bump G21 de masters (v9.15 → v9.16) cuando\n'
printf '   quieras — o la próxima vertical (event: su propia ola,\n'
printf '   es sync). El master v9.15 tiene el mapa.\n'
printf '═════════════════════════════════════════════════════════════\n'
printf '\nTodo el detalle quedó en %s — subilo si algo se corta.\n' "$OUT"
