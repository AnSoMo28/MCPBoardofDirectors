#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-BUMP-G30.sh · bump 0041 · masters v9.25 (decimatercera absorbida)
#   Solo los 3 masters (mecánica G28/G29): Version headers + Pipeline
#   History + CHANGELOG G30 + §3.8-DECIMATERCERA nueva + cifras del
#   árbol (alembic 0013 · 912 tests · 13 suites · 6 repos restantes)
#   + END markers v9.25. Absorbe la cadena completa: refactor 0039
#   (run #50) + vertical 0040 (run #51).
#   Base EXACTA: audit/p2c3 @ 2a63042 (vertical 0040 aplicado ·
#   run #51 VERDE 5/5 · persistencia 66/66 · pytest 912).
#   Validación previa por ejecución (sandbox): consistency 13/13
#   sobre los masters bumped · dry-run del git am sobre 2a63042
#   pristine con TODO re-ejecutado (consistency 13/13 ·
#   persistencia 66/66 · pytest 912/912 · smoke B0 VERDE).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G30.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G30.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=2a63042 ; BRANCH=audit/p2c3
PATCH=download/ola2/0041-chore-G30-masters-v9.25-Ola-2.1-decimatercera-absorbida.patch
MD5_0041=4378fa93507902959f9d46169f171ff4

echo "══ APLICAR-BUMP-G30 · bump 0041 (solo 3 masters · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre el vertical 0040 @ 2a63042)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = vertical 0040 @ 2a63042 · run #51 VERDE 5/5 · persistencia 66/66)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0041}" ] || { echo "X md5 del 0041: ${MD5_REAL} ≠ ${MD5_0041} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: vertical 0040 aplicado (repo ORM age_group existe · alembic 0013 existe) · masters aún v9.24
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/age_group_repo.py >/dev/null 2>&1 \
  || { echo "X el repo ORM age_group NO existe — el vertical 0040 no está aplicado"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0013_age_group.py >/dev/null 2>&1 \
  || { echo "X alembic 0013 NO existe — el vertical 0040 no está aplicado"; exit 1; }
grep -q '### Version: 9.24' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.24 — base incorrecta (¿bump G30 ya aplicado?)"; exit 1; }
grep -q '§3.8-DECIMATERCERA' club-platform-castillo_country_club/MASTER_CHECKPOINT.md \
  && { echo "X ya existe §3.8-DECIMATERCERA — ¿bump G30 ya aplicado?"; exit 1; }
echo "anclas  : vertical 0040 aplicado ✓ (repo ORM + alembic 0013) · masters v9.24 · bump NO aplicado ✓"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0041 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #52 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #52 · 5/5 jobs VERDE (bump de solo-documentación: pytest 912 · persistencia 66/66 · ruff 1264 · mypy 703 · smoke B0 · consistency 13/13 con MC-01 BASE=CP=CL=9.25 y MC-09 END=v9.25)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-bump-g30/1.0"}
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
                    print("✓ CI VERDE — G30 CERRADO (masters v9.25 · §3.8-DECIMATERCERA · Q-PER-01 → 6 · pytest 912 · persistencia 66/66 · 13 verticales de persistencia real)")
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
