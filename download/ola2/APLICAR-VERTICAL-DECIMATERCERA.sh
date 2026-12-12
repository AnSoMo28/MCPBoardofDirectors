#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-DECIMATERCERA.sh · parche 0040 · vertical age_group
#   Decimotercer vertical de persistencia real (Ola 2.1-decimatercera
#   · PATH 2.2 · 13º repo): AgeGroupRepository ORM async contrato
#   EXACTO 18/18 — drop-in tras el refactor 0039 (el agente YA
#   consume solo los públicos: 0 bytes del agente tocados).
#   4 tablas (activities JSONB · enrollments normalizadas · monthly
#   snapshots PK compuesto · member_counts censo) · alembic 0013 ·
#   suite 4 · swap OPT-IN 13º repo.
#   FIX DENTRO: models/age_group_activity.py importaba uuid4 sin
#   import (bug latente TAMBIÉN del in-memory — lección guest §1.1).
#   Base EXACTA: audit/p2c3 @ d84cecd (refactor 0039 cerrado · run
#   #50 VERDE 5/5).
#   Validación previa por ejecución (sandbox bajo lock del CI):
#   AST 18/18 · pytest 912 · persistencia 66 · ruff 1264 (=−1) ·
#   mypy 703 (=−1) · smoke B0 · drop-in agente↔ORM VERDE · alembic
#   head 0013 · dry-run am con TODO re-ejecutado.
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-DECIMATERCERA.sh 2>&1 | tee download/ola2/OUT-APLICAR-VERTICAL-DECIMATERCERA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=d84cecd ; BRANCH=audit/p2c3
PATCH=download/ola2/0040-feat-Ola2.1-decimatercera-vertical-age_group.patch
MD5_0040=8c2294c46beb47c9475d3bbbd94db03a

echo "══ APLICAR-VERTICAL-DECIMATERCERA · parche 0040 (age_group · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el vertical va EXACTO sobre el refactor 0039 @ d84cecd)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = refactor 0039 @ d84cecd · run #50 VERDE 5/5)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0040}" ] || { echo "X md5 del 0040: ${MD5_REAL} ≠ ${MD5_0040} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: refactor 0039 aplicado (0 privados en el agente) · vertical NO aplicado
grep -q 'self\.repo\._' club-platform-castillo_country_club/backend/src/club_mcp/agents/age_group.py \
  && { echo "X el agente age_group aún toca privados — ¿refactor 0039 NO aplicado?"; exit 1; }
[ -f club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/age_group_repo.py ] \
  && { echo "X ya existe el repo ORM age_group — ¿vertical ya aplicado?"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0013_age_group.py ] \
  && { echo "X ya existe alembic 0013 — ¿vertical ya aplicado?"; exit 1; }
grep -q 'age_group)' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  && { echo "X bootstrap ya lista decimatercera — ¿vertical ya aplicado?"; exit 1; }
echo "anclas  : refactor 0039 aplicado (agente desacoplado) ✓ · repo ORM + alembic 0013 ausentes ✓ · swap pendiente ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0040 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #51 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #51 · 5/5 jobs VERDE · pytest 912 (908+4) · persistencia 66/66 · ruff 1264 ≤ 1282 (BAJA 1) · mypy 703 ≤ 733 (BAJA 1) · smoke B0 · consistency 13/13 (masters v9.24 intactos)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-vertical-decimatercera/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-DECIMATERCERA CERRADA (age_group → 4 tablas · contrato 18/18 · 13º repo persistido · Q-PER-01 → 6)")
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
