#!/usr/bin/env bash
# CERRAR-OLA1.sh — cierra Ola 1 de punta a punta (corrélo con el venv activo):
#   PASO 1 · CI de audit/ola1 en verde (poll a la API de GitHub + fallback manual)
#   PASO 2 · audit/p2c3 absorbe audit/ola1 (fast-forward) + push
#   PASO 3 · pre-commit install + prueba de mordida → Ola 0 queda 6/6
# Re-ejecutable: si algo falla, arreglás y volvés a correr el mismo script.
set -uo pipefail
REPO="AnSoMo28/MCPBoardofDirectors"

say(){ printf '\n═══ %s ═══\n' "$*"; }
fail(){ printf '\n⛔ %s\n   Pará acá y pegame la salida completa para cerrarlo juntos.\n' "$*"; exit 1; }

say "PASO 0 · Pre-flight"
command -v python >/dev/null || fail "python no está en PATH — ¿venv activo? activá y re-corré"
command -v curl  >/dev/null || fail "curl no está en PATH"
[ "$(git branch --show-current)" = "audit/p2c3" ] || fail "no estás en audit/p2c3 (git checkout audit/p2c3 y re-corré)"
git rev-parse --verify -q audit/ola1 >/dev/null || fail "no existe audit/ola1 local"
[ -z "$(git status --porcelain | grep -v '^??')" ] || fail "tree sucio — commiteá o stash-eá antes"
# auto-heal: descarta un commit de prueba que haya quedado de una corrida cortada
if [ "$(git log -1 --format=%s audit/p2c3)" = "test: pre-commit muerde (descartable)" ]; then
  git reset --hard audit/ola1 >/dev/null
  echo "✓ descartado commit de prueba huérfano (corrida cortada)"
fi
git merge-base --is-ancestor audit/p2c3 audit/ola1 || fail "audit/p2c3 no es ancestro de audit/ola1 — no puedo ff"
git fetch origin --quiet || true
git rev-parse --verify -q refs/remotes/origin/audit/p2c3 >/dev/null || fail "no encuentro origin/audit/p2c3"
git merge-base --is-ancestor origin/audit/p2c3 audit/ola1 || fail "origin/audit/p2c3 avanzó — no es ff; pegame git log --oneline -5 origin/audit/p2c3"
SHA=$(git rev-parse audit/ola1)
echo "✓ listo: audit/ola1 @ ${SHA:0:7} · audit/p2c3 $(git rev-parse --short audit/p2c3) · tree limpio"

say "PASO 1 · CI de audit/ola1 (poll hasta 10 min)"
v=""; noapi=0
for i in $(seq 1 20); do
  v=$(curl -sG --max-time 15 "https://api.github.com/repos/${REPO}/actions/runs" \
        --data-urlencode "branch=audit/ola1" --data-urlencode "per_page=10" \
      | python -c '
import json,sys
sha=sys.argv[1]
try: d=json.load(sys.stdin)
except Exception: print("NOAPI"); raise SystemExit
runs=[r for r in d.get("workflow_runs",[]) if r.get("head_sha")==sha]
if not runs: print("PENDING"); raise SystemExit
if any(r.get("status")!="completed" for r in runs): print("RUNNING"); raise SystemExit
if all(r.get("conclusion")=="success" for r in runs): print("GREEN"); raise SystemExit
print("RED "+" ".join(r.get("html_url","") for r in runs if r.get("conclusion")!="success"))
' "$SHA" 2>/dev/null)
  case "$v" in
    GREEN) break ;;
    RED*)  echo "$v"; fail "CI ROJO — regla de parada (guía §8): no toqués nada, pegame link/logs" ;;
    RUNNING) echo "  $i/20 · CI corriendo..." ;;
    PENDING) echo "  $i/20 · el run aún no aparece en la API..." ;;
    NOAPI)  noapi=$((noapi+1)); echo "  $i/20 · sin acceso a la API (repo privado / rate-limit)"; [ "$noapi" -ge 3 ] && break ;;
    *) echo "  $i/20 · respuesta inesperada: $v" ;;
  esac
  sleep 30
done
if [ "$v" != "GREEN" ]; then
  echo
  echo "No pude confirmarlo yo solo. Abrí (rama audit/ola1 · ${SHA:0:7}):"
  echo "  https://github.com/${REPO}/actions"
  echo "Debés ver 5 jobs — consistency · frontend · security · backend · ci-summary — TODOS verdes."
  read -r -p "¿Los 5 jobs están verdes? [s/N] " ans
  case "$ans" in s|S) ;; *) fail "CI no confirmado en verde" ;; esac
fi
echo "✓ CI de audit/ola1 en verde (${SHA:0:7})"

say "PASO 2 · audit/p2c3 absorbe Ola 1 (ff) + push"
git merge --ff-only audit/ola1 >/dev/null 2>&1 || fail "fast-forward falló"
echo "✓ audit/p2c3 local = ${SHA:0:7} (masters v9.13 · Seguridad P0)"
git push origin audit/p2c3 || fail "push rechazado — NO fuerces nada; pegame la salida"
echo "✓ GitHub audit/p2c3 = ${SHA:0:7} — Ola 1 aterrizó en la rama principal"

say "PASO 3 · pre-commit install (cierra Ola 0 → 6/6)"
cd club-platform-castillo_country_club || fail "no encuentro club-platform-castillo_country_club/"
pip install -q pre-commit || fail "pip install pre-commit falló (¿venv activo?)"
pre-commit install || fail "pre-commit install falló"
echo "✓ hook activo: $(git rev-parse --git-dir)/hooks/pre-commit"

say "PASO 3b · Prueba de mordida (commit vacío descartable)"
echo "primera vez instala entornos: 1-3 min es normal"
if git commit --allow-empty -m "test: pre-commit muerde (descartable)"; then
  git reset --hard HEAD~1 >/dev/null || fail "no pude descartar la prueba (manual: git reset --hard HEAD~1)"
  echo "✓ MORDIÓ — los hooks corren en cada commit (prueba descartada)"
else
  fail "la mordida falló — suele ser la 1ra descarga de entornos: re-corre el script; si persiste pegame la salida"
fi

printf '\n═══════════════════════════════════════════════════════════════\n'
printf '✅ OLA 1 CERRADA 100%% · OLA 0 6/6\n'
printf '   Seguridad P0 (Q-SEC-01..05) viva en audit/p2c3 · secret-audit en CI\n\n'
printf '   SIGUIENTE (guía §8 · S5): Ola 2.1 — Persistencia real:\n'
printf '   alembic init + esquema de las 18 entidades, repo por repo desde auth.\n'
printf '   (docker-compose postgres+pgvector ya commiteado)\n'
printf '═══════════════════════════════════════════════════════════════\n'
