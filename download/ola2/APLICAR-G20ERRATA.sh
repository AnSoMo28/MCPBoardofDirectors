#!/usr/bin/env bash
# APLICAR-G20ERRATA.sh — v1 · errata G20.1 (post-bump): fuera _persist_family.db
# Todo el output a download/ola2/OUT-APLICAR-G20ERRATA.txt (protocolo tee).
#
#   PRECONDICIÓN: G20 cerrado (audit/p2c3 @ c15cf78, CI VERDE run #22 —
#   ya verificado desde afuera). El 0014 = SOLO higiene (+3/−0 binario):
#   rm del .db residual + backend/.gitignore con _persist_*.db.
#
#   PASO 0  pre-flight: DONE-detect (si ya está la errata, no re-corras)
#   PASO 1  integridad del parche 0014
#   PASO 2  am 0014 en audit/p2c3
#   PASO 3  verificación local (checker 13/13 + el .db YA no está tracked)
#   PASO 4  push audit/p2c3
#   PASO 5  poll CI por head_sha (hasta 10 min) — VERDE antes de cerrar
set -uo pipefail
export PYTHONUTF8=1 PYTHONIOENCODING=utf-8
REPO_SLUG="AnSoMo28/MCPBoardofDirectors"
BASE_SHA="${BASE_SHA:-c15cf78}"   # punta del G20 cerrado (run #22 VERDE)
APP="club-platform-castillo_country_club"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }

mkdir -p download/ola2
OUT="download/ola2/OUT-APLICAR-G20ERRATA.txt"
exec > >(tee "$OUT") 2>&1
say(){ printf '\n═══ %s ═══\n' "$*"; }
fail(){ printf '\n⛔ %s\n   Pará acá y mandame download/ola2/OUT-APLICAR-G20ERRATA.txt (lo tiene TODO).\n' "$*"; exit 1; }
PY="$(command -v python 2>/dev/null || command -v python3 2>/dev/null || true)"
[ -n "$PY" ] || fail "no encontré python en PATH"

say "PASO 0 · Pre-flight (detecta tu estado)"
[ -z "$(git status --porcelain | grep -v '^??')" ] || fail "tree sucio — commiteá o stash-eá antes"
BR="$(git branch --show-current)"
P2C3="$(git rev-parse -q --verify --short audit/p2c3 2>/dev/null || echo "")"
[ -n "$P2C3" ] || fail "no existe la rama audit/p2c3"
HEAD_S="$(git rev-parse --short HEAD)"
if [ "$BR" = "audit/p2c3" ] && [ "$HEAD_S" = "$BASE_SHA" ]; then
  echo "HEAD: $HEAD_S — esperado $BASE_SHA (punta del G20 cerrado, run #22 VERDE)"
  echo "✓ listo para la errata G20.1 (fuera _persist_family.db + .gitignore)"
elif git log --format=%s audit/p2c3 2>/dev/null | head -1 | grep -q "G20.1-errata"; then
  fail "la errata G20.1 YA está aplicada en audit/p2c3 (@ $HEAD_S) — no re-corras nada"
else
  fail "estás en '$BR' @ $HEAD_S — parate en audit/p2c3 @ $BASE_SHA. Estado distinto: mandame el OUT."
fi
REM="$(git ls-remote origin -h refs/heads/audit/p2c3 2>/dev/null | cut -c1-7)"
if [ -n "$REM" ] && [ "$REM" != "$BASE_SHA" ]; then
  echo "  · NOTE: origin/audit/p2c3 está en $REM (local $BASE_SHA) — hacé git pull --ff-only antes si hace falta"
fi

say "PASO 1 · Integridad del parche"
bash -n download/ola2/APLICAR-G20ERRATA.sh || fail "APLICAR-G20ERRATA.sh llegó truncado del paste"
P14="download/ola2/0014-chore-G20.1-errata-gitignore-persist-db.patch"
[ -f "$P14" ] || fail "falta el 0014 en download/ola2/"
grep -q "^diff --git" "$P14" || fail "$P14 sin diff — truncado"
grep -q "^From " "$P14" || fail "$P14 sin From-line — mbox corrupto"
echo "  ✓ 0014 íntegro ($(grep -c '^diff --git' "$P14") archivos — solo higiene)"

say "PASO 2 · am 0014 (chore G20.1-errata)"
git am --keep-cr "$P14" \
  || { git am --abort 2>/dev/null; fail "git am falló — mandame el OUT"; }
echo "✓ errata aplicada @ $(git rev-parse --short HEAD)"
git log --oneline -2

say "PASO 3 · Verificación local (checker 13/13 + .db fuera del índice)"
cd "$APP" || fail "no encuentro $APP/"
if timeout 120 "$PY" scripts/verify-master-consistency.py > /tmp/mc_out.txt 2>&1; then
  grep -m1 "checks" /tmp/mc_out.txt || tail -1 /tmp/mc_out.txt
else
  rc_s=$?
  if [ ! -s /tmp/mc_out.txt ] && timeout 120 "$PY" backend/scripts/verify-master-consistency.py > /tmp/mc_out.txt 2>&1; then
    tail -1 /tmp/mc_out.txt
  else
    cd "$(git rev-parse --show-toplevel)"
    echo "── output del checker (correlo a mano para verlo entero):"
    head -20 /tmp/mc_out.txt
    fail "consistency ROJO local ($rc_s) — el checker dice la verdad, NO avances; mandame el OUT"
  fi
fi
cd "$(git rev-parse --show-toplevel)"
git ls-files --error-unmatch "$APP/backend/_persist_family.db" >/dev/null 2>&1 \
  && fail "el .db sigue tracked — el 0014 no aplicó bien" \
  || echo "  ✓ _persist_family.db YA no está tracked"
[ -f "$APP/backend/.gitignore" ] && grep -q "_persist_\*\.db" "$APP/backend/.gitignore" \
  && echo "  ✓ backend/.gitignore con el patrón _persist_*.db"

say "PASO 4 · Push audit/p2c3"
export HEAD_FULL="$(git rev-parse HEAD)"
git push origin audit/p2c3 || fail "push rechazado — NO fuerces; mandame el OUT"
echo "✓ audit/p2c3 en GitHub — CI arrancó (5 jobs + persistence)"

say "PASO 5 · CI (poll por head_sha — hasta 10 min)"
v=""; noapi=0
for i in $(seq 1 20); do
  v=$(curl -sG --max-time 15 "https://api.github.com/repos/${REPO_SLUG}/actions/runs" \
        --data-urlencode "branch=audit/p2c3" \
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
    NOAPI)  noapi=$((noapi+1)); echo "  $i/20 · sin acceso API (rate-limit — repo público: puedo verificarlo yo desde afuera)"; [ "$noapi" -ge 3 ] && break ;;
    *) echo "  $i/20 · $v" ;;
  esac
  sleep 30
done
if [ "$v" != "GREEN" ]; then
  echo
  echo "No pude confirmarlo solo. Abrí:"
  echo "  https://github.com/${REPO_SLUG}/actions"
  read -r -p "¿Los 5 jobs están verdes? [s/N] " ans
  case "$ans" in s|S) ;; *) fail "CI no confirmado en verde" ;; esac
fi
echo "✓ CI VERDE — errata G20.1 en GitHub, árbol limpio"

printf '\n═════════════════════════════════════════════════════════════\n'
printf '✅ ERRATA G20.1 CERRADA — árbol sin residuos\n'
printf '   _persist_family.db fuera del índice · .gitignore _persist_*.db\n'
printf '   (los 4 sqlite locales que la suite genera nunca más entran)\n\n'
printf '   PRÓXIMO: Ola 2.1-tris — 17 repos restantes a la mecánica\n'
printf '   §3.8/§3.8-bis (event/membership primero). Todo listo en\n'
printf '   download/ola2/ cuando quieras arrancarla.\n'
printf '═════════════════════════════════════════════════════════════\n'
printf '\nTodo el detalle quedó en %s — subilo si algo se corta.\n' "$OUT"
