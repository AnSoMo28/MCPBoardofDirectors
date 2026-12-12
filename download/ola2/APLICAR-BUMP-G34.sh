#!/usr/bin/env bash
# ═════════════════════════════════════════════════════════════════
# APLICAR-BUMP-G34.sh · parche 0051 (Ola 2.1-decimaseptima)
#   Bump de masters v9.28 → v9.29: G34 absorbe la decimaseptima
#   (member_360 · run #61 VERDE 5/5 @ facc83a · pytest 929 ·
#   persistencia 83/83 · Q-PER-01 → 2). Docs-only: 3 masters
#   (BASE árbol/alembic/tests · CL CHANGELOG G34 · CP updates +
#   CHANGELOG + §3.8-DECIMASEPTIMA + Q-PER-01 + END); consistencia
#   BASE=CP=CL en v9.29. Cifras = las del run #61 (docs-only no
#   re-valida código: las cifras del run #62 son las mismas del
#   #61). La ola de persistencia SIN dependencias TERMINÓ: quedan
#   doc_intel (RAG lazy) + ml_intel (numpy/prophet) — olas aparte.
#   Base EXACTA: audit/p2c3 @ facc83a (vertical 17ª · run #61 VERDE).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G34.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G34.txt
# ═════════════════════════════════════════════════════════════════
set -uo pipefail
BASE=facc83a ; BRANCH=audit/p2c3
PATCH=download/ola2/0051-chore-G34-masters-v9.29-Ola-2.1-decimaseptima-absorbida.patch
MD5_0051=773d98fd2762231ccec942c96e9a5d17

echo "══ APLICAR-BUMP-G34 · parche 0051 (validado por ejecución completa en sandbox) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre el vertical 0050 · run #61 VERDE)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = vertical member_360 @ facc83a · run #61 VERDE — el bump va encima)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0051}" ] || { echo "X md5 del 0051: ${MD5_REAL} ≠ ${MD5_0051} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: la decimaseptima CERRADA en el árbol (facc83a) y masters aún v9.28
grep -q "Version: 9.28" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters NO están en v9.28 (¿bump ya aplicado?)"; exit 1; }
grep -q "Version: 9.29" club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "X masters ya en v9.29 — ¿0051 ya aplicado?"; exit 1; }
grep -q "async def get_member_identity" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/member_360_repo.py \
  || { echo "X cirugía async del in-memory member_360 AUSENTE (¿base sin el vertical 0050?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0017_member360.py ] \
  || { echo "X alembic 0017_member360 ausente (¿base sin el vertical 0050?)"; exit 1; }
grep -q "wellness §3.8-DECIMOSEXTA CERRADOS" club-platform-castillo_country_club/MASTER_CHECKPOINT.md \
  || { echo "X checkpoint sin la decimosexta absorbida (estado inesperado)"; exit 1; }
echo "anclas  : masters v9.28 (bump pendiente) ✓ · member_360 async/0017 en árbol ✓ · checkpoint en estado G33 ✓"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0051 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #62 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #62 · 5/5 jobs VERDE (docs-only — cifras = las del run #61): consistency 13/13 con v9.29 (BASE=CP=CL) · pytest 929 · persistencia 83/83 · ruff 1199 ≤ 1282 · mypy 723 ≤ 733 · smoke B0"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-g34/1.0"}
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
                    print("✓ CI VERDE — BUMP G34 CERRADO: masters v9.29 · Ola 2.1-decimaseptima absorbida · G34 GENERACIÓN COMPLETA (17 verticales · Q-PER-01 → 2 · persistencia 83/83 · pytest 929 · ruff 1199 · mypy 723)")
                    print("   LA OLA DE PERSISTENCIA SIN DEPENDENCIAS TERMINÓ: quedan document_intelligence (RAG lazy) + ml_intelligence (numpy/prophet) — olas aparte por dependencia · siguiente decisión: Ola 2.3 Q-PER-03 (ApprovalEngine) o las olas dedicadas")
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
