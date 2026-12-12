#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-REFACTOR-SPORTS.sh · refactor 0042 · contrato sports_recreation
#   desacoplado (pre-vertical, mecánica del 0039 age_group):
#   repo +7 públicos observables (5 vistas de lectura + status_value
#   delega _ev + parse_date delega _parse_date) · agente 27 sitios
#   self.repo._* reescritos sobre públicos · FIX datetime/Any latente
#   (repo y agente — lección guest §1.1: get_court_utilization y
#   _parse_date explotaban contra runtime real; las 4 herramientas
#   del agente afectadas NO tienen tests que las cubran).
#   Validado por ejecución: probe A/B byte a byte cmp == 0 (25493
#   bytes · generated_at normalizado — uuid4/now no-determinísticos
#   por diseño) · pytest 912/912 · mypy global 700 (BAJA 3) · ruff
#   global 1256 ≤ 1282 (BAJA 8 vertical) · smoke B0 VERDE · dry-run
#   git am sobre 640f77b pristine con TODO re-ejecutado.
#   Base EXACTA: audit/p2c3 @ 640f77b (bump G30 aplicado · run #52
#   VERDE 5/5 · masters v9.25).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-REFACTOR-SPORTS.sh 2>&1 | tee download/ola2/OUT-APLICAR-REFACTOR-SPORTS.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=640f77b ; BRANCH=audit/p2c3
PATCH=download/ola2/0042-refactor-Ola2.1-decima-cuarta-pre-contrato-sports-recreation.patch
MD5_0042=b101d29b42c95e7060a2397eeaa8eb83

echo "══ APLICAR-REFACTOR-SPORTS · parche 0042 (contrato desacoplado · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el refactor va EXACTO sobre el bump G30 @ 640f77b)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = bump G30 @ 640f77b · run #52 VERDE 5/5 · masters v9.25)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0042}" ] || { echo "X md5 del 0042: ${MD5_REAL} ≠ ${MD5_0042} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: agente AÚN acoplado (toca privados) · sin get_reservations_view · fix imports NO aplicado
N_PRIV=$(grep -c "self\.repo\._" club-platform-castillo_country_club/backend/src/club_mcp/agents/sports_recreation_agent.py || true)
[ "${N_PRIV}" -eq 27 ] || { echo "X agente: ${N_PRIV} sitios self.repo._* ≠ 27 (el árbol no es el esperado — ¿refactor ya aplicado?)"; exit 1; }
grep -q "def get_reservations_view" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/sports_recreation_repo.py \
  && { echo "X ya existe get_reservations_view — ¿refactor 0042 ya aplicado?"; exit 1; }
grep -q "^from datetime import datetime" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/sports_recreation_repo.py \
  && { echo "X el repo YA importa datetime — fix latente ya aplicado (¿refactor ya aplicado?)"; exit 1; }
echo "anclas  : agente acoplado (27 privados) ✓ · repo sin públicos del contrato ✓ · fix datetime/Any NO aplicado ✓"
echo

echo "── PASO 1 · git am (commit convencional del refactor) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0042 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #53 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #53 · 5/5 jobs VERDE (refactor drop-in: pytest 912 · persistencia 66/66 · ruff 1256 ≤ 1282 (BAJA 8) · mypy 700 ≤ 733 (BAJA 3) · smoke B0 · consistency 13/13 con masters v9.25 intactos)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-refactor-sports/1.0"}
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
                    print("✓ CI VERDE — REFACTOR 0042 CERRADO (sports_recreation desacoplado · 7 públicos · 27 sitios reescritos · fix datetime/Any latente · mypy 700 BAJA 3)")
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
