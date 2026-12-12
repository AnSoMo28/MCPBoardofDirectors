#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-DECIMOCUARTA.sh · vertical 0043 · sports_recreation
#   El decimocuarto vertical de persistencia real (Ola 2.1-decimocuarta ·
#   PATH 2.2 · 14º repo de los 6 restantes — el candidato del refactor
#   0042): 7 tablas espejo 1:1 (reservations · tournaments ·
#   fitness_classes · coaching_sessions · equipment · leagues ·
#   recommendations) + repo ORM async contrato EXACTO (40 métodos ·
#   AST 40/40 idéntico: 25 CRUD + 8 analytics F32 + 7 vistas del
#   refactor 0042) + alembic 0014 + suite 4 + swap OPT-IN 14º repo.
#   Las vistas del contrato 0042 se completan ASYNC en este vertical
#   (in-memory + ORM + 11 awaits del agente — contrato observable
#   unificado, mecánica 0039/0040) + fix F821 SportsRecommendation
#   del agente (import faltante pre-existente).
#   Validado por ejecución (sandbox, bajo el lock del CI):
#   AST contrato 40/40 · drop-in agente↔ORM cmp == 0 (25075 bytes ·
#   ids/timestamps normalizados) · pytest 912→916 · persistencia
#   66→70 · ruff global 1233 ≤ 1282 (BAJA 43 vs 1276 pristine) ·
#   mypy global 727 ≤ 733 (BAJA 1 vs 728) · smoke B0 VERDE ·
#   alembic upgrade head → 0014 · dry-run git am sobre 8f0a638
#   pristine con TODO re-ejecutado (916/916 · 70/70 · mypy 727 ·
#   smoke B0).
#   Base EXACTA: audit/p2c3 @ 8f0a638 (refactor 0042 aplicado ·
#   run #53 VERDE 5/5 · masters v9.25 intactos).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-DECIMOCUARTA.sh 2>&1 | tee download/ola2/OUT-APLICAR-VERTICAL-DECIMOCUARTA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=8f0a638 ; BRANCH=audit/p2c3
PATCH=download/ola2/0043-feat-Ola2.1-decimocuarta-vertical-sports-recreation.patch
MD5_0043=9604964865c39cc8122ecb4d6ac3ca6f

echo "══ APLICAR-VERTICAL-DECIMOCUARTA · parche 0043 (validado por ejecución completa) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el vertical va EXACTO sobre el refactor 0042 @ 8f0a638)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = refactor 0042 @ 8f0a638 · run #53 VERDE 5/5 · agente desacoplado)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0043}" ] || { echo "X md5 del 0043: ${MD5_REAL} ≠ ${MD5_0043} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: refactor 0042 aplicado (0 privados en el agente) · repo ORM sports ausente · alembic 0014 ausente
N_PRIV=$(grep -c "self\.repo\._" club-platform-castillo_country_club/backend/src/club_mcp/agents/sports_recreation_agent.py || true)
[ "${N_PRIV}" -eq 0 ] || { echo "X agente: ${N_PRIV} privados ≠ 0 — el refactor 0042 NO está aplicado"; exit 1; }
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/sports_recreation_repo.py >/dev/null 2>&1 \
  && { echo "X ya existe el repo ORM sports — ¿vertical 0043 ya aplicado?"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0014_sports_recreation.py >/dev/null 2>&1 \
  && { echo "X ya existe alembic 0014 — ¿vertical 0043 ya aplicado?"; exit 1; }
grep -q 'if key == "sports_recreation_repo":' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  && { echo "X bootstrap ya tiene el swap sports (bloque _orm_repo) — ¿0043 aplicado?"; exit 1; }
echo "anclas  : refactor 0042 aplicado ✓ (agente 0 privados) · repo ORM sports ausente ✓ · alembic 0014 ausente ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0043 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #54 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #54 · 5/5 jobs VERDE (pytest 916 · persistencia 70/70 · ruff 1233 ≤ 1282 · mypy 727 ≤ 733 · smoke B0 · consistency 13/13 con masters v9.25 intactos — el bump va DESPUÉS)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-vertical-decimo-cuarta/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-DECIMOCUARTA CERRADA (sports_recreation migrado · 14 verticales · persistencia 70/70 · pytest 916 · ruff 1233 BAJA 43 · mypy 727 BAJA 1 · Q-PER-01 → 5)")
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
