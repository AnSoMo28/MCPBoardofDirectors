#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-FIX-OCTAVA.sh · fix 0029 del vertical communication
# Cierra el CI ROJO run #39 (ruff ratchet +37 en el 0028) — fix-forward
# regla §8, misma saga que la sexta: diagnóstico read-only → fix · SIN revert.
# Base EXACTA: audit/p2c3 @ ea5e4c0 (0028 aplicado · run #39 ROJO en ruff)
# Validación previa por ejecución contra el árbol real:
#   am VERDE · ruff 1256 ≤ 1282 (vertical 0) · mypy módulos 0 · persistence 46/46
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-FIX-OCTAVA.sh 2>&1 | tee download/ola2/OUT-APLICAR-FIX-OCTAVA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=ea5e4c0 ; BRANCH=audit/p2c3
PATCH=download/ola2/0029-fix-Ola2.1-octava-ruff-mypy-clean-vertical-communication.patch
MD5_0029=8c508dce6cda6c578b31943fcb48f5d2

echo "══ APLICAR-FIX-OCTAVA · fix 0029 (ruff/mypy-clean) · cierra ROJO run #39 ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el fix va EXACTO sobre el 0028 aplicado)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = 0028 ea5e4c0 · run #39 ROJO en ruff ratchet)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0029}" ] || { echo "X md5 del 0029: ${MD5_REAL} ≠ ${MD5_0029} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas del contenido (estado esperado = 0028 APLICADO y SIN fix)
grep -q '2.1-octava: communication)' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "X bootstrap: falta el swap de la octava (¿0028 aplicado?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0008_communication.py ] \
  || { echo "X 0008_communication.py ausente — la octava NO está aplicada"; exit 1; }
[ -f club-platform-castillo_country_club/backend/tests/unit/persistence/test_communication_persistence.py ] \
  || { echo "X la suite communication ausente — la octava NO está aplicada"; exit 1; }
grep -q 'Ola 2.1-octava' .github/workflows/ci.yml \
  || { echo "X ci.yml: persistence no incluye la octava"; exit 1; }
# anclas de que el fix NO está ya aplicado (E741 y dict sin tipar viven = 0028 virgen)
grep -q 'lambda l: l.sent_at' club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/communication_repo.py \
  || { echo "X E741 ya no vive — el fix 0029 YA está aplicado"; exit 1; }
grep -q 'updates: dict$' club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/communication_repo.py \
  || { echo "X 'updates: dict' sin tipar ya no vive — el fix 0029 YA está aplicado"; exit 1; }
echo "anclas  : octava aplicada ✓ (bootstrap swap · 0008 · suite) · 0028 virgen de fix ✓ (E741 + dict sin tipar vivos)"
echo

echo "── PASO 1 · git am (commit convencional del fix) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0029 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #40 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #40 · 5/5 jobs VERDE · ruff 1256 ≤ 1282 (vertical 0 deuda) · persistence 46/46 · pytest 892 · smoke B0 · consistency 13/13"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-fix-octava/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-octava CERRADA (fix 0029 @ %s · persistencia 46/46 · suite 892 · Q-PER-01 → 11 · ruff/mypy bajo baseline)" % short)
                    print("   %s" % run.get("html_url"))
                else:
                    print("⛔ CI ROJO otra vez — regla §8: no toques nada, mandame el link del run:")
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
