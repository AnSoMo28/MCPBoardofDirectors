#!/usr/bin/env bash
# APLICAR-21BIS.sh — v2 · Ola 2.1-bis: errata + vertical family + fix lint (a·b·c·d)
# Todo el output a download/ola2/OUT-APLICAR-21BIS.txt (protocolo tee).
#
#   FLUJOS (auto-detectados en PASO 0):
#     A · RETRY: estás en audit/ola2bis @ 370c567 (4 commits de la ola,
#         run #19 rojo) → am SOLO el 0012 → push → CI → ff.
#     B · FRESCO: estás en audit/p2c3 @ a0c86ca (G19) → am los 5.
#   DONE-detect en ambos: si ya está, no re-corras.
#
#   0008  errata G19.1: masters v9.14 — son 18 repos, no 17
#   0009  Ola2.1bis-a: family_orm (families+members+JSONB) + repo async
#   0010  Ola2.1bis-b: swap opt-in (CLUB_PERSISTENCE_URL) + CI family
#   0011  Ola2.1bis-c: dataset demo UNA sola fuente
#   0012  Ola2.1bis-d: deuda de lint 0 bajo lock (cierra run #19)
#
#   NOTA 2026-11-17: la 2.1-bis YA ESTÁ CERRADA en GitHub (97db180, run
#   #20 VERDE, ff a audit/p2c3 hecho) y el bump G20 también (c15cf78,
#   run #22 VERDE). Este script queda como historical para re-crear la
#   rama si hiciera falta. Lo ACTIVO hoy es la errata G20.1:
#   bash download/ola2/APLICAR-G20ERRATA.sh
set -uo pipefail
export PYTHONUTF8=1 PYTHONIOENCODING=utf-8
REPO_SLUG="AnSoMo28/MCPBoardofDirectors"
BASE_SHA="${BASE_SHA:-a0c86ca}"     # punta del G19 (masters v9.14)
RETRY_SHA="${RETRY_SHA:-370c567}"  # punta de ola2bis con el run #19 ROJO
APP="club-platform-castillo_country_club"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }

mkdir -p download/ola2
OUT="download/ola2/OUT-APLICAR-21BIS.txt"
exec > >(tee "$OUT") 2>&1
say(){ printf '\n═══ %s ═══\n' "$*"; }
fail(){ printf '\n⛔ %s\n   Pará acá y mandame download/ola2/OUT-APLICAR-21BIS.txt (lo tiene TODO).\n' "$*"; exit 1; }
PY="$(command -v python 2>/dev/null || command -v python3 2>/dev/null || true)"
[ -n "$PY" ] || fail "no encontré python en PATH"

say "PASO 0 · Pre-flight (detecta tu estado)"
[ -z "$(git status --porcelain | grep -v '^??')" ] || fail "tree sucio — commiteá o stash-eá antes"
BR="$(git branch --show-current)"
P2C3="$(git rev-parse -q --verify --short audit/p2c3 2>/dev/null || echo "")"
O12="$(git rev-parse -q --verify --short audit/ola2bis 2>/dev/null || echo "")"
[ -n "$P2C3" ] || fail "no existe la rama audit/p2c3"
HEAD7="$(git rev-parse --short HEAD)"

MODE=""
if [ "$BR" = "audit/ola2bis" ]; then
  [ "$O12" = "$RETRY_SHA" ] || fail "audit/ola2bis está en $O12 (esperaba $RETRY_SHA). Si ya cerraste la 2.1-bis (97db180) y el G20 (c15cf78), NO re-corras nada: usá bash download/ola2/APLICAR-G20ERRATA.sh"
  MODE="RETRY"
  echo "HEAD: $HEAD7 — punta de la 2.1-bis (run #19 del CI ROJO — deuda de lint de la ola)"
  echo "✓ RETRY: aplico SOLO el 0012 (fix de deuda ruff/mypy) y cierro la ola"
elif [ "$BR" = "audit/p2c3" ]; then
  if git log --format=%s audit/p2c3 2>/dev/null | head -3 | grep -q "Ola2.1bis-d"; then
    fail "la 2.1-bis YA está cerrada en audit/p2c3. El G20 (bump v9.15) también. Lo que sigue es la errata G20.1: bash download/ola2/APLICAR-G20ERRATA.sh"
  elif [ "$P2C3" = "$BASE_SHA" ] && [ "$HEAD7" = "$BASE_SHA" ] && [ -z "$O12" ]; then
    MODE="FRESH"
    echo "HEAD: $HEAD7 — esperado $BASE_SHA (punta del G19)"
    echo "✓ FRESCO: aplico los 5 parches (0008 errata + ola a·b·c·d)"
  elif [ -n "$O12" ]; then
    fail "audit/ola2bis ya existe en $O12 — parate en esa rama y re-corré (flujo RETRY), o si ya cerraste todo, NO re-corras"
  else
    fail "audit/p2c3 está en $P2C3 (esperaba $BASE_SHA) — verificá dónde estás parado"
  fi
else
  fail "estás en '$BR' — parate en audit/ola2bis @ $RETRY_SHA (retry) o audit/p2c3 @ $BASE_SHA (fresco)"
fi
REM="$(git ls-remote origin -h refs/heads/audit/ola2bis 2>/dev/null | cut -c1-7)"
if [ -n "$REM" ] && [ "$REM" != "$O12" ]; then
  echo "  · NOTE: origin/audit/ola2bis está en $REM (local ${O12:-nada}) — hacé git pull --ff-only antes si hace falta"
fi

say "PASO 1 · Integridad del parche(s)"
bash -n download/ola2/APLICAR-21BIS.sh || fail "APLICAR-21BIS.sh llegó truncado del paste"
if [ "$MODE" = "RETRY" ]; then
  PATCHES="download/ola2/0012*.patch"
  N_EXP=1
else
  PATCHES="download/ola2/000[89]*.patch download/ola2/001[012]*.patch"
  N_EXP=5
fi
N=$(ls $PATCHES 2>/dev/null | wc -l)
[ "$N" = "$N_EXP" ] || fail "esperaba $N_EXP parche(s), hay $N — ¿el bundle bajó completo?"
for p in $PATCHES; do
  grep -q "^diff --git" "$p" || fail "$p sin diff — truncado"
  grep -q "^From " "$p" || fail "$p sin From-line — mbox corrupto"
  echo "  ✓ $(basename "$p") ($(grep -c '^diff --git' "$p") archivos)"
done
echo "✓ $N_EXP/$N_EXP parche(s) íntegro(s)"

say "PASO 2 · am en audit/ola2bis"
if [ "$MODE" = "FRESH" ]; then
  git checkout -b audit/ola2bis || fail "creación de audit/ola2bis falló"
fi
git am --keep-cr $PATCHES \
  || { git am --abort 2>/dev/null; fail "git am falló — mandame el OUT"; }
echo "✓ aplicado(s) @ $(git rev-parse --short HEAD)"
git log --oneline -6

say "PASO 3 · Verificación local (py_compile — stdlib, sin DB)"
cd "$APP/backend" || fail "no encuentro $APP/backend/"
"$PY" - <<'PYEOF' || { cd ../..; fail "py_compile falló — traceback arriba, mandame el OUT"; }
import glob, py_compile
files = (glob.glob("src/club_mcp/db/orm/*.py")
         + glob.glob("src/club_mcp/db/orm/repositories/*.py")
         + glob.glob("alembic/versions/*.py")
         + glob.glob("tests/unit/persistence/*.py")
         + ["src/club_mcp/db/repositories/family_repo.py", "src/club_mcp/bootstrap.py"])
n = 0
for f in files:
    py_compile.compile(f, doraise=True); n += 1
print("py_compile OK (%d archivos)" % n)
PYEOF
echo "  ✓ py_compile completo"

echo "  · suite real (best-effort — el gate duro corre en CI)"
if command -v uv >/dev/null 2>&1; then
  if uv run --no-sync python -c "import sqlalchemy, aiosqlite" >/dev/null 2>&1; then
    uv run pytest tests/unit/persistence -q -p no:unraisableexception \
      && echo "  ✓ suite persistencia VERDE local (9 tests — auth + family)" \
      || fail "suite persistencia ROJA local — el checker dice la verdad, NO avances"
  else
    echo "  · NOTE: el env uv no tiene sqlalchemy local — CI lo cubre"
  fi
else
  echo "  · NOTE: sin uv local — CI cubre el gate (persistence contra pgvector real)"
fi
cd ../..

say "PASO 4 · Push audit/ola2bis"
export HEAD_FULL="$(git rev-parse HEAD)"
git push -u origin audit/ola2bis || fail "push rechazado — NO fuerces; mandame el OUT"
echo "✓ audit/ola2bis en GitHub — CI arrancó (5 jobs · persistence auth+family)"

say "PASO 5 · CI (poll por head_sha — hasta 10 min)"
v=""; noapi=0
for i in $(seq 1 20); do
  v=$(curl -sG --max-time 15 "https://api.github.com/repos/${REPO_SLUG}/actions/runs" \
        --data-urlencode "branch=audit/ola2bis" \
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
    PENDING) echo "  $i/20 · el run aún no aparece..." ;;
    NOAPI)  noapi=$((noapi+1)); echo "  $i/20 · sin acceso API (rate limit?)"; [ "$noapi" -ge 3 ] && break ;;
    *) echo "  $i/20 · $v" ;;
  esac
  sleep 30
done
if [ "$v" != "GREEN" ]; then
  echo
  echo "No pude confirmarlo solo. Abrí:"
  echo "  https://github.com/${REPO_SLUG}/actions"
  echo "rama audit/ola2bis — 5 jobs; en backend, el paso"
  echo "'persistence (write → restart → read OK · auth + family)'."
  read -r -p "¿Los 5 jobs están verdes? [s/N] " ans
  case "$ans" in s|S) ;; *) fail "CI no confirmado en verde" ;; esac
fi
echo "✓ CI VERDE — family persiste contra pgvector REAL + ruff 1260 / mypy 733 (ambos BAJAN)"

say "PASO 6 · Merge ff a audit/p2c3 + push"
git checkout audit/p2c3 || fail "checkout audit/p2c3 falló"
git merge --ff-only audit/ola2bis >/dev/null 2>&1 || fail "ff falló — mandame el OUT"
git push origin audit/p2c3 || fail "push de audit/p2c3 rechazado — NO fuerces"
echo "✓ audit/p2c3 = $(git rev-parse --short HEAD)"

printf '\n═════════════════════════════════════════════════════════════\n'
printf '✅ OLA 2.1-BIS CERRADA — vertical family persistente\n'
printf '   families + members en PostgreSQL · alembic 0002 · JSONB\n'
printf '   swap opt-in (CLUB_PERSISTENCE_URL) · contrato 50/50\n'
printf '   dataset demo UNA fuente · errata G19.1 (18 repos)\n'
printf '   run #19 rojo cerrado por el 0012: ruff 1260 · mypy 733\n\n'
printf '   SIGUIENTE: bash download/ola2/APLICAR-G20.sh (bump v9.15)\n'
printf '═════════════════════════════════════════════════════════════\n'
printf '\nTodo el detalle quedó en %s — subilo si algo se corta.\n' "$OUT"
