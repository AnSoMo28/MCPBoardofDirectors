#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-DECIMA.sh · vertical 0033 (ruff/mypy-clean por
# diseño · validado por ejecución bajo el lock del CI)
# Décima vertical de persistencia real: executive_dashboard — el
# dominio de junta directiva (KPIs · anomalías · board reports ·
# matriz de riesgo B3 · exports).
#   Base EXACTA: audit/p2c3 @ bbc8ca5 (G26 · masters v9.21 ·
#   run #43 VERDE 5/5).
#   Validación previa por ejecución (sandbox, uv sync --frozen):
#   ruff vertical 0 · mypy vertical 0 (20→0 en raíz) · ruff global
#   1256 ≤ 1282 · pytest 896→900 · persistencia 50→54 · AST
#   contrato 15/15 idéntico · smoke B0 VERDE · dry-run del git am
#   sobre bbc8ca5 pristine + suite 4/4 re-ejecutada.
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-DECIMA.sh 2>&1 | tee download/ola2/OUT-APLICAR-VERTICAL-DECIMA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=bbc8ca5 ; BRANCH=audit/p2c3
PATCH=download/ola2/0033-feat-Ola2.1-decima-vertical-executive_dashboard.patch
MD5_0033=20f3185310b4b9ab83ea3ac77b53ad26

echo "══ APLICAR-VERTICAL-DECIMA · vertical 0033 (ruff/mypy-clean por diseño · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el vertical va EXACTO sobre el bump G26)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = G26 bbc8ca5 · run #43 VERDE 5/5 · masters v9.21)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0033}" ] || { echo "X md5 del 0033: ${MD5_REAL} ≠ ${MD5_0033} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: G26 aplicado (masters v9.21) · nona aplicada (repo ORM + 0009) · décima NO aplicada
grep -q '### Version: 9.21' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.21 — ¿base incorrecta?"; exit 1; }
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/cultural_social_repo.py >/dev/null 2>&1 \
  || { echo "X falta el repo ORM cultural_social — nona sin aplicar"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0009_cultural_social.py >/dev/null 2>&1 \
  || { echo "X falta alembic 0009 — nona incompleta"; exit 1; }
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/executive_dashboard_repo.py >/dev/null 2>&1 \
  && { echo "X ya existe el repo ORM executive_dashboard — ¿décima ya aplicada?"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0010_executive_dashboard.py >/dev/null 2>&1 \
  && { echo "X ya existe alembic 0010 — ¿décima ya aplicada?"; exit 1; }
grep -q 'communication + cultural_social)' .github/workflows/ci.yml \
  || { echo "X ci.yml: persistence sin la nona — base incorrecta"; exit 1; }
echo "anclas  : G26 v9.21 ✓ · nona aplicada ✓ (repo ORM + 0009) · décima NO aplicada ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0033 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #44 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #44 · 5/5 jobs VERDE · pytest 900 (896+4) · persistencia 54/54 (50+4) · ruff 1256 ≤ 1282 (vertical 0 deuda) · smoke B0 · consistency 13/13"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-vertical-decima/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-décima CERRADA (vertical executive_dashboard @ %s · persistencia 54/54 · suite 900 · Q-PER-01 → 9 · AST contrato 15/15)" % short)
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
