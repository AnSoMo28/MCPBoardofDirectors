#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-BUMP-G32.sh · parche 0047 (masters v9.26 → v9.27)
#   G32 — Ola 2.1-decimoquinta absorbida. Bump de masters que
#   cierra la 15ª vertical de persistencia real (finance) tras
#   el repair 0046: CHANGELOG G32 + §3.8-DECIMOQUINTA nueva +
#   Q-PER-01 5→4 repos + contadores (pytest 921 · persistencia
#   75/75 · alembic 0015) + END markers — mecánica EXACTA del
#   bump G31 (ffa8674), replicada.
#   El bump NO toca código ni manifest: los jobs del CI son los
#   MISMOS del run #57 (pytest 921 · persistencia 75/75 · ruff
#   1221 ≤ 1282 · mypy 727 ≤ 733) + consistency ahora contra
#   v9.27 (13/13 — validado por ejecución tras el am en
#   sandbox, igual que el G31).
#   Base EXACTA: audit/p2c3 @ 98cc4de (repair 0046 aplicado ·
#   run #57 VERDE 5/5 — el bump va DESPUÉS, como siempre).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G32.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G32.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=98cc4de ; BRANCH=audit/p2c3
PATCH=download/ola2/0047-chore-G32-masters-v9.27-Ola2.1-decimoquinta-absorbida.patch
MD5_0047=b756ff4093e9de83ced6d94af9fdf967

echo "══ APLICAR-BUMP-G32 · parche 0047 (masters v9.27 · validado por ejecución completa) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre el repair 0046 @ 98cc4de · run #57 VERDE)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = repair 0046 @ 98cc4de · run #57 VERDE 5/5 — este bump cierra la ola)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0047}" ] || { echo "X md5 del 0047: ${MD5_REAL} ≠ ${MD5_0047} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: repair aplicado (fix del orden enum + test de regresión) · masters en v9.26 · bump ausente
grep -q "for cat in ExpenseCategory:" club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/finance_repo.py \
  || { echo "X repair 0046 NO aplicado (get_budget no itera el enum) — base inesperada"; exit 1; }
grep -q "test_budget_lines_enum_order_not_physical" club-platform-castillo_country_club/backend/tests/unit/persistence/test_finance_persistence.py \
  || { echo "X test de regresión MVCC ausente — ¿repair 0046 sin aplicar?"; exit 1; }
grep -q "Version: 9.26" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters NO están en v9.26 — ¿bump G32 ya aplicado o base inesperada?"; exit 1; }
grep -q "CHANGELOG G32" club-platform-castillo_country_club/MASTER_CHECKLIST.md \
  && { echo "X CHANGELOG G32 YA existe — ¿0047 ya aplicado?"; exit 1; }
grep -q "§3.8-DECIMOQUINTA OLA 2.1-DECIMOQUINTA" club-platform-castillo_country_club/MASTER_CHECKPOINT.md \
  && { echo "X §3.8-DECIMOQUINTA YA existe — ¿0047 ya aplicado?"; exit 1; }
echo "anclas  : repair 0046 aplicado ✓ (enum + regresión) · masters v9.26 ✓ · CHANGELOG G32 ausente ✓ · §3.8-DECIMOQUINTA ausente ✓"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0047 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
# consistencia local INMEDIATA (la misma que corre el CI — el G31 la corrió antes del push)
python3 club-platform-castillo_country_club/scripts/verify-master-consistency.py || { echo "X consistency local ROJA tras el am — am --abort y mandame el OUT"; git am --abort 2>/dev/null || git reset -q --hard "${BASE}"; exit 1; }
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #58 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #58 · 5/5 jobs VERDE — IGUAL que el #57 (pytest 921 · persistencia 75/75 · ruff 1221 ≤ 1282 · mypy 727 ≤ 733 · smoke B0) + consistency contra v9.27 (13/13 — ya validada localmente arriba)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-bump-g32/1.0"}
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
                    print("✓ CI VERDE — BUMP G32 CERRADO: masters v9.27 · Ola 2.1-DECIMOQUINTA ABSORBIDA COMPLETA (finance migrado · 15 verticales · persistencia 75/75 · pytest 921 · Q-PER-01 → 4 · 16ª vertical lista: wellness)")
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
