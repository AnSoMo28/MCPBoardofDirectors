#!/usr/bin/env bash
# ═════════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-DECIMASEPTIMA.sh · parche 0050 (Ola 2.1-decimaseptima)
#   17ª vertical de persistencia real: member_360 — READ-ONLY.
#   2 tablas espejo (member360_members + member360_health_factors ·
#   alembic 0017) + Member360Repository ORM async contrato EXACTO
#   (11 métodos · AST idéntico) + cirugía async del in-memory
#   (21 def → async def · 18 call sites del agente · 0 cirugía
#   del agente) + swap OPT-IN 17º repo + suite 4.
#   Hallazgo de perfilado del vertical: el repo NO tiene writes
#   públicos — members solo con opt-in (seed_demo_data=True) y
#   factors del SEED GLOBAL SIEMPRE sembrados (el in-memory lee
#   HEALTH_FACTORS_SEED sin depender de _members: health/churn/
#   risk FUNCIONAN sin opt-in con m-001 87.9 excellent — byte a
#   byte). random stateless: canon determinista completo.
#   Base EXACTA: audit/p2c3 @ 65650b6 (bump G33 · run #60 VERDE).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-DECIMASEPTIMA.sh 2>&1 | tee download/ola2/OUT-APLICAR-DECIMASEPTIMA.txt
# ═════════════════════════════════════════════════════════════════
set -uo pipefail
BASE=65650b6 ; BRANCH=audit/p2c3
PATCH=download/ola2/0050-feat-Ola2.1-decimaseptima-vertical-member360-2-tablas-repo-async-suite.patch
MD5_0050=8235da8af594d4fa1d695eb2ec350fa1

echo "══ APLICAR-VERTICAL-DECIMASEPTIMA · parche 0050 (validado por ejecución completa en sandbox) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (la decimaseptima va EXACTO sobre el bump G33 · run #60 VERDE)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = bump G33 @ 65650b6 · masters v9.28 · run #60 VERDE — la decimaseptima va encima)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0050}" ] || { echo "X md5 del 0050: ${MD5_REAL} ≠ ${MD5_0050} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: el estado real de la base (65650b6 = bump G33, vertical 16ª CERRADA)
grep -q "Version: 9.28" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters NO en v9.28 (¿bump G33 sin aplicar?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/wellness_repo.py ] \
  || { echo "X wellness ORM ausente (¿base sin la 16ª vertical?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0016_wellness.py ] \
  || { echo "X alembic 0016 ausente (¿base sin la 16ª vertical?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/member360_repo.py ] \
  && { echo "X member360 ORM YA existe — ¿0050 ya aplicado?"; exit 1; }
grep -q "def get_member_identity" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/member_360_repo.py \
  && grep -q "async def get_member_identity" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/member_360_repo.py \
  && { echo "X in-memory member_360 YA async — ¿0050 ya aplicado?"; exit 1; } || true
grep -q "finance §3.8-DECIMOQUINTA · wellness §3.8-DECIMOSEXTA CERRADOS" club-platform-castillo_country_club/MASTER_CHECKPOINT.md \
  || { echo "X checkpoint sin G33 absorbido (estado inesperado)"; exit 1; }
echo "anclas  : masters v9.28 ✓ · wellness/0016 en árbol ✓ · member360 ausente (vertical pendiente) ✓ · checkpoint G33 ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0050 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #61 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #61 · 5/5 jobs VERDE — pytest 929 (+4 persistencia member360 · suite agente 12 intocada en output) · persistencia 83/83 (…+4 member360) · ruff 1199 ≤ 1282 (BAJA 22) · mypy 723 ≤ 733 (BAJA 10) · smoke B0 · consistency 13/13 v9.28"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-g17/1.0"}
def get(u):
    return json.load(urllib.request.urlopen(urllib.request.Request(u, headers=hdr), timeout=30))
for i in range(1, 21):
    try:
        rs = get("%s/actions/runs?branch=audit%%2Fp2c3&per_page=10" % api).get("workflow_runs", [])
        run = next((r for r in rs if (r.get("head_sha") or "").startswith(short)), None)
        if run:
            extra = " / %s" % run.get("conclusion") if run.get("status") == "completed" else ""
            print("%d/20 · run #%s · %s%s" % (i, run.get("run_number"), run.get("status"), extra))
            if run.get("status") == "completed":
                if run.get("conclusion") == "success":
                    print("✓ CI VERDE — OLA 2.1-DECIMASEPTIMA CERRADA: member_360 migrado (17ª vertical · persistencia 83/83 · pytest 929 · Q-PER-01 → 2 · 18ª vertical lista: document_intelligence — RAG lazy, ola aparte por dependencia)")
                    print("   %s" % run.get("html_url"))
                else:
                    print("⛔ CI ROJO — regla §8: no toques nada, mandame el link del run:")
                    print("   %s" % run.get("html_url"))
                raise SystemExit(0)
        else:
            print("%d/20 · sin run para %s todavía" % (i, short))
    except SystemExit:
        raise
    except Exception as e:
        print("%d/20 · (%s)" % (i, e))
    time.sleep(30)
print("⛔ sin run detectado para %s en 10 min — NO es ROJO confirmado (veredicto solo al completar)" % short)
print("   link: https://github.com/AnSoMo28/MCPBoardofDirectors/actions?query=branch:audit/p2c3")
PY
echo
echo "══ LISTO · pegá TODO este OUT de vuelta ══"
