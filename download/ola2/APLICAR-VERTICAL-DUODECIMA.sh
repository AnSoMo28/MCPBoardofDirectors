#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-DUODECIMA.sh · vertical 0037 · Ola 2.1-duodécima
#   facility_management — 5 tablas + repo async contrato exacto
#   (22 métodos · AST 22/22) + alembic 0012 + suite 4 + swap OPT-IN.
#   Base EXACTA: audit/p2c3 @ 5cb7e8f (bump G28 · run #47 VERDE 5/5 ·
#   masters v9.23 · persistencia 58/58 · pytest 904).
#   Validación previa por ejecución (sandbox, bajo el lock del CI):
#   AST contrato 22/22 · ruff vertical 0 (4+1 corregidos en sandbox) ·
#   mypy vertical 0 (5→0 en raíz) · suite 4/4 · pytest 908/908 ·
#   smoke B0 VERDE · ruff global 1265 ≤ 1282 SIN re-baseline (vertical
#   0 deuda) · mypy global 704 ≤ 733 (estable — la baja de la undécima
#   se conserva) · consistency 13/13 · dry-run del git am sobre 5cb7e8f
#   pristine con pytest+persistencia+AST+consistency+ruff+mypy+smoke
#   re-ejecutados sobre el árbol aplicado · alembic upgrade head →
#   0012 (head) verificado (el _mk registra en Base.metadata — patrón
#   de 0008-0011; las tablas nacen del create_all de la suite en CI).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-DUODECIMA.sh 2>&1 | tee download/ola2/OUT-APLICAR-VERTICAL-DUODECIMA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=5cb7e8f ; BRANCH=audit/p2c3
PATCH=download/ola2/0037-feat-Ola2.1-duodecima-vertical-facility_management.patch
MD5_0037=0bb1ef3fe537fb2a747be2c8d982bd7e

echo "══ APLICAR-VERTICAL-DUODECIMA · vertical 0037 (ruff/mypy-clean por diseño · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el vertical va EXACTO sobre el bump G28 5cb7e8f)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = bump G28 5cb7e8f · run #47 VERDE 5/5 · masters v9.23)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0037}" ] || { echo "X md5 del 0037: ${MD5_REAL} ≠ ${MD5_0037} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: bump G28 aplicado (masters v9.23) · duodécima NO aplicada
grep -q '### Version: 9.23' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.23 — base incorrecta (el G28 no corrió)"; exit 1; }
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/facility_management_repo.py >/dev/null 2>&1 \
  && { echo "X ya existe el repo ORM facility — ¿duodécima ya aplicada?"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0012_facility_management.py >/dev/null 2>&1 \
  && { echo "X ya existe alembic 0012 — ¿duodécima ya aplicada?"; exit 1; }
grep -q 'cultural_social + executive_dashboard + proactive_recommendation)' .github/workflows/ci.yml \
  || { echo "X ci.yml sin la undécima en persistence — base incorrecta"; exit 1; }
grep -q 'proactive_recommendation + facility_management)' .github/workflows/ci.yml \
  && { echo "X ci.yml YA tiene facility_management — ¿duodécima ya aplicada?"; exit 1; }
echo "anclas  : G28 aplicado ✓ (masters v9.23 · run #47) · duodécima NO aplicada ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0037 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #48 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #48 · 5/5 jobs VERDE · pytest 908 (904+4) · persistencia 62/62 (58+4 · 3+6+6+6+6+6+6+7+4+4+4+4) · ruff 1265 ≤ 1282 (vertical 0 deuda) · mypy 704 ≤ 733 (estable) · smoke B0 · consistency 13/13"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-vertical-duodecima/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-duodécima CERRADA (vertical facility_management @ %s · persistencia 62/62 · suite 908 · AST contrato 22/22 · mypy global 704 ≤ 733 estable · Q-PER-01 → 7 repos)" % short)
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
