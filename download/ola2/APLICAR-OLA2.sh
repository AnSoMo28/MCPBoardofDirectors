#!/usr/bin/env bash
# APLICAR-OLA2.sh — v4 · Ola 2.1 + fix de los 2 runs rojos (todo-en-uno)
# Todo el output a download/ola2/OUT-APLICAR-OLA2.txt (protocolo tee).
#
#   v1    falló: db/ ya existía en el repo (colisión) → v2 lo arregló
#   v2    aplicó los 4 parches; crash cosmético al IMPRIMIR '✓' (cp1252)
#   v2.1  unicode blindado + RESUME — retomó y push OK; pero el run #14
#         salió ROJO: ModuleNotFoundError aiosqlite (2/3 tests hardcodeaban
#         sqlite; el paquete no estaba en pyproject/uv.lock del base)
#   v3    RESUME-FIX: aplicó SOLO el 0005 → 33befd9; run #15: el aiosqlite
#         quedó arreglado (pytest 846 verde) pero el paso 'persistence'
#         tronó contra el pg16 YA SUCIO del paso anterior — el env
#         CLUB_PERSISTENCE_URL vive a nivel JOB: ambos pasos comparten el
#         MISMO service container (mi diseño del 0003). Tests no
#         re-runnables: 'assert 5 == 4' + UNIQUE users.email.
#   v4    · RESUME-FIX2: detecta tu estado (ola + 0005 aplicados = 5
#         commits, CI rojo) → aplica SOLO el 0006 (suite re-runnable:
#         _reset_backend() DROP por test) → push → poll → ff
#         · 0006 validado en sandbox contra el árbol exacto del 33befd9:
#           3 corridas back-to-back sobre la MISMA DB → 3/3 verde cada
#           una · suite 849 · ruff 1282 = baseline · mypy db/orm 0
#
#   PASO 0  pre-flight: fresh (audit/p2c3 @ base) · RESUME (4 commits)
#           · RESUME-FIX (5, 0006 pendiente) · DONE (6, directo al poll)
#   PASO 1  integridad de los 6 parches (solo fresh)
#   PASO 2  am 0001-0004 (fresh) / am 0005 (si faltan 5) / am 0006 (si faltan 6)
#   PASO 3  py_compile stdlib + import ORM (uv/.venv/$PY, best-effort)
#   PASO 4  push audit/ola2
#   PASO 5  poll CI por head_sha (hasta 10 min) — VERDE antes de cerrar
#   PASO 6  merge ff a audit/p2c3 + push
set -uo pipefail
export PYTHONUTF8=1 PYTHONIOENCODING=utf-8
REPO_SLUG="AnSoMo28/MCPBoardofDirectors"
BASE_SHA="${BASE_SHA:-6540804}"   # default = tu repo; el arnés sandbox pasa el suyo
APP="club-platform-castillo_country_club"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }

mkdir -p download/ola2
OUT="download/ola2/OUT-APLICAR-OLA2.txt"
exec > >(tee "$OUT") 2>&1
say(){ printf '\n═══ %s ═══\n' "$*"; }
fail(){ printf '\n⛔ %s\n   Pará acá y mandame download/ola2/OUT-APLICAR-OLA2.txt (lo tiene TODO).\n' "$*"; exit 1; }
PY="$(command -v python 2>/dev/null || command -v python3 2>/dev/null || true)"
[ -n "$PY" ] || fail "no encontré python en PATH"

say "PASO 0 · Pre-flight (fresh · RESUME · RESUME-FIX · DONE — detecta tu estado)"
[ -z "$(git status --porcelain | grep -v '^??')" ] || fail "tree sucio — commiteá o stash-eá antes"
BR="$(git branch --show-current)"
P2C3="$(git rev-parse -q --verify --short audit/p2c3 2>/dev/null || echo "")"
[ -n "$P2C3" ] || fail "no existe la rama audit/p2c3"
[ "$P2C3" = "$BASE_SHA" ] || fail "audit/p2c3 está en $P2C3 (esperaba $BASE_SHA). Si ya cerraste la ola, no re-corras; si no, decime qué ves"
MODE="FRESH"
if [ "$BR" = "audit/p2c3" ] && [ "$(git rev-parse --short HEAD)" = "$BASE_SHA" ]; then
  echo "HEAD: $(git rev-parse --short HEAD) — esperado $BASE_SHA"
  echo "✓ fresh · audit/p2c3 @ $BASE_SHA · tree limpio"
elif [ "$BR" = "audit/ola2" ]; then
  N="$(git rev-list --count audit/p2c3..HEAD 2>/dev/null || echo 99)"
  HAS5="$(git log --format=%s audit/p2c3..HEAD 2>/dev/null | grep -c "Ola2.1e" || true)"
  HAS6="$(git log --format=%s audit/p2c3..HEAD 2>/dev/null | grep -c "Ola2.1f" || true)"
  if [ "$N" = "6" ] && [ "${HAS6:-0}" -ge 1 ]; then
    MODE="DONE"
    echo "✓ DONE · ola + 0005 + 0006 aplicados @ $(git rev-parse --short HEAD) — directo al push/poll"
    git log --oneline -7
  elif [ "$N" = "5" ] && [ "${HAS5:-0}" -ge 1 ] \
       && [ -f "$APP/backend/src/club_mcp/db/orm/base.py" ]; then
    MODE="RESUME-FIX"
    echo "✓ RESUME-FIX · ola + 0005 (Ola2.1e) aplicados @ $(git rev-parse --short HEAD)"
    echo "  CI rojo del run #15 (pg16 sucio entre pasos) — aplico SOLO el 0006"
    git log --oneline -6
  elif [ "$N" = "4" ] \
     && git log --format=%s -4 HEAD | grep -q "Ola2.1a" \
     && git log --format=%s -4 HEAD | grep -q "Ola2.1b" \
     && [ -f "$APP/backend/src/club_mcp/db/orm/base.py" ]; then
    MODE="RESUME"
    echo "✓ RESUME · la ola aplicada @ $(git rev-parse --short HEAD) — faltan 0005+0006"
    git log --oneline -5
  elif [ "$N" = "0" ]; then
    echo "✓ audit/ola2 en $BASE_SHA sin aplicar — rama lista (fresh)"
  else
    fail "audit/ola2 está a $N commits de audit/p2c3 (esperaba 0, 4, 5 o 6). Para descartarla: git checkout audit/p2c3 && git branch -D audit/ola2"
  fi
else
  fail "estás en '$BR' — parate en audit/p2c3 (fresh) o quedate en audit/ola2 (resume)"
fi

if [ "$MODE" = "FRESH" ]; then
  say "PASO 1 · Integridad del bundle (bash -n + 6 parches)"
  bash -n download/ola2/APLICAR-OLA2.sh || fail "APLICAR-OLA2.sh llegó truncado del paste"
  N=$(ls download/ola2/000*.patch 2>/dev/null | wc -l)
  [ "$N" = "6" ] || fail "esperaba 6 parches (4 de la ola + 0005 + 0006), hay $N"
  for p in download/ola2/000*.patch; do
    grep -q "^diff --git" "$p" || fail "$p sin diff — truncado"
    grep -q "^From " "$p" || fail "$p sin From-line — mbox corrupto"
    echo "  ✓ $(basename "$p") ($(grep -c '^diff --git' "$p") archivos)"
  done
  echo "✓ 6/6 parches íntegros"

  say "PASO 2 · rama audit/ola2 + am 0001-0004"
  BR_AT="$(git rev-parse -q --short refs/heads/audit/ola2 2>/dev/null || echo "")"
  if [ -n "$BR_AT" ] && [ "$BR_AT" != "$BASE_SHA" ]; then
    fail "audit/ola2 existe en $BR_AT — descartala (git checkout audit/p2c3 && git branch -D audit/ola2) y re-corré"
  fi
  if [ "$BR" != "audit/ola2" ]; then
    if [ -n "$BR_AT" ]; then
      git checkout audit/ola2 || fail "checkout audit/ola2 falló"
      echo "✓ rama huérfana reciclada (apuntaba a $BR_AT — nada aplicado)"
    else
      git checkout -b audit/ola2 || fail "creación de audit/ola2 falló"
    fi
  fi
  git am --keep-cr download/ola2/0001*.patch download/ola2/0002*.patch download/ola2/0003*.patch download/ola2/0004*.patch \
    || { git am --abort 2>/dev/null; git checkout audit/p2c3 2>/dev/null; fail "git am falló — mandame el OUT"; }
  echo "✓ 4 commits de la ola aplicados @ $(git rev-parse --short HEAD)"
  git log --oneline -5
fi

if [ "$MODE" = "FRESH" ] || [ "$MODE" = "RESUME" ]; then
  say "PASO 2b · Fix del run rojo #14 — am 0005 (Ola2.1e)"
  [ -f download/ola2/0005*.patch ] || fail "falta el 0005 en download/ola2/"
  git am --keep-cr download/ola2/0005*.patch \
    || { git am --abort 2>/dev/null; fail "am del 0005 falló — mandame el OUT"; }
  echo "✓ fix Ola2.1e aplicado @ $(git rev-parse --short HEAD) (aiosqlite dev + suite contra PG + deuda 0)"
fi

if [ "$MODE" != "DONE" ]; then
  say "PASO 2c · Fix del run rojo #15 — am 0006 (Ola2.1f)"
  [ -f download/ola2/0006*.patch ] || fail "falta el 0006 en download/ola2/"
  git am --keep-cr download/ola2/0006*.patch \
    || { git am --abort 2>/dev/null; fail "am del 0006 falló — mandame el OUT"; }
  echo "✓ fix Ola2.1f aplicado @ $(git rev-parse --short HEAD) (suite RE-RUNNABLE — reset por test)"
  git log --oneline -3
fi

say "PASO 3 · Verificación local (py_compile — stdlib, sin DB, sin deps)"
cd "$APP/backend" || fail "no encuentro $APP/backend/"
"$PY" - <<'PYEOF' || { cd ../..; fail "py_compile falló — traceback arriba, mandame el OUT"; }
import glob, py_compile
files = (glob.glob("src/club_mcp/db/orm/*.py")
         + glob.glob("src/club_mcp/db/orm/repositories/*.py")
         + glob.glob("alembic/env.py")
         + glob.glob("alembic/versions/*.py")
         + glob.glob("tests/unit/persistence/*.py")
         + ["scripts/seed_users.py", "src/club_mcp/api/routes/auth.py"])
assert files, "no encontre los archivos de la ola (el am aplico?)"
for f in files:
    py_compile.compile(f, doraise=True)
print("py_compile OK (%d archivos de la ola)" % len(files))
PYEOF
echo "  ✓ py_compile de la ola completo"

echo "  · import ORM (best-effort — el gate real corre en CI)"
CHECK='import sys; sys.path.insert(0, "src")
from club_mcp.db.orm.base import Base
from club_mcp.db.orm.users_orm import UserORM
assert UserORM.__tablename__ == "users" and "ix" in Base.metadata.naming_convention
print("ORM OK: Base + naming + tabla users (db/orm/)")'
IMPORT=0
if command -v uv >/dev/null 2>&1 && uv run --no-sync python -c "$CHECK" >/dev/null 2>&1; then
  IMPORT=1; echo "  ✓ import ORM OK (via uv)"
elif [ -x ".venv/Scripts/python.exe" ] && .venv/Scripts/python.exe -c "$CHECK" >/dev/null 2>&1; then
  IMPORT=1; echo "  ✓ import ORM OK (via .venv Windows)"
elif [ -x ".venv/bin/python" ] && .venv/bin/python -c "$CHECK" >/dev/null 2>&1; then
  IMPORT=1; echo "  ✓ import ORM OK (via .venv)"
elif "$PY" -c "$CHECK" >/dev/null 2>&1; then
  IMPORT=1; echo "  ✓ import ORM OK (via $PY)"
fi
[ "$IMPORT" = "1" ] || echo "  · NOTE: ninguna python local tiene sqlalchemy — CI lo cubre (uv sync + persistence)"
cd ../..

say "PASO 4 · Push audit/ola2"
export HEAD_FULL="$(git rev-parse HEAD)"   # sha DEL RUN (tras am/resume — no el base)
git push -u origin audit/ola2 || fail "push rechazado — NO fuerces; mandame el OUT"
echo "✓ audit/ola2 en GitHub — CI arrancó (5 jobs + persistence en backend)"

say "PASO 5 · CI (poll por head_sha — hasta 10 min)"
v=""; noapi=0
for i in $(seq 1 20); do
  v=$(curl -sG --max-time 15 "https://api.github.com/repos/${REPO_SLUG}/actions/runs" \
        --data-urlencode "branch=audit/ola2" \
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
    RED*)  echo "$v"; fail "CI ROJO — regla §8: no toqués nada, mandame el OUT completo" ;;
    RUNNING) echo "  $i/20 · corriendo..." ;;
    PENDING) echo "  $i/20 · el run de $(git rev-parse --short HEAD) aún no aparece..." ;;
    NOAPI)  noapi=$((noapi+1)); echo "  $i/20 · sin acceso API (privado/rate-limit)"; [ "$noapi" -ge 3 ] && break ;;
    *) echo "  $i/20 · $v" ;;
  esac
  sleep 30
done
if [ "$v" != "GREEN" ]; then
  echo
  echo "No pude confirmarlo solo. Abrí (rama audit/ola2):"
  echo "  https://github.com/${REPO_SLUG}/actions"
  echo "5 jobs — consistency · frontend · security · backend · ci-summary —"
  echo "y en backend el paso 'persistence (write → restart → read OK)'."
  read -r -p "¿Los 5 jobs + persistence están verdes? [s/N] " ans
  case "$ans" in s|S) ;; *) fail "CI no confirmado en verde" ;; esac
fi
echo "✓ CI VERDE — write → restart → read contra pgvector REAL (2 veces, DB limpia)"

say "PASO 6 · Merge ff a audit/p2c3 + push"
git checkout audit/p2c3 || fail "checkout audit/p2c3 falló"
git merge --ff-only audit/ola2 >/dev/null 2>&1 || fail "ff falló — mandame el OUT"
git push origin audit/p2c3 || fail "push de audit/p2c3 rechazado — NO fuerces"
echo "✓ audit/p2c3 = $(git rev-parse --short HEAD)"

printf '\n═════════════════════════════════════════════════════════════\n'
printf '✅ OLA 2.1 CERRADA — persistencia real + 2 fixes de CI\n'
printf '   users en PostgreSQL · db/orm/ · alembic 0001 · CI pgvector\n'
printf '   aiosqlite dev (2.1e) · suite re-runnable (2.1f)\n\n'
printf '   PENDIENTES HONESTOS (registrados en ola2-changelog.json):\n'
printf '   · bump masters v9.13→v9.14 — próxima sesión (con recon de\n'
printf '     masters; NO se editan a ciegas)\n'
printf '   · migración de los 18 repos in-memory — Ola 2.1-bis\n'
printf '═════════════════════════════════════════════════════════════\n'
printf '\nTodo el detalle quedó en %s — subilo si algo se corta.\n' "$OUT"
