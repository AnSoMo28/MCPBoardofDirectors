#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-SEPTIMA.sh · Ola 2.1-septima — vertical satisfaction
# 0026: 3 tablas + repo async contrato exacto + alembic 0007 + suite 6
# Base EXACTA: audit/p2c3 @ 22bc720 (G23 cerrado f7597d3 + errata G23.1
# 0025 · run #36 VERDE — la séptima va sobre la punta ACTUAL)
# Validación previa por ejecución (sandbox espejo, uv.lock):
#   persistencia 39/39 + back-to-back · agente 21/21 · drop-in
#   agente↔repo ORM · ruff/mypy módulos nuevos 0 deuda · suite 885
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-SEPTIMA.sh 2>&1 | tee download/ola2/OUT-APLICAR-SEPTIMA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=22bc720 ; BRANCH=audit/p2c3 ; RUN36=44662900904
PATCH=download/ola2/0026-feat-Ola2.1septima-vertical-satisfaction-3-tablas-repo-async-suite.patch
MD5_0026=c5793f83e767bcddd0bc8f85c498488b

echo "══ APLICAR-SEPTIMA · Ola 2.1-septima (0026) · vertical satisfaction ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (la séptima va EXACTO sobre la punta post-errata)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = G23 cerrado f7597d3 + errata G23.1 22bc720 · run #36 VERDE)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0026}" ] || { echo "X md5 del 0026: ${MD5_REAL} ≠ ${MD5_0026} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas del contenido (el diff toca bootstrap/ci.yml — verifican que el estado es el esperado)
grep -q '2.1-quinqua: compliance · 2.1-sexta: guest)"' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "X bootstrap: falta el label post-sexta (estado inesperado)"; exit 1; }
grep -q 'persistence (write → restart → read OK · auth + family + engagement + event + compliance + guest)' .github/workflows/ci.yml \
  || { echo "X ci.yml: falta la etiqueta persistence post-sexta (estado inesperado)"; exit 1; }
[ ! -f club-platform-castillo_country_club/backend/alembic/versions/0007_satisfaction.py ] \
  || { echo "X 0007_satisfaction.py YA existe — ¿ya aplicado?"; exit 1; }
echo "anclas  : bootstrap label post-sexta ✓ · ci.yml persistence post-sexta ✓ · 0007 ausente ✓"
echo

echo "── PASO 1 · git am (commit convencional del parche) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0026 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #37 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #37 · 5/5 jobs VERDE · backend persistence ahora 39 tests (auth+family+engagement+event+compliance+guest+satisfaction) · pytest 885"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-septima/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-septima CERRADA (0026 @ %s · persistencia 39/39 · suite 885 · Q-PER-01 → 12)" % short)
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
