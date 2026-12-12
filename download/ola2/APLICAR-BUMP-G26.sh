#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-BUMP-G26.sh · bump 0032 (masters v9.21 — nona absorbida)
# Bump documental canónico tras la nona CERRADA:
#   0031 (1d649fe · run #42 VERDE a la PRIMERA — sin saga §8 ·
#   persistencia 50/50 · pytest 896 · Q-PER-01 → 10).
# Base EXACTA: audit/p2c3 @ 1d649fe · solo 3 masters · sin
# re-baseline (ruff 1256 ≤ 1282 · mypy 0 módulos nuevos).
# Validación previa por ejecución sobre el árbol real:
#   git am dry-run VERDE sobre 1d649fe pristine ·
#   verify-master-consistency 13/13 (MC-01 BASE=CP=CL=9.21 ·
#   MC-09 END markers = v9.21) tras el bump.
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G26.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G26.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=1d649fe ; BRANCH=audit/p2c3
PATCH=download/ola2/0032-chore-G26-masters-v9.21-Ola-2.1-nona-absorbida.patch
MD5_0032=700fe5be1de8a322ca0b9343f4c4b234

echo "══ APLICAR-BUMP-G26 · bump 0032 · masters v9.21 (Ola 2.1-nona absorbida) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre la nona 0031)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = nona 1d649fe · run #42 VERDE 5/5 · persistencia 50/50)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0032}" ] || { echo "X md5 del 0032: ${MD5_REAL} ≠ ${MD5_0032} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: nona aplicada (repo ORM existe · alembic 0009 · ci.yml extendido) · masters v9.20 (bump NO aplicado)
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/cultural_social_repo.py >/dev/null 2>&1 \
  || { echo "X falta el repo ORM cultural_social — nona sin aplicar"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0009_cultural_social.py >/dev/null 2>&1 \
  || { echo "X falta alembic 0009 — nona incompleta"; exit 1; }
grep -q 'satisfaction + communication + cultural_social)' .github/workflows/ci.yml \
  || { echo "X ci.yml: persistence sin la nona — base incorrecta"; exit 1; }
grep -q '### Version: 9.20' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.20 — ¿base incorrecta?"; exit 1; }
grep -q 'END OF MASTER_BASE.md v9.20' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X END marker no es v9.20"; exit 1; }
grep -q 'Version: 9.21' club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "X masters YA en v9.21 — ¿bump ya aplicado?"; exit 1; }
echo "anclas  : nona aplicada ✓ (repo ORM + 0009 + CI) · masters v9.20 ✓ (bump NO aplicado)"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0032 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #43 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #43 · 5/5 jobs VERDE · consistency 13/13 (MC-01 v9.21 · MC-09 END v9.21) · pytest 896 · persistencia 50/50 · ruff/mypy bajo baseline"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-bump-g26/1.0"}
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
                    print("✓ CI VERDE — G26 CERRADO · Ola 2.1-nona ABSORBIDA en masters v9.21 · Q-PER-01 → 10 repos · pytest 896 · persistencia 50/50")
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
