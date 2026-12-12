#!/usr/bin/env bash
# ═════════════════════════════════════════════════════════════════
# APLICAR-BUMP-G33.sh · parche 0049 (Ola 2.1-decimosexta absorbida)
#   Bump de masters v9.27 → v9.28: G32 cerró la decimoquinta y G33
#   absorbe la DECIMOSEXTA. Docs-only (3 masters · 281+/25-) —
#   el código NO cambia: los gates del run #59 (pytest 925 ·
#   persistencia 79/79 · ruff 1197 · mypy 723) ya son los del
#   bump; consistency pasa a 13/13 con v9.28 (BASE=CP=CL).
#   Contenido: CHANGELOG G33 (aritmética REAL engagement 62.5 ·
#   saga #59 A LA PRIMERA — segunda seguida sin ROJO) · §3.8-
#   DECIMOSEXTA (perfilado 22m/0 privados/2 staticmethods NO
#   tocados · cirugía async 22/22 la más grande de la familia
#   sync 8→17→22 · deuda pagada DENTRO ruff 35→0 + mypy 3→0 ·
#   BAJA de ambos ratchets −24/−10) · Q-PER-01 → 3 ·
#   siguiente: member_360 (11m sync · compute read-heavy).
#   Base EXACTA: audit/p2c3 @ 0c8438a (run #59 VERDE 5/5).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G33.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G33.txt
# ═════════════════════════════════════════════════════════════════
set -uo pipefail
BASE=0c8438a ; BRANCH=audit/p2c3
PATCH=download/ola2/0049-chore-G33-masters-v9.28-Ola-2.1-decimosexta-absorbida.patch
MD5_0049=8508e19e6477a40267c3b6c11ad0e68f

echo "══ APLICAR-BUMP-G33 · parche 0049 (validado por ejecución completa en sandbox) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre la decimosexta @ 0c8438a · run #59 VERDE 5/5)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = vertical wellness @ 0c8438a · run #59 VERDE — el bump va encima)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0049}" ] || { echo "X md5 del 0049: ${MD5_REAL} ≠ ${MD5_0049} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: la decimosexta CERRADA en el árbol (0c8438a) y masters aún v9.27
grep -q "Version: 9.27" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters NO están en v9.27 (¿bump ya aplicado?)"; exit 1; }
grep -q "Version: 9.28" club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "X masters ya en v9.28 — ¿0049 ya aplicado?"; exit 1; }
grep -q "async def create_profile" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/wellness_repo.py \
  || { echo "X cirugía async del in-memory wellness AUSENTE (¿base sin el vertical 0048?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0016_wellness.py ] \
  || { echo "X alembic 0016_wellness ausente (¿base sin el vertical 0048?)"; exit 1; }
grep -q "finance §3.8-DECIMOQUINTA CERRADOS" club-platform-castillo_country_club/MASTER_CHECKPOINT.md \
  || { echo "X checkpoint sin la decimoquinta absorbida (estado inesperado)"; exit 1; }
echo "anclas  : masters v9.27 (bump pendiente) ✓ · wellness async/0016 en árbol ✓ · checkpoint en estado G32 ✓"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0049 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #60 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #60 · 5/5 jobs VERDE (docs-only — cifras = las del run #59): consistency 13/13 con v9.28 (BASE=CP=CL) · pytest 925 · persistencia 79/79 · ruff 1197 ≤ 1282 · mypy 723 ≤ 733 · smoke B0"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-g33/1.0"}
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
                    print("✓ CI VERDE — BUMP G33 CERRADO: masters v9.28 · Ola 2.1-decimosexta absorbida · G33 GENERACIÓN COMPLETA (16 verticales · Q-PER-01 → 3 · persistencia 79/79 · pytest 925 · ruff 1197 · mypy 723)")
                    print("   17ª vertical lista: member_360 (11m sync · compute read-heavy — perfilar de primera)")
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
