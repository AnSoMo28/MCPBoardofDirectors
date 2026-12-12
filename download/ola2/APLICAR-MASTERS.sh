#!/usr/bin/env bash
# APLICAR-MASTERS.sh — v1 · G19 bump masters v9.13→v9.14 (Ola 2.1 absorbida)
# Todo el output a download/ola2/OUT-APLICAR-MASTERS.txt (protocolo tee).
#
#   PRECONDICIÓN: Ola 2.1 cerrada (audit/p2c3 @ e015bd4, CI VERDE run #16).
#   El 0007 = SOLO los 3 masters (+172/−25): no toca código, no toca CI.
#
#   PASO 0  pre-flight: DONE-detect (si ya está el bump, no re-corras)
#   PASO 1  integridad del parche 0007
#   PASO 2  am 0007 en audit/p2c3
#   PASO 3  verify-master-consistency 13/13 LOCAL (gate documental propio)
#   PASO 4  push audit/p2c3
#   PASO 5  poll CI por head_sha (hasta 10 min) — VERDE antes de cerrar
#   PASO 6  (sin merge: audit/p2c3 ES la rama de trabajo — el ff ya se hizo)
set -uo pipefail
export PYTHONUTF8=1 PYTHONIOENCODING=utf-8
REPO_SLUG="AnSoMo28/MCPBoardofDirectors"
BASE_SHA="${BASE_SHA:-e015bd4}"   # punta de Ola 2.1 cerrada (ff ya aplicado)
APP="club-platform-castillo_country_club"
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "⛔ no estás dentro del repo"; exit 1; }

mkdir -p download/ola2
OUT="download/ola2/OUT-APLICAR-MASTERS.txt"
exec > >(tee "$OUT") 2>&1
say(){ printf '\n═══ %s ═══\n' "$*"; }
fail(){ printf '\n⛔ %s\n   Pará acá y mandame download/ola2/OUT-APLICAR-MASTERS.txt (lo tiene TODO).\n' "$*"; exit 1; }
PY="$(command -v python 2>/dev/null || command -v python3 2>/dev/null || true)"
[ -n "$PY" ] || fail "no encontré python en PATH"

say "PASO 0 · Pre-flight (detecta tu estado)"
[ -z "$(git status --porcelain | grep -v '^??')" ] || fail "tree sucio — commiteá o stash-eá antes"
BR="$(git branch --show-current)"
P2C3="$(git rev-parse -q --verify --short audit/p2c3 2>/dev/null || echo "")"
[ -n "$P2C3" ] || fail "no existe la rama audit/p2c3"
HEAD_S="$(git rev-parse --short HEAD)"
if [ "$BR" = "audit/p2c3" ] && [ "$HEAD_S" = "$BASE_SHA" ]; then
  echo "HEAD: $HEAD_S — esperado $BASE_SHA (punta de la Ola 2.1 cerrada)"
  echo "✓ listo para el bump G19 (masters v9.13 → v9.14)"
elif git log --format=%s audit/p2c3 2>/dev/null | head -1 | grep -q "G19-masters"; then
  fail "el bump G19 YA está aplicado en audit/p2c3 (@ $HEAD_S) — no re-corras nada. Si el CI de ese commit está verde, la ola queda 100% cerrada."
else
  fail "estás en '$BR' @ $HEAD_S — parate en audit/p2c3 @ $BASE_SHA (punta de la Ola 2.1). Si tenés un estado distinto, mandame el OUT."
fi
# la punta local debe ser lo mismo que el remote (el ff + push ya salió)
REM="$(git ls-remote origin -h refs/heads/audit/p2c3 2>/dev/null | cut -c1-7)"
if [ -n "$REM" ] && [ "$REM" != "$BASE_SHA" ]; then
  echo "  · NOTE: origin/audit/p2c3 está en $REM (local $BASE_SHA) — hacé git pull --ff-only antes si el ff se pushcó desde otra máquina"
fi

say "PASO 1 · Integridad del parche"
bash -n download/ola2/APLICAR-MASTERS.sh || fail "APLICAR-MASTERS.sh llegó truncado del paste"
P7="download/ola2/0007-chore-G19-masters-v9.14-ola21-absorbida.patch"
[ -f "$P7" ] || fail "falta el 0007 en download/ola2/"
grep -q "^diff --git" "$P7" || fail "$P7 sin diff — truncado"
grep -q "^From " "$P7" || fail "$P7 sin From-line — mbox corrupto"
echo "  ✓ 0007 íntegro ($(grep -c '^diff --git' "$P7") archivos — solo masters)"

say "PASO 2 · am 0007 (chore G19-masters)"
git am --keep-cr "$P7" \
  || { git am --abort 2>/dev/null; fail "git am falló — mandame el OUT"; }
echo "✓ bump aplicado @ $(git rev-parse --short HEAD) (masters v9.14 · G19)"
git log --oneline -2

say "PASO 3 · verify-master-consistency 13/13 (gate documental LOCAL)"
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
    NOAPI)  noapi=$((noapi+1)); echo "  $i/20 · sin acceso API (privado/rate-limit)"; [ "$noapi" -ge 3 ] && break ;;
    *) echo "  $i/20 · $v" ;;
  esac
  sleep 30
done
if [ "$v" != "GREEN" ]; then
  echo
  echo "No pude confirmarlo solo. Abrí:"
  echo "  https://github.com/${REPO_SLUG}/actions"
  echo "rama audit/p2c3 — 5 jobs (consistency · frontend · security · backend · ci-summary)"
  echo "y en backend el paso 'persistence (write → restart → read OK)'."
  read -r -p "¿Los 5 jobs + persistence están verdes? [s/N] " ans
  case "$ans" in s|S) ;; *) fail "CI no confirmado en verde" ;; esac
fi
echo "✓ CI VERDE — masters v9.14 en GitHub con toda la cadena verde"

printf '\n═════════════════════════════════════════════════════════════\n'
printf '✅ G19 CERRADO — Ola 2.1 absorbida en los 3 masters\n'
printf '   masters v9.13 → v9.14 · CHECKPOINT §3.8 + changelog G19\n'
printf '   Q-PER-02/04 CERRADOS · Q-PER-01 → 17 repos (2.1-bis)\n\n'
printf '   PRÓXIMO: Ola 2.1-bis — los 17 repos in-memory restantes\n'
printf '   a la mecánica §3.8 (family/event primero). Todo listo en\n'
printf '   download/ola2/ cuando quieras arrancarla.\n'
printf '═════════════════════════════════════════════════════════════\n'
printf '\nTodo el detalle quedó en %s — subilo si algo se corta.\n' "$OUT"
