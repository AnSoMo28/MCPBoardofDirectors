#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# APLICAR-BUMP-G24.sh · bump G24 de masters (v9.18 → v9.19)
# 0027: solo 3 masters — Ola 2.1-septima absorbida en la capa
# de verdad (patrón G23 f7597d3: changelog + árbol vivo + §3.8-
# SEPTIMA + §14 Q-PER-01 → 12 · pytest 879→885 · persistencia 39)
# Base EXACTA: audit/p2c3 @ fb02cd5 (séptima cerrada · run #37
# VERDE — errata G23.1 + 0026 ya en la historia)
# Validación previa por ejecución (fetch superficial del árbol
# real fb02cd5 + worktree limpio):
#   git am VERDE · checker verify-master-consistency 13/13 sobre
#   v9.19 · errata G23.1 intacta · 0 residuos stale de v9.18
# Si CUALQUIER preflight no calza, aborta sin tocar nada.
# Uso: bash download/ola2/APLICAR-BUMP-G24.sh 2>&1 | tee download/ola2/OUT-APLICAR-BUMP-G24.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
BASE=fb02cd5 ; BRANCH=audit/p2c3 ; RUN37=44665146949
PATCH=download/ola2/0027-chore-G24-masters-v9.19-Ola-2.1-septima-absorbida.patch
MD5_0027=ddbc172df6728e1092f2806e2594a553

echo "══ APLICAR-BUMP-G24 · bump de masters (0027) · v9.18 → v9.19 ══"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)"
echo

echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "X no estás en el repo (correlo desde la raíz)"; exit 1; }
[ "$(git rev-parse --abbrev-ref HEAD)" = "${BRANCH}" ] || { echo "X branch: $(git rev-parse --abbrev-ref HEAD) ≠ ${BRANCH}"; exit 1; }
HEAD_S=$(git rev-parse --short HEAD)
[ "${HEAD_S}" = "${BASE}" ] || { echo "X HEAD: ${HEAD_S} ≠ ${BASE} (el bump va EXACTO sobre la séptima cerrada)"; exit 1; }
DIRTY=$(git status --porcelain | grep -cv '^??' || true)
[ "${DIRTY}" -eq 0 ] || { echo "X ${DIRTY} archivos tracked sucios — commit/stash antes"; exit 1; }
REMOTO=$(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8)
case "${REMOTO}" in "${BASE}"*) echo "remoto : ${REMOTO} ✓ (punta = séptima CERRADA fb02cd5 · run #37 VERDE)";; *) echo "X remoto: ${REMOTO:-sin respuesta} ≠ ${BASE}"; exit 1;; esac
[ -f "${PATCH}" ] || { echo "X no existe ${PATCH}"; exit 1; }
MD5_REAL=$(md5sum "${PATCH}" | cut -d' ' -f1)
[ "${MD5_REAL}" = "${MD5_0027}" ] || { echo "X md5 del 0027: ${MD5_REAL} ≠ ${MD5_0027} (parche corrupto — re-descargar)"; exit 1; }
echo "parche  : ${PATCH} · md5 ✓ (${MD5_REAL})"
# anclas del contenido (estado esperado = v9.18 vivo con séptima aplicada)
grep -q '### Version: 9.18 · Generación G23' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X MASTER_BASE: no está en v9.18 (estado inesperado)"; exit 1; }
grep -q '### Version: 9.18 · Generación G23' club-platform-castillo_country_club/MASTER_CHECKPOINT.md \
  || { echo "X MASTER_CHECKPOINT: no está en v9.18 (estado inesperado)"; exit 1; }
grep -q '### Version: 9.18 · Generación G23' club-platform-castillo_country_club/MASTER_CHECKLIST.md \
  || { echo "X MASTER_CHECKLIST: no está en v9.18 (estado inesperado)"; exit 1; }
grep -q '2.1-septima: satisfaction)' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "X bootstrap: falta el swap de la séptima (¿0026 aplicado?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0007_satisfaction.py ] \
  || { echo "X 0007_satisfaction.py ausente — la séptima NO está aplicada"; exit 1; }
grep -q 'vive acá)\n│   ├── hitl/' club-platform-castillo_country_club/MASTER_BASE.md 2>/dev/null || python3 -c "
src = open('club-platform-castillo_country_club/MASTER_BASE.md', encoding='utf-8').read()
assert 'vive acá)\n│   ├── hitl/' in src, 'errata G23.1: newline de hitl/ no está'
" || { echo "X errata G23.1 NO está en el árbol (parche asume la punta saneada)"; exit 1; }
grep -q '13 repos in-memory restantes' club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "X árbol de MASTER_BASE: cifra '13 repos' viva no encontrada (¿v9.18 sin bump?)"; exit 1; }
echo "anclas  : 3 masters en v9.18 ✓ · bootstrap séptima ✓ · 0007 presente ✓ · errata G23.1 ✓ · árbol 13 repos ✓"
echo

echo "── PASO 1 · git am (commit convencional del parche) + push ──"
git am "${PATCH}" || { git am --abort 2>/dev/null; echo "X am falló — abortado, nada quedó aplicado"; exit 1; }
NEW=$(git rev-parse --short HEAD)
echo "✓ 0027 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
echo "   v9.19 vivo en los 3 masters (checker MC-01 lo confirmará en CI)"
git push origin "${BRANCH}" || { echo "X push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${BASE}..${NEW} ${BRANCH} -> ${BRANCH} (run #38 esperado)"
echo

echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #38 · 5/5 jobs VERDE · consistency 13/13 con masters v9.19 (backend idéntico al #37 — pytest 885)"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-bump-g24/1.0"}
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
                    print("✓ CI VERDE — G24 CERRADO (0027 @ %s · masters v9.19 · séptima absorbida · Q-PER-01 → 12)" % short)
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
