#!/usr/bin/env bash
# APLICAR-22EVENTO.sh — v2.2 · Ola 2.2: vertical event (4 tablas + migración async del dominio)
# Todo el output a download/ola2/OUT-APLICAR-22EVENTO.txt (protocolo tee).
#
#   FLUJOS (auto-detectados en PASO 0 — POR ÁRBOL, no por subject del
#   commit: objetivo y a prueba de encoding/Windows/logOutputEncoding):
#     A · FRESCO: estás en audit/p2c3 @ 66a3655 (G21 cerrado) →
#         branch audit/ola22evento → am 0017 → am 0018 (fix win32) →
#         gates → push → CI → ff a p2c3.
#     B · RETRY: ya estás en audit/ola22evento con el 0017 aplicado
#         (4/4 archivos NUEVOS del vertical en el árbol) → auto-am del
#         0018 si falta (fix WinError 32 de la corrida local Windows)
#         → gates (PASO 3 corre en AMBOS modos) → push → CI → ff.
#   DONE-detect en ambos: si el vertical ya está en audit/p2c3, frena.
#   Estado no reconocido → imprime diagnóstico (últimos commits + sonda)
#   y frena: mandame el OUT.
#
#   0017: vertical event — la ola que la guía §5.3 registró como "su
#   propia ola con awaits + repo + gate" (FASE 2 = Events):
#   4 tablas (events · event_rsvps · event_vendors · event_program_items)
#   + repo async contrato EXACTO + MIGRACIÓN ASYNC del dominio (el
#   in-memory era sync total y el agente lo llamaba sin await: 35 awaits
#   agente · 25 async in-memory · tests + b4_tools) + alembic 0004 +
#   bootstrap swap + CI persistence + suite 6 (write→restart→read REAL)
#   + evidencia ola22-changelog.json.
#
#   0018 (v2.2): fix del ERROR de la corrida local Windows — 21 passed
#   + 1 error: el teardown del suite auth unlink-aba _persist_restart.db
#   con la conexión aiosqlite VIVA (la engine del route-login test que
#   no se disponía; Linux unlink OK con FD abierto — por eso CI nunca
#   lo vio; Win32 trona WinError 32). Fix: dispose en el finally del
#   test + unlink resiliente (retry GC). En FRESH el 0018 va detrás
#   del 0017; en RETRY se auto-aplica si el árbol no lo tiene.
set -uo pipefail
export PYTHONUTF8=1 PYTHONIOENCODING=utf-8
REPO_SLUG="AnSoMo28/MCPBoardofDirectors"
BASE_SHA="${BASE_SHA:-66a3655}"  # punta del G21 cerrado (CI VERDE, run en 7 polls)
APP="club-platform-castillo_country_club"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }

mkdir -p download/ola2
OUT="download/ola2/OUT-APLICAR-22EVENTO.txt"
exec > >(tee "$OUT") 2>&1
say(){ printf '\n═══ %s ═══\n' "$*"; }
fail(){ printf '\n⛔ %s\n   Pará acá y mandame download/ola2/OUT-APLICAR-22EVENTO.txt (lo tiene TODO).\n' "$*"; exit 1; }
PY="$(command -v python 2>/dev/null || command -v python3 2>/dev/null || true)"
[ -n "$PY" ] || fail "no encontré python en PATH"

say "PASO 0 · Pre-flight (detecta tu estado)"
[ -z "$(git status --porcelain | grep -v '^??')" ] || fail "tree sucio — commiteá o stash-eá antes"
BR="$(git branch --show-current)"
P2C3="$(git rev-parse -q --verify --short audit/p2c3 2>/dev/null || echo "")"
EVENTO="$(git rev-parse -q --verify --short audit/ola22evento 2>/dev/null || echo "")"
[ -n "$P2C3" ] || fail "no existe la rama audit/p2c3"
HEAD7="$(git rev-parse --short HEAD)"

MODE=""
# Sonda por ÁRBOL (v2.1): el vertical son estos 4 archivos NUEVOS + la
# tabla events en el ORM. Existen o no existen — objetivo, sin grep del
# subject (MINGW64/Windows puede no matchear por encoding).
has_evento(){ git cat-file -e "HEAD:$APP/backend/src/club_mcp/db/orm/event_orm.py" 2>/dev/null \
         && git cat-file -e "HEAD:$APP/backend/src/club_mcp/db/orm/repositories/event_repo.py" 2>/dev/null \
         && git cat-file -e "HEAD:$APP/backend/alembic/versions/0004_event.py" 2>/dev/null \
         && git cat-file -e "HEAD:$APP/backend/tests/unit/persistence/test_event_persistence.py" 2>/dev/null; }
# DONE-detect PRIMERO (defensivo: gana aunque BASE_SHA esté mal seteado)
if git cat-file -e "audit/p2c3:$APP/backend/src/club_mcp/db/orm/event_orm.py" 2>/dev/null; then
  fail "la Ola 2.2 YA está cerrada en audit/p2c3 — no re-corras nada. El siguiente paso es el bump G22 de masters (v9.16 → v9.17)"
elif has_evento; then
  MODE="RETRY"
  echo "HEAD: $(git rev-parse --short HEAD) en '$BR' — 4/4 archivos del vertical presentes (0017 aplicado)"
  echo "✓ RETRY: fix 0018 (si falta) → gates locales (PASO 3) → push → CI → ff"
elif [ "$BR" = "audit/p2c3" ] && [ "$HEAD7" = "$BASE_SHA" ]; then
  MODE="FRESH"
  echo "HEAD: $HEAD7 — esperado $BASE_SHA (punta del G21 cerrado, CI VERDE)"
  echo "✓ FRESCO: creo audit/ola22evento y aplico el 0017 (vertical event)"
else
  REMQ="$(git ls-remote origin -h refs/heads/audit/p2c3 2>/dev/null | cut -c1-7)"
  say "PASO 0 · Diagnóstico de estado (no reconocido)"
  echo "  estás en '$BR' @ $HEAD7 — audit/p2c3 local: ${P2C3:-?} · remoto: ${REMQ:-inaccesible}"
  echo "  últimos commits de '$BR':"
  git log --oneline -3 2>/dev/null | sed 's/^/    /'
  echo "  sonda por árbol (v2.1):"
  for f in "src/club_mcp/db/orm/event_orm.py" "src/club_mcp/db/orm/repositories/event_repo.py" "alembic/versions/0004_event.py" "tests/unit/persistence/test_event_persistence.py"; do
    if git cat-file -e "HEAD:$APP/backend/$f" 2>/dev/null; then echo "    ✓ $f"; else echo "    ✗ $f"; fi
  done
  fail "estado no reconocido: parate en audit/p2c3 @ $BASE_SHA (fresco) o en audit/ola22evento con el 0017 aplicado. Con el diagnóstico de arriba decime cuál es tu situación"
fi
REM="$(git ls-remote origin -h refs/heads/audit/p2c3 2>/dev/null | cut -c1-7)"
if [ -n "$REM" ] && [ "$REM" != "$BASE_SHA" ]; then
  echo "  · NOTE: origin/audit/p2c3 está en $REM (local $BASE_SHA) — hacé git pull --ff-only antes si hace falta"
fi

if [ "$MODE" = "FRESH" ]; then
say "PASO 1 · Integridad de los parches"
bash -n download/ola2/APLICAR-22EVENTO.sh || fail "APLICAR-22EVENTO.sh llegó truncado del paste"
P17="download/ola2/0017-feat-Ola2.2-vertical-event-4-tablas-repo-async-suite.patch"
P18="download/ola2/0018-fix-Ola2.2-win32-teardown-auth-dispose-unlink-resiliente.patch"
P19="download/ola2/0019-fix-Ola2.2-mypy-ratchet-744a733-enums-readpath-pairkey-tipado.patch"
for p in "$P17" "$P18" "$P19"; do
  [ -f "$p" ] || fail "falta $(basename "$p") en download/ola2/"
  grep -q "^diff --git" "$p" || fail "$(basename "$p") sin diff — truncado"
  grep -q "^From " "$p" || fail "$(basename "$p") sin From-line — mbox corrupto"
done
echo "  ✓ 0017 íntegro ($(grep -c '^diff --git' "$P17") archivos) + 0018 íntegro ($(grep -c '^diff --git' "$P18") archivos) + 0019 íntegro ($(grep -c '^diff --git' "$P19") archivos)"

say "PASO 2 · am 0017 + 0018 + 0019 en audit/ola22evento"
git checkout -b audit/ola22evento || fail "creación de audit/ola22evento falló"
git am --keep-cr "$P17" \
  || { git am --abort 2>/dev/null; fail "git am 0017 falló — mandame el OUT"; }
echo "✓ vertical aplicado @ $(git rev-parse --short HEAD)"
git am --keep-cr "$P18" \
  || { git am --abort 2>/dev/null; fail "git am 0018 falló — mandame el OUT"; }
echo "✓ fix win32 aplicado @ $(git rev-parse --short HEAD)"
git am --keep-cr "$P19" \
  || { git am --abort 2>/dev/null; fail "git am 0019 falló — mandame el OUT"; }
echo "✓ fix mypy ratchet aplicado @ $(git rev-parse --short HEAD)"
git log --oneline -4
fi  # FRESH (pasos 1-2)

if [ "$MODE" = "RETRY" ]; then
say "PASO 2b · RETRY: fixes 0018/0019 si faltan (win32 + mypy ratchet del run #28)"
# El 0018 cambia tests/unit/persistence/test_auth_persistence.py — sondeo
# por contenido: el unlink resiliente usa gc.collect (el original no).
if git show "HEAD:$APP/backend/tests/unit/persistence/test_auth_persistence.py" 2>/dev/null | grep -q "WinError 32"; then
  echo "  ✓ 0018 ya está en el árbol"
else
  P18="download/ola2/0018-fix-Ola2.2-win32-teardown-auth-dispose-unlink-resiliente.patch"
  [ -f "$P18" ] || fail "falta el 0018 en download/ola2/ — el RETRY lo necesita para pasar el gate de persistencia en Windows"
  grep -q "^diff --git" "$P18" || fail "0018 sin diff — truncado"
  grep -q "^From " "$P18" || fail "0018 sin From-line — mbox corrupto"
  git am --keep-cr "$P18" \
    || { git am --abort 2>/dev/null; fail "git am 0018 falló — mandame el OUT"; }
  echo "  ✓ 0018 aplicado @ $(git rev-parse --short HEAD) — el teardown ya no trona en Windows"
fi
# El 0019 cambia orm/repositories/event_repo.py — sondeo por contenido:
# el read-path reconstruye enums (EventCategory(r.category)); el vertical
# original pasaba el str crudo a Pydantic.
if git show "HEAD:$APP/backend/src/club_mcp/db/orm/repositories/event_repo.py" 2>/dev/null | grep -q "EventCategory(r.category)"; then
  echo "  ✓ 0019 ya está en el árbol"
else
  P19="download/ola2/0019-fix-Ola2.2-mypy-ratchet-744a733-enums-readpath-pairkey-tipado.patch"
  [ -f "$P19" ] || fail "falta el 0019 en download/ola2/ — CI run #28 tronó en mypy ratchet (744 > 735); sin esto vuelve a tronar"
  grep -q "^diff --git" "$P19" || fail "0019 sin diff — truncado"
  grep -q "^From " "$P19" || fail "0019 sin From-line — mbox corrupto"
  git am --keep-cr "$P19" \
    || { git am --abort 2>/dev/null; fail "git am 0019 falló — mandame el OUT"; }
  echo "  ✓ 0019 aplicado @ $(git rev-parse --short HEAD) — mypy debt 744→733 (≤ 735)"
fi
fi  # RETRY (paso 2b)

say "PASO 3 · Verificación local (py_compile + suite · corre en FRESCO y RETRY)"
cd "$APP/backend" || fail "no encuentro $APP/backend/"
"$PY" - <<'PYEOF' || { cd ../..; fail "py_compile falló — traceback arriba, mandame el OUT"; }
import glob, py_compile
files = (glob.glob("src/club_mcp/db/orm/event_orm.py")
         + glob.glob("src/club_mcp/db/orm/repositories/event_repo.py")
         + glob.glob("alembic/versions/0004_event.py")
         + glob.glob("tests/unit/persistence/test_event_persistence.py")
         + glob.glob("src/club_mcp/agents/event_orchestrator.py")
         + glob.glob("src/club_mcp/db/repositories/event_repo.py"))
n = 0
for f in files:
    py_compile.compile(f, doraise=True); n += 1
print("py_compile OK (%d archivos)" % n)
PYEOF
echo "  ✓ py_compile completo (incluye la migración async del dominio)"
# PASO 3 (v2): espeja el CI real — uv sync --frozen --extra dev (lock
# exacto + extra dev, donde vive aiosqlite>=0.20 desde Ola 2.1e).
UVARGS="--frozen --extra dev"
if command -v uv >/dev/null 2>&1 && uv sync $UVARGS >/dev/null 2>&1; then
  uv run --no-sync pytest tests/unit/persistence/test_event_persistence.py -q -p no:unraisableexception \
    && echo "  ✓ suite event VERDE local (6 tests · sqlite async real)" \
    || fail "suite event ROJA local — el gate dice la verdad, NO avances"
  uv run --no-sync pytest tests/unit/persistence -q -p no:unraisableexception \
    && echo "  ✓ persistencia 21/21 (auth + family + engagement + event)" \
    || fail "persistencia ROJA local — algo rompió un vertical anterior, NO avances"
  uv run --no-sync pytest tests/unit/agents/test_event_orchestrator.py -q -p no:unraisableexception \
    && echo "  ✓ contrato agente event 50/50 (migración async: radio 0 en lógica)" \
    || fail "contrato agente event rompió — mandame el OUT"
  # PASO 3 (v2.3 — lección del run #28): el ratchet mypy es reproducible
  # LOCAL bajo el mismo lock del CI. Correrlo acá = jamás volver a
  # pushear CI-rojo por deuda mypy. Extraemos la cifra con el MISMO
  # parser del ci.yml (Found N errors) y comparamos contra la baseline.
  MY=$(uv run --no-sync mypy src/club_mcp 2>&1 | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' | tr -d '\r' | grep -aoE 'Found [0-9]+ errors' | grep -oE '[0-9]+' | head -1)
  if [ -n "$MY" ]; then
    BASE="$("$PY" -c "import json;print(json.load(open('docs/evidence/ci-baseline.json'))['mypy_errors'])" 2>/dev/null || echo 735)"
    echo "  · mypy local (lock del CI): $MY errores (baseline $BASE)"
    [ "$MY" -le "$BASE" ] \
      && echo "  ✓ mypy ratchet VERDE local ($MY ≤ $BASE) — CI run #28 (744) era el 0017 sin 0019" \
      || fail "mypy ratchet ROJO local ($MY > $BASE) — exactamente lo que tronó el run #28; NO puches"
  else
    echo "  · NOTE mypy: no pude extraer la cifra local — CI corre el ratchet igual (regla Q-CI-05)"
  fi
else
  echo "  · NOTE v2: sin env uv local usable (sync falló o uv ausente) — CI corre el gate duro (persistence contra pgvector real con --extra dev)."
fi
cd ../..

say "PASO 4 · Push audit/ola22evento"
export HEAD_FULL="$(git rev-parse HEAD)"
git push -u origin audit/ola22evento || fail "push rechazado — NO fuerces; mandame el OUT"
echo "✓ audit/ola22evento en GitHub — CI arrancó (5 jobs · persistence auth+family+engagement+event)"

say "PASO 5 · CI (poll por head_sha — hasta 10 min)"
v=""; noapi=0
for i in $(seq 1 20); do
  v=$(curl -sG --max-time 15 "https://api.github.com/repos/${REPO_SLUG}/actions/runs" \
        --data-urlencode "branch=audit/ola22evento" \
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
    RED*)  echo "$v"; fail "CI ROJO — regla §8: no toqués nada, mandame el OUT completo (sospechá del paso persistence: event contra pgvector real)" ;;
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
  echo "rama audit/ola22evento — el paso persistence ahora dice"
  echo "'auth + family + engagement + event' (21 tests de persistencia)."
  read -r -p "¿Los 5 jobs están verdes? [s/N] " ans
  case "$ans" in s|S) ;; *) fail "CI no confirmado en verde" ;; esac
fi
echo "✓ CI VERDE — event persiste contra pgvector REAL (write→restart→read)"

say "PASO 6 · Merge ff a audit/p2c3 + push"
git checkout audit/p2c3 || fail "checkout audit/p2c3 falló"
git merge --ff-only audit/ola22evento >/dev/null 2>&1 || fail "ff falló — mandame el OUT"
git push origin audit/p2c3 || fail "push de audit/p2c3 rechazado — NO fuerces"
echo "✓ audit/p2c3 = $(git rev-parse --short HEAD)"

printf '\n════════════════════════════════════════════════════════════\n'
printf '✅ OLA 2.2 CERRADA — vertical event persistente\n'
printf '   4 tablas (events · rsvps · vendors · program) · alembic 0004\n'
printf '   MIGRACIÓN ASYNC del dominio (35 awaits agente · 25 async\n'
printf '   in-memory) · contrato 50/50 · swap opt-in · Q-PER-01 → 15\n\n'
printf '   SIGUIENTE: bump G22 de masters (v9.16 → v9.17) cuando\n'
printf '   quieras — o la próxima vertical de las 15 restantes.\n'
printf '   La guía G21 (§5.3) tiene el mapa.\n'
printf '════════════════════════════════════════════════════════════\n'
printf '\nTodo el detalle quedó en %s — subilo si algo se corta.\n' "$OUT"
