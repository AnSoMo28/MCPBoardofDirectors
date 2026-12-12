#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-REFACTOR-AGEGROUP.sh · parche 0039 · contrato age_group
#   (pre-requisito de la decimotercera vertical)
#   El agente age_group tocaba 6 privados del repo (acoplamiento) —
#   este parche desacopla: repo expone 3 públicos observables
#   (get_distribution · get_activity_enrollment ·
#   get_monthly_snapshots) y el agente consume SOLO contrato.
#   Output del agente IDÉNTICO byte a byte (verificado en sandbox:
#   cmp == 0 sobre 3288 bytes · 4 métodos · mismo seed).
#   Base EXACTA: audit/p2c3 @ a4f105c (G29 cerrado · masters v9.24
#   · run #49 VERDE 5/5).
#   Validación previa por ejecución (sandbox bajo lock del CI):
#   pytest 908/908 · ruff 1265 = baseline · mypy 704 ≤ 733 ·
#   smoke B0 VERDE · dry-run am con todo re-ejecutado.
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-REFACTOR-AGEGROUP.sh 2>&1 | tee download/ola2/OUT-APLICAR-REFACTOR-AGEGROUP.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=a4f105c ; BRANCH=audit/p2c3
PATCH=download/ola2/0039-refactor-Ola2.1-decima-tercera-pre-contrato-age-group.patch
MD5_0039=caf8b2ea053284913d9243d4f040406d

echo "══ APLICAR-REFACTOR-AGEGROUP · parche 0039 (contrato observable · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el refactor va EXACTO sobre el bump G29 @ a4f105c)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = bump G29 @ a4f105c · run #49 VERDE 5/5 · masters v9.24)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0039}" ] || { echo "X md5 del 0039: ${MD5_REAL} ≠ ${MD5_0039} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: G29 aplicado (masters v9.24) · refactor NO aplicado (agente aún toca privados)
grep -q '### Version: 9.24' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.24 — base incorrecta"; exit 1; }
grep -q 'self\.repo\._' club-platform-castillo_country_club/backend/src/club_mcp/agents/age_group.py \
  || { echo "X el agente age_group ya NO toca privados — ¿refactor ya aplicado?"; exit 1; }
grep -q 'async def get_distribution' club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/age_group_repo.py \
  && { echo "X ya existe get_distribution — ¿refactor ya aplicado?"; exit 1; }
echo "anclas  : masters v9.24 ✓ · agente acoplado (6 privados) ✓ · refactor NO aplicado ✓"
echo

echo "── PASO 1 · git am (commit convencional del refactor) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0039 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #50 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #50 · 5/5 jobs VERDE · pytest 908 (0 tests tocados) · persistencia 62/62 · ruff 1265 ≤ 1282 (= baseline · 0 deuda nueva) · mypy 704 ≤ 733 (estable) · smoke B0 · consistency 13/13"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-refactor-agegroup/1.0"}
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
                    print("✓ CI VERDE — REFACTOR age_group CERRADO (agente desacoplado · 3 públicos observables · contrato byte a byte · decimotercera vertical queda drop-in)")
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
