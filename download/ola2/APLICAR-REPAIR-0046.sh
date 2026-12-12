#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-REPAIR-0046.sh · parche 0046 (fix quirúrgico del run #56)
#   Ola 2.1-decimoquinta — REPAIR del único test rojo del run #56
#   (919/920): test_contract_empty_and_drop_in_inmemory fallaba
#   SOLO contra PG real. Causa raíz (evidencia del log del usuario):
#   get_budget del repo ORM iteraba el result-set de un SELECT sin
#   ORDER BY — PG (MVCC) mueve una fila UPDATE-ada al final del
#   heap, así que tras el set_budget("maintenance") la línea
#   "maintenance" volvía ÚLTIMA (sqlite conserva el orden físico
#   → por eso el sandbox y CI-sqlite lo daban verde: 920/920).
#   El orden contractual del in-memory es el del dict sembrado en
#   __init__ (orden ExpenseCategory).
#   FIX (quirúrgico, 2 archivos):
#   1. get_budget itera ExpenseCategory (el ENUM, orden
#      contractual) con .get(cat.value, 0.0) — NUNCA el result-set.
#      Auditoría completa de orden del repo: report ✓ order_by(id)
#      + sorted · AR ✓ buckets dict fijo · trend ✓ sorted · list_*
#      ✓ order_by(id) — SOLO get_budget filtraba orden físico.
#   2. Test de regresión test_budget_lines_enum_order_not_physical:
#      borra las 9 filas sembradas y las reinserta AL REVÉS (heap
#      físico garantizado NO-enum, verificado con SELECT directo),
#      y exige el orden enum — muere en cualquier backend que
#      devuelva el heap (bug #56 reproducido contr factualmente
#      en sandbox sqlite: result-set reversed ≠ enum).
#   Validado por ejecución COMPLETA bajo el lock del CI (uv sync
#   --frozen): pytest 920→921 · persistencia 74→75 · ruff
#   1221 ≤ 1282 · mypy 727 ≤ 733 (0 deuda nueva) · dry-run git am
#   sobre b23080d pristine ✓.
#   Base EXACTA: audit/p2c3 @ b23080d (0045 aplicado · run #56
#   ROJO 919/920 · masters v9.26 intactos — el bump va DESPUÉS).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-REPAIR-0046.sh 2>&1 | tee download/ola2/OUT-APLICAR-REPAIR-0046.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=b23080d ; BRANCH=audit/p2c3
PATCH=download/ola2/0046-fix-Ola2.1-decimoquinta-get-budget-orden-enum-no-heap-fisico.patch
MD5_0046=057b1504efa3861d51ebb4bd8acf4d08

echo "══ APLICAR-REPAIR-0046 · parche 0046 (fix del run #56 · validado por ejecución completa) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el repair va EXACTO sobre el 0045 @ b23080d — el commit del run #56)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = 0045 @ b23080d · run #56 ROJO 919/920 — este repair lo cierra)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0046}" ] || { echo "X md5 del 0046: ${MD5_REAL} ≠ ${MD5_0046} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: 0045 aplicado (repo ORM finance presente · alembic 0015 presente) + fix AÚN ausente
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/finance_repo.py >/dev/null 2>&1 \
  || { echo "X repo ORM finance ausente — ¿0045 sin aplicar?"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0015_finance.py >/dev/null 2>&1 \
  || { echo "X alembic 0015 ausente — ¿0045 sin aplicar?"; exit 1; }
grep -q "for cat, budgeted in budgets.items():" club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/finance_repo.py \
  || { echo "X get_budget YA itera el enum — ¿0046 ya aplicado (o b23080d no es la base)?"; exit 1; }
grep -q "test_budget_lines_enum_order_not_physical" club-platform-castillo_country_club/backend/tests/unit/persistence/test_finance_persistence.py \
  && { echo "X test de regresión YA existe — ¿0046 ya aplicado?"; exit 1; }
echo "anclas  : 0045 aplicado ✓ (repo ORM + alembic 0015) · fix de orden ausente ✓ · test regresión ausente ✓"
echo

echo "── PASO 1 · git am (commit convencional del repair) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0046 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #57 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #57 · 5/5 jobs VERDE (pytest 921 · persistencia 75/75 · ruff 1221 ≤ 1282 · mypy 727 ≤ 733 · smoke B0 · consistency 13/13 con masters v9.26 intactos — el bump va DESPUÉS)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-repair-0046/1.0"}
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
                    print("✓ CI VERDE — REPAIR 0046 CERRADO: run #56 (919/920 por orden de heap PG) reparado · pytest 921 · persistencia 75/75 · Ola 2.1-decimoquinta verde COMPLETA")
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
