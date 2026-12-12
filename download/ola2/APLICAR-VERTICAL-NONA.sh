#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-NONA.sh · vertical 0031 (Ola 2.1-nona: cultural_social)
# Noveno vertical de persistencia real — 4 tablas + repo async contrato
# exacto (23 métodos · drop-in, el agente YA awaited en 48 call sites) +
# alembic 0009 + swap OPT-IN 9º + suite 4.
# Base EXACTA: audit/p2c3 @ 570b2f5 (G25 · run #41 VERDE · masters v9.20)
# Validación previa por ejecución contra el árbol real (lección run #39
# aplicada ANTES del push):
#   ruff vertical 0 deuda · mypy vertical 0 · pytest 896/896 ·
#   persistencia 50/50 (write-restart-read) · AST contrato 23/23 ·
#   ruff global 1256 ≤ baseline 1282 — bajo el lock del CI
#   (uv sync --frozen), NO bajo venv de máquina.
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-VERTICAL-NONA.sh 2>&1 | tee download/ola2/OUT-APLICAR-VERTICAL-NONA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=570b2f5 ; BRANCH=audit/p2c3
PATCH=download/ola2/0031-feat-Ola2.1-nona-vertical-cultural_social.patch
MD5_0031=d89364c3bc6b7f2f5b88cdaf0dbcef5a

echo "══ APLICAR-VERTICAL-NONA · vertical 0031 (ruff/mypy-clean por diseño · validado por ejecución) ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el vertical va EXACTO sobre el bump G25)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = G25 570b2f5 · run #41 VERDE · masters v9.20)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0031}" ] || { echo "X md5 del 0031: ${MD5_REAL} ≠ ${MD5_0031} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas: masters v9.20 (G25 aplicado) · 0008 último alembic · in-memory intacto
grep -q '### Version: 9.20' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X masters no están en v9.20 — ¿G25 sin aplicar?"; exit 1; }
grep -q 'END OF MASTER_BASE.md v9.20' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X END marker no es v9.20"; exit 1; }
ls club-platform-castillo_country_club/backend/alembic/versions/0008_communication.py >/dev/null 2>&1 \
  || { echo "X falta alembic 0008 (octava) — base incorrecta"; exit 1; }
ls club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/cultural_social_repo.py >/dev/null 2>&1 \
  && { echo "X el repo ORM cultural_social YA existe — ¿vertical ya aplicada?"; exit 1; }
grep -q 'class CulturalSocialRepository' club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/cultural_social_repo.py \
  || { echo "X falta el in-memory cultural_social"; exit 1; }
grep -q 'satisfaction + communication)' .github/workflows/ci.yml \
  || { echo "X ci.yml: persistence sin la octava — base incorrecta"; exit 1; }
echo "anclas  : G25 v9.20 ✓ · 0008 último ✓ · in-memory intacto ✓ · vertical NO aplicada ✓"
echo

echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0031 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #42 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #42 · 5/5 jobs VERDE · ruff 1256 ≤ 1282 (vertical 0 deuda) · persistence 50/50 · pytest 896 · smoke B0 · consistency 13/13"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-vertical-nona/1.0"}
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
                    print("✓ CI VERDE — Ola 2.1-nona CERRADA (vertical cultural_social @ %s · persistencia 50/50 · suite 896 · Q-PER-01 → 10 · ruff/mypy bajo baseline)" % short)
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
