#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-DECIMOQUINTA.sh · parche 0045 (vertical finance)
#   Ola 2.1-decimoquinta — decimoquinto vertical de persistencia
#   real (PATH 2.2 · 15º repo de los 5 restantes — el candidato
#   anunciado por G31 END): 5 tablas (finance_expenses ·
#   finance_invoices items JSONB · finance_payments ·
#   finance_budgets H-3 · finance_cash_balance H-3 singleton 45M)
#   + FinanceRepository async contrato EXACTO (17 métodos — misma
#   superficie del in-memory tras la cirugía async del propio
#   vertical) + CIRUGÍA ASYNC del in-memory (17 def → async def,
#   mecánica compliance §3.8-QUINQUE) + 30 awaits del agente +
#   swap OPT-IN 15º repo (alembic 0015 + suite 4).
#   Validado por ejecución COMPLETA en sandbox bajo el lock del CI
#   (uv sync --frozen): pytest 916→920 · persistencia 70→74 ·
#   ruff 1233→1220 BAJA 13 · mypy 727 = baseline (0 deuda nueva) ·
#   smoke B0 VERDE · consistency 13/13 · drop-in 6/6 IDÉNTICO
#   (budget · cash · report · AR · status · trend) contra sqlite
#   real + dry-run git am sobre ffa8674 pristine con TODOS los
#   gates re-ejecutados VERDES.
#   Base EXACTA: audit/p2c3 @ ffa8674 (bump G31 aplicado · run
#   #55 VERDE 5/5 · masters v9.26 intactos — el bump va DESPUÉS).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-DECIMOQUINTA.sh 2>&1 | tee download/ola2/OUT-APLICAR-VERTICAL-DECIMOQUINTA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=ffa8674 ; BRANCH=audit/p2c3
PATCH=download/ola2/0045-feat-Ola2.1-decimoquinta-vertical-finance.patch
MD5_0045=2c5ee2875cdec14509c483dcaca89311

echo "══ APLICAR-VERTICAL-DECIMOQUINTA · parche 0045 (validado por ejecución completa) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el vertical va EXACTO sobre el bump G31 @ ffa8674)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = bump G31 @ ffa8674 · run #55 VERDE 5/5 · masters v9.26)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0045}" ] || { echo "X md5 del 0045: ${MD5_REAL} ≠ ${MD5_0045} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: bump G31 aplicado (masters v9.26) · repo ORM finance ausente · alembic 0015 ausente · agente sync
grep -q "Version: 9.26" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters NO están en v9.26 — ¿bump G31 sin aplicar?"; exit 1; }
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/finance_repo.py >/dev/null 2>&1 \
  && { echo "X repo ORM finance YA existe — ¿0045 ya aplicado?"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0015_finance.py >/dev/null 2>&1 \
  && { echo "X alembic 0015 YA existe — ¿0045 ya aplicado?"; exit 1; }
grep -q "if key == \"finance_repo\":" club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  && { echo "X swap finance YA existe en bootstrap — ¿0045 ya aplicado?"; exit 1; }
grep -qE "^    def create_expense" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/finance_repo.py \
  || { echo "X in-memory finance NO está sync (cirugía pendiente) — estado inesperado"; exit 1; }
echo "anclas  : bump G31 aplicado ✓ (masters v9.26) · repo ORM finance ausente ✓ · alembic 0015 ausente ✓ · in-memory sync ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0045 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #56 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #56 · 5/5 jobs VERDE (pytest 920 · persistencia 74/74 · ruff 1220 ≤ 1282 · mypy 727 ≤ 733 · smoke B0 · consistency 13/13 con masters v9.26 intactos — el bump va DESPUÉS)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-decimoquinta/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-DECIMOQUINTA CERRADA (finance migrado · 15 verticales · persistencia 74/74 · pytest 920 · ruff 1220 BAJA 13 · mypy 727 = baseline · Q-PER-01 → 4)")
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
