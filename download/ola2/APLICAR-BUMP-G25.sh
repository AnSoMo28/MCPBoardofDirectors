#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-BUMP-G25.sh · bump 0030 (masters v9.20 — Ola 2.1-octava absorbida)
# La ola CERRADA (ea5e4c0 → ed35109 · saga §8: run #39 ROJO → fix 0029 →
# run #40 VERDE) queda absorbida en la capa de verdad. Patrón G23/G24:
# SOLO los 3 masters — sin re-baseline.
# Base EXACTA: audit/p2c3 @ ed35109 (run #40 VERDE · 5/5 jobs)
# Validación previa por ejecución contra el árbol real:
#   am VERDE · verify-master-consistency.py 13/13 (MC-01 v9.20 · MC-09 END v9.20)
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G25.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G25.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=ed35109 ; BRANCH=audit/p2c3
PATCH=download/ola2/0030-chore-G25-masters-v9.20-Ola-2.1-octava-absorbida.patch
MD5_0030=e381e53d7998d7593807d38baf05c678

echo "══ APLICAR-BUMP-G25 · bump 0030 · masters v9.20 (Ola 2.1-octava absorbida) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre el fix 0029)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = fix 0029 ed35109 · run #40 VERDE 5/5)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0030}" ] || { echo "X md5 del 0030: ${MD5_REAL} ≠ ${MD5_0030} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: octava CERRADA (0028 + 0029) · masters aún v9.19
grep -q '2.1-octava: communication)' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "X bootstrap: falta el swap de la octava"; exit 1; }
grep -q 'lambda log: log.sent_at' club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/communication_repo.py \
  || { echo "X el fix 0029 NO está aplicado (E741 sigue vivo)"; exit 1; }
grep -q 'Ola 2.1-octava' .github/workflows/ci.yml \
  || { echo "X ci.yml: persistence no incluye la octava"; exit 1; }
grep -q '### Version: 9.19' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters ya no están en v9.19 — ¿bump ya aplicado?"; exit 1; }
grep -q 'END OF MASTER_BASE.md v9.19' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X END marker no es v9.19 — estado inesperado"; exit 1; }
echo "anclas  : octava cerrada ✓ (bootstrap + fix 0029 + ci) · masters v9.19 ✓ (bump NO aplicado)"
echo

echo "── PASO 1 · git am (commit convencional del bump) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0030 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #41 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #41 · 5/5 jobs VERDE · consistency 13/13 (MC-01 v9.20 · MC-09 END v9.20) · pytest 892 · persistence 46/46 · ruff/mypy bajo baseline"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-bump-g25/1.0"}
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
                    print("✓ CI VERDE — G25 CERRADO · Ola 2.1-octava ABSORBIDA en masters v9.20 · Q-PER-01 → 11 repos · pytest 892 · persistencia 46/46")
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
