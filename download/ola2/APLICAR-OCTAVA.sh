#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-OCTAVA.sh · Ola 2.1-octava (0028) · vertical communication
# 9 tablas + CommunicationRepository async contrato EXACTO (35
# métodos · None/[]/dict · async-FIRST drop-in — 0 cirugía, el
# agente YA awaited sus 38 call sites · 0 privados tocados)
# Base EXACTA: audit/p2c3 @ ecd9ffe (G24 cerrado · run #38 VERDE)
# Validación previa por ejecución contra el árbol real:
#   git am VERDE · checker 13/13 v9.19 · persistence completa
#   46/46 (venv slim del lock) · AST contrato 35/35 firmas exactas
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-OCTAVA.sh 2>&1 | tee download/ola2/OUT-APLICAR-OCTAVA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=ecd9ffe ; BRANCH=audit/p2c3
PATCH=download/ola2/0028-feat-Ola2.1-octava-vertical-communication-9-tablas-repo-async-suite.patch
MD5_0028=cf90fab23c071cc097332d4f9b350bc4

echo "══ APLICAR-OCTAVA · Ola 2.1-octava (0028) · vertical communication ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (la octava va EXACTO sobre el G24 cerrado)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = G24 CERRADO ecd9ffe · run #38 VERDE)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0028}" ] || { echo "X md5 del 0028: ${MD5_REAL} ≠ ${MD5_0028} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas del contenido (estado esperado = v9.19 + séptima aplicada)
grep -q '### Version: 9.19 · Generación G24' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X MASTER_BASE: no está en v9.19 (¿G24 aplicado?)"; exit 1; }
grep -q '2.1-septima: satisfaction)' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "X bootstrap: falta el swap de la séptima (¿0026 aplicado?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0007_satisfaction.py ] \
  || { echo "X 0007_satisfaction.py ausente — la séptima NO está aplicada"; exit 1; }
[ ! -f club-platform-castillo_country_club/backend/alembic/versions/0008_communication.py ] \
  || { echo "X 0008 ya existe — la octava YA está aplicada"; exit 1; }
[ ! -f club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/communication_repo.py ] \
  || { echo "X el repo ORM communication YA existe"; exit 1; }
[ ! -f club-platform-castillo_country_club/backend/tests/unit/persistence/test_communication_persistence.py ] \
  || { echo "X la suite de persistencia communication YA existe"; exit 1; }
grep -q '12 repos in-memory restantes' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters: cifra '12 repos' viva no encontrada (¿post-G24?)"; exit 1; }
grep -q 'guest + satisfaction)' .github/workflows/ci.yml \
  || { echo "X ci.yml: el paso persistence no incluye la séptima"; exit 1; }
echo "anclas  : masters v9.19 ✓ · bootstrap séptima ✓ · 0007 presente ✓ · 0008/ORM/suite ausentes ✓ · masters 12 repos ✓ · ci séptima ✓"
echo

echo "── PASO 1 · git am (commit convencional del parche) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0028 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #39 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #39 · 5/5 jobs VERDE · backend persistence ahora 46 tests (auth+family+engagement+event+compliance+guest+satisfaction+communication) · pytest 892"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-octava/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-octava CERRADA (0028 @ %s · persistencia 46/46 · suite 892 · Q-PER-01 → 11)" % short)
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
