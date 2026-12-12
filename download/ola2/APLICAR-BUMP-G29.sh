#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-BUMP-G29.sh · bump 0038 · masters v9.24 (duodécima absorbida)
#   Solo los 3 masters (mecánica G28): Version headers + Pipeline
#   History + CHANGELOG G29 + §3.8-DUODECIMA nueva + cifras del árbol
#   + END markers v9.24. Incluye ERRATA: BASE v9.23 decía "9
#   persistencia" (stale) → cifra REAL 12 suites (62 tests).
#   Base EXACTA: audit/p2c3 @ 15f9db7 (vertical 0037 aplicado ·
#   run #48 VERDE 5/5 · persistencia 62/62 · pytest 908).
#   Validación previa por ejecución (sandbox): consistency 13/13
#   sobre los masters bumped · dry-run del git am sobre 15f9db7
#   pristine con consistency re-ejecutado (13/13) · persistencia
#   62/62 re-ejecutada sobre el árbol aplicado.
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G29.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G29.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=15f9db7 ; BRANCH=audit/p2c3
PATCH=download/ola2/0038-chore-G29-masters-v9.24-Ola-2.1-duodecima-absorbida.patch
MD5_0038=dcb5eed320ec86249ba84ded0af543ae

echo "══ APLICAR-BUMP-G29 · bump 0038 (solo 3 masters · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre el vertical 0037 @ 15f9db7)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = vertical 0037 @ 15f9db7 · run #48 VERDE 5/5 · persistencia 62/62)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0038}" ] || { echo "X md5 del 0038: ${MD5_REAL} ≠ ${MD5_0038} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: vertical 0037 aplicado (repo ORM facility existe · alembic 0012 existe) · masters aún v9.23
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/facility_management_repo.py >/dev/null 2>&1 \
  || { echo "X el repo ORM facility NO existe — el vertical 0037 no está aplicado"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0012_facility_management.py >/dev/null 2>&1 \
  || { echo "X alembic 0012 NO existe — el vertical 0037 no está aplicado"; exit 1; }
grep -q '### Version: 9.23' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.23 — base incorrecta (¿bump G29 ya aplicado?)"; exit 1; }
grep -q '§3.8-DUODECIMA' club-platform-castillo_country_club/MASTER_CHECKPOINT.md \
  && { echo "X ya existe §3.8-DUODECIMA — ¿bump G29 ya aplicado?"; exit 1; }
echo "anclas  : vertical 0037 aplicado ✓ (repo ORM + alembic 0012) · masters v9.23 · bump NO aplicado ✓"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0038 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #49 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #49 · 5/5 jobs VERDE (bump de solo-documentación: pytest 908 · persistencia 62/62 · ruff 1265 · mypy 704 · smoke B0 · consistency 13/13 con MC-01 BASE=CP=CL=9.24 y MC-09 END=v9.24)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-bump-g29/1.0"}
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
                    print("✓ CI VERDE — G29 CERRADO (masters v9.24 · §3.8-DUODECIMA · Q-PER-01 → 7 · pytest 908 · persistencia 62/62 · 12 verticales de persistencia real)")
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
