#!/usr/bin/env bash
# ═════════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-DECIMASEXTA.sh · parche 0048 (Ola 2.1-decimosexta)
#   16ª VERTICAL DE PERSISTENCIA REAL — wellness. El perfilado REAL
#   (§3.2.7) la eligió: 22 métodos públicos · 0 privados tocados por
#   el agente · sin seed · sin deps — pero 22/22 SYNC (la cirugía
#   async más grande de la familia sync: compliance 8 · finance 17
#   · wellness 22 — mecánica §3.8-QUINQUE).
#   El 0048 entrega: 5 tablas (wellness_profiles JSONB lists ·
#   wellness_goals · wellness_activities · wellness_classes ·
#   wellness_appointments) + WellnessRepository ORM async contrato
#   EXACTO (22 métodos — AST 22/22 idéntico) + cirugía async del
#   in-memory (22/22 · 0 cirugía del agente: ya desacoplado) +
#   alembic 0016 + suite persistencia 4 + swap OPT-IN 16º repo.
#   Deuda del vertical pagada DENTRO (lección run #39): UP017×16 ·
#   C401×4 · RUF001/RUF003 · F401 · B905 · F841 + mypy 3→0.
#   Ratchets tras el vertical: ruff 1221→1197 ≤ 1282 (BAJA 24) ·
#   mypy 733→723 ≤ 733 (BAJA 10 — quinta vertical que BAJA mypy).
#   Base EXACTA: audit/p2c3 @ 544675b (run #58 VERDE 5/5).
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-DECIMASEXTA.sh 2>&1 | tee download/ola2/OUT-APLICAR-DECIMASEXTA.txt
# ═════════════════════════════════════════════════════════════════
set -uo pipefail
BASE=544675b ; BRANCH=audit/p2c3
PATCH=download/ola2/0048-feat-Ola2.1-decimaseexta-vertical-wellness-5-tablas-repo-async-suite.patch
MD5_0048=74b978c1522344219cab53a3b0e0de8f

echo "══ APLICAR-VERTICAL-DECIMASEXTA · parche 0048 (validado por ejecución completa en sandbox) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el vertical va EXACTO sobre el bump G32 @ 544675b · run #58 VERDE)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = bump G32 @ 544675b · masters v9.27 · run #58 VERDE — la decimosexta va encima)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0048}" ] || { echo "X md5 del 0048: ${MD5_REAL} ≠ ${MD5_0048} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: wellness IN-MEMORY SYNC (cirugía pendiente) · ORM wellness ausente · alembic head 0015 · bump G32 aplicado
grep -q "    def create_profile" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/wellness_repo.py \
  || { echo "X wellness_repo in-memory NO está sync (¿cirugía ya aplicada?) — base inesperada"; exit 1; }
grep -q "async def create_profile" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/wellness_repo.py \
  && { echo "X cirugía async YA aplicada en in-memory — ¿0048 ya aplicado?"; exit 1; }
[ -f club-platform-castillo_country_club/backend/src/club_mcp/db/orm/wellness_orm.py ] \
  && { echo "X wellness_orm.py YA existe — ¿0048 ya aplicado?"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0016_wellness.py ] \
  && { echo "X alembic 0016 YA existe — ¿0048 ya aplicado?"; exit 1; }
grep -q "0016_wellness\|revision: str = \"0016\"" club-platform-castillo_country_club/backend/alembic/versions/0015_finance.py 2>/dev/null \
  && { echo "X 0015 no debería referenciar 0016"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0015_finance.py >/dev/null 2>&1 \
  || { echo "X alembic 0015_finance ausente (¿base G32 sin el vertical finance?)"; exit 1; }
grep -q "Version: 9.27" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters NO están en v9.27 (¿bump G32 sin aplicar?)"; exit 1; }
echo "anclas  : in-memory wellness SYNC ✓ (22 def · cirugía pendiente) · wellness_orm ausente ✓ · alembic 0016 ausente ✓ · masters v9.27 ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0048 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #59 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #59 · 5/5 jobs VERDE — pytest 925 (+4 persistencia wellness · suite agente 28 intocada en output) · persistencia 79/79 (…+4 wellness) · ruff 1197 ≤ 1282 (BAJA 24) · mypy 723 ≤ 733 (BAJA 10) · smoke B0 · consistency 13/13 v9.27"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-v16/1.0"}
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
                    print("✓ CI VERDE — OLA 2.1-DECIMOSEXTA CERRADA: wellness migrado (16ª vertical · persistencia 79/79 · pytest 925 · Q-PER-01 → 3 · 17ª vertical lista: member_360)")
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
