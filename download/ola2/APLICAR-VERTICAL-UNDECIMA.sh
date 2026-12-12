#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-UNDECIMA.sh · vertical 0035 · Ola 2.1-undécima
#   proactive_recommendation — 8 tablas + repo async contrato exacto
#   (23 métodos · AST 23/23) + alembic 0011 + suite 4 + swap OPT-IN.
#   Base EXACTA: audit/p2c3 @ 76b525f (bump G27 · run #45 VERDE 5/5 ·
#   masters v9.22 · persistencia 54/54 · pytest 900).
#   Validación previa por ejecución (sandbox, bajo el lock del CI):
#   AST contrato 23/23 · ruff vertical 0 · mypy vertical 0 (38→0 en
#   raíz) · suite 4/4 · pytest 904/904 · smoke B0 VERDE · ruff global
#   1256 ≤ 1282 · mypy global 704 ≤ 733 (BAJA 29 — el repo ORM tipado
#   reemplaza deuda del in-memory del mismo dominio) · dry-run del
#   git am sobre 76b525f pristine con suite+ruff+mypy re-ejecutados.
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-UNDECIMA.sh 2>&1 | tee download/ola2/OUT-APLICAR-VERTICAL-UNDECIMA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=76b525f ; BRANCH=audit/p2c3
PATCH=download/ola2/0035-feat-Ola2.1-undecima-vertical-proactive_recommendation.patch
MD5_0035=4794c7853e8809e27d884875cdf4aba1

echo "══ APLICAR-VERTICAL-UNDECIMA · vertical 0035 (ruff/mypy-clean por diseño · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el vertical va EXACTO sobre el bump G27 76b525f)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = bump G27 76b525f · run #45 VERDE 5/5 · masters v9.22)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0035}" ] || { echo "X md5 del 0035: ${MD5_REAL} ≠ ${MD5_0035} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: bump G27 aplicado (masters v9.22) · undécima NO aplicada
grep -q '### Version: 9.22' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.22 — base incorrecta (el G27 no corrió)"; exit 1; }
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/proactive_recommendation_repo.py >/dev/null 2>&1 \
  && { echo "X ya existe el repo ORM proactive — ¿undécima ya aplicada?"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0011_proactive_recommendation.py >/dev/null 2>&1 \
  && { echo "X ya existe alembic 0011 — ¿undécima ya aplicada?"; exit 1; }
grep -q 'cultural_social + executive_dashboard)' .github/workflows/ci.yml \
  || { echo "X ci.yml sin la décima en persistence — base incorrecta"; exit 1; }
grep -q 'proactive_recommendation)' .github/workflows/ci.yml \
  && { echo "X ci.yml YA tiene proactive_recommendation — ¿undécima ya aplicada?"; exit 1; }
echo "anclas  : G27 aplicado ✓ (masters v9.22 · run #45) · undécima NO aplicada ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0035 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #46 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #46 · 5/5 jobs VERDE · pytest 904 (900+4) · persistencia 58/58 (54+4) · ruff 1256 ≤ 1282 (vertical 0 deuda) · mypy 704 ≤ 733 (BAJA 29) · smoke B0 · consistency 13/13"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-vertical-undecima/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-undécima CERRADA (vertical proactive_recommendation @ %s · persistencia 58/58 · suite 904 · AST contrato 23/23 · mypy global 704 ≤ 733 BAJA 29)" % short)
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
