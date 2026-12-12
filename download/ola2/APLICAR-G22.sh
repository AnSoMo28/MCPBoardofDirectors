#!/usr/bin/env bash
# APLICAR-G22.sh — bump de masters v9.16 → v9.17 (Ola 2.2 absorbida).
# Patrón G19/G20/G21: chore directo sobre audit/p2c3, CI corre los gates.
set -uo pipefail
# Raíz del repo: subir DOS niveles desde download/ola2/ (el idiom de los
# arneses G21/22EVENTO era correr desde la raíz; este cd lo hace robusto
# también si lo llamás desde otro cwd — y corrige el bug del /.. único).
cd "$(dirname "$0")/../.."  # raíz del repo (MCPClubesPrivados)
APP=club-platform-castillo_country_club

say(){ printf '\n═══ %s ═══\n' "$*"; }

say "PASO 0 · Pre-flight"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "⛔ no es un repo git"; exit 1; }
B=$(git branch --show-current)
echo "branch: $B @ $(git rev-parse --short HEAD)"
[ "$B" = "audit/p2c3" ] || { echo "⛔ parate en audit/p2c3 (estás en $B)"; exit 1; }
# DONE-detect: el bump ya está aplicado si el CHECKPOINT ya dice v9.17
if grep -q "Version: 9.17 · Generación G22" "$APP/MASTER_CHECKPOINT.md" 2>/dev/null; then
  echo "✓ G22 ya está absorbido — nada que hacer. Siguiente ola de las 15 restantes."
  exit 0
fi
# estado esperado: p2c3 = d532355 (post-Ola 2.2). Si es anterior, falta cerrar la ola.
if ! git show "HEAD:$APP/backend/src/club_mcp/db/orm/event_orm.py" >/dev/null 2>&1; then
  echo "⛔ Ola 2.2 no está en el árbol — corré antes APLICAR-22EVENTO.sh"
  exit 1
fi
P20="download/ola2/0020-chore-G22-masters-v9.17-Ola-2.2-absorbida.patch"
[ -f "$P20" ] || { echo "⛔ falta el 0020 en download/ola2/"; exit 1; }
grep -q "^diff --git" "$P20" || { echo "⛔ 0020 truncado (sin diff)"; exit 1; }
grep -q "^From " "$P20" || { echo "⛔ 0020 sin From-line — mbox corrupto"; exit 1; }
echo "  ✓ 0020 íntegro ($(grep -c '^diff --git' "$P20") archivos: 3 masters + ci-baseline.json)"

say "PASO 1 · am + push"
git am --keep-cr "$P20" || { git am --abort 2>/dev/null; echo "⛔ am falló — mandame el OUT"; exit 1; }
echo "✓ bump aplicado @ $(git rev-parse --short HEAD) — masters v9.17"
git push origin audit/p2c3 || { echo "⛔ push rechazado — NO fuerces; mandame el OUT"; exit 1; }
echo "✓ audit/p2c3 en GitHub — CI arrancó (consistency MC-01..09 corre en job 3)"

say "PASO 2 · CI (poll por head_sha — hasta 10 min)"
HEAD_FULL="$(git rev-parse HEAD)"
v=""
for i in $(seq 1 20); do
  sleep 30
  v=$(curl -sG --max-time 15 "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors/actions/runs" \
        --data-urlencode "branch=audit/p2c3" --data-urlencode "head_sha=${HEAD_FULL}" --data-urlencode "per_page=5" \
      | python3 -c 'import json,sys
d=json.load(sys.stdin)
rs=d.get("workflow_runs",[]) if isinstance(d,dict) else []
r=rs[0] if rs else None
s=r.get("status") if r else None
c=r.get("conclusion") if r else None
print((str(s) or "NONE")+":"+str(c or "NONE"))' 2>/dev/null)
  case "$v" in
    completed:success) echo "✓ CI VERDE — masters v9.17 absorbidos (consistency 13/13 en job 3)"; exit 0;;
    completed:*)       echo "⛔ CI ROJO — regla §8: no toques nada, mandame el link del run"; exit 1;;
    *) echo "  $i/20 · $v...";;
  esac
done
echo "· poll agotado — verificá https://github.com/AnSoMo28/MCPBoardofDirectors/actions"
exit 0
