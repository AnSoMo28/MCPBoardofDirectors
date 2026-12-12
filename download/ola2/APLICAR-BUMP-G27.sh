#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-BUMP-G27.sh · bump 0034 · masters v9.22 (Ola 2.1-décima absorbida)
#   Base EXACTA: audit/p2c3 @ e0c6960 (décima · run #44 VERDE 5/5 ·
#   persistencia 54/54 · pytest 900).
#   Validación previa por ejecución (sandbox): consistency 13/13
#   sobre el árbol bumped (MC-01 BASE=CP=CL=9.22 · MC-09 END=9.22)
#   + dry-run del git am sobre e0c6960 pristine con consistency
#   re-ejecutado (13/13).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G27.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G27.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=e0c6960 ; BRANCH=audit/p2c3
PATCH=download/ola2/0034-chore-G27-masters-v9.22-Ola-2.1-decima-absorbida.patch
MD5_0034=124f94d900e98e03efaba96a4cf9aabd

echo "══ APLICAR-BUMP-G27 · bump 0034 · masters v9.22 (Ola 2.1-décima absorbida) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre la décima e0c6960)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = décima e0c6960 · run #44 VERDE 5/5 · persistencia 54/54)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0034}" ] || { echo "X md5 del 0034: ${MD5_REAL} ≠ ${MD5_0034} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: décima aplicada (repo ORM + 0010 + CI) · masters v9.21 (bump NO aplicado)
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/executive_dashboard_repo.py >/dev/null 2>&1 \
  || { echo "X falta el repo ORM executive_dashboard — décima sin aplicar"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0010_executive_dashboard.py >/dev/null 2>&1 \
  || { echo "X falta alembic 0010 — décima incompleta"; exit 1; }
grep -q 'cultural_social + executive_dashboard)' .github/workflows/ci.yml \
  || { echo "X ci.yml: persistence sin la décima — base incorrecta"; exit 1; }
grep -q '### Version: 9.21' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.21 — ¿base incorrecta?"; exit 1; }
grep -q '### Version: 9.22' club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "X ya existe masters v9.22 — ¿bump ya aplicado?"; exit 1; }
grep -q '§3.8-DÉCIMA' club-platform-castillo_country_club/MASTER_CHECKPOINT.md \
  && { echo "X ya existe §3.8-DÉCIMA — ¿bump ya aplicado?"; exit 1; }
echo "anclas  : décima aplicada ✓ (repo ORM + 0010 + CI) · masters v9.21 ✓ (bump NO aplicado)"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0034 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #45 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #45 · 5/5 jobs VERDE · consistency 13/13 (MC-01 v9.22 · MC-09 END v9.22) · pytest 900 · persistencia 54/54 · ruff/mypy bajo baseline"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-bump-g27/1.0"}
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
                    print("✓ CI VERDE — G27 CERRADO · Ola 2.1-décima ABSORBIDA en masters v9.22 · Q-PER-01 → 9 repos · pytest 900 · persistencia 54/54")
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
