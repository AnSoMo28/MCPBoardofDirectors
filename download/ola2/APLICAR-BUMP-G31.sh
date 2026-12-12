#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-BUMP-G31.sh · parche 0044 (bump de masters v9.25 → v9.26)
#   Absorbe la Ola 2.1-decimocuarta (sports_recreation · CI runs
#   #53 refactor 0042 + #54 vertical 0043 VERDE): SOLO los 3
#   masters — MASTER_BASE.md (912→916 · 6→5 repos · alembic
#   0014 · contadores) · MASTER_CHECKLIST.md (CHANGELOG G31 ·
#   70 tests persistencia · ruff 1233 BAJA 43 · mypy 727 BAJA 1) ·
#   MASTER_CHECKPOINT.md (Updates G31 · CHANGELOG G31 ·
#   §3.8-DECIMOCUARTA NUEVO · candidato sports YA MIGRADO ·
#   Q-PER-01 → 5 · siguiente: finance/wellness/member_360).
#   Sin re-baseline de nada (mecánica G30 · 0041): el código no
#   cambia — los gates del CI corren IGUAL (pytest 916 ·
#   persistencia 70/70 · ruff 1233 · mypy 727 · smoke B0) y el
#   consistency 13/13 es el gate PROPIO del bump (verificado en
#   sandbox: 13/13 sobre v9.26 aplicado + dry-run git am sobre
#   8e1bb82 pristine con consistency re-ejecutado 13/13).
#   Base EXACTA: audit/p2c3 @ 8e1bb82 (vertical 0043 aplicado ·
#   run #54 VERDE 5/5).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G31.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G31.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=8e1bb82 ; BRANCH=audit/p2c3
PATCH=download/ola2/0044-chore-G31-masters-v9.26-Ola-2.1-decimocuarta-absorbida.patch
MD5_0044=f26e41b99c54283b43010b2bec20da9c

echo "══ APLICAR-BUMP-G31 · parche 0044 (bump masters v9.26 — validado: consistency 13/13 + dry-run am) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre el vertical 0043 @ 8e1bb82)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = vertical 0043 @ 8e1bb82 · run #54 VERDE 5/5 · 14 verticales)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0044}" ] || { echo "X md5 del 0044: ${MD5_REAL} ≠ ${MD5_0044} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: vertical 0043 aplicado (repo ORM + alembic 0014 + swap) · masters aún en v9.25
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/sports_recreation_repo.py >/dev/null 2>&1 \
  || { echo "X repo ORM sports ausente — el vertical 0043 NO está aplicado"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0014_sports_recreation.py >/dev/null 2>&1 \
  || { echo "X alembic 0014 ausente — el vertical 0043 NO está aplicado"; exit 1; }
grep -q 'if key == "sports_recreation_repo":' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "X swap sports ausente en bootstrap — el vertical 0043 NO está aplicado"; exit 1; }
grep -q "Version: 9.25 · Generación G30" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters NO están en v9.25 — ¿bump G31 ya aplicado?"; exit 1; }
grep -q "Version: 9.26" club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "X masters ya están en v9.26 — ¿bump G31 ya aplicado?"; exit 1; }
echo "anclas  : vertical 0043 aplicado ✓ (repo ORM + alembic 0014 + swap) · masters v9.25 ✓ (bump pendiente)"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0044 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #55 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #55 · 5/5 jobs VERDE (pytest 916 · persistencia 70/70 · ruff 1233 ≤ 1282 · mypy 727 ≤ 733 · smoke B0 · consistency 13/13 CONTRA v9.26 — el gate propio del bump)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-bump-g31/1.0"}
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
                    print("✓ CI VERDE — BUMP G31 CERRADO (masters v9.26 · Ola 2.1-decimocuarta absorbida · Q-PER-01 → 5 · pytest 916 · persistencia 70/70 · 15ª generación)")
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
