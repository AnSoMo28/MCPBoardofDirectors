#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-REFACTOR-0055.sh — refactor pre-contrato doc_intelligence
# (parche 0055 · entrega 1 de la escalera post-G35 · patrón 0039/0042
# aplicado por TERCERA vez). 0 cambio de comportamiento — solo cierre
# de túneles + Q-SEC-04 residuo.
#
# Anclas: a9f8ed8 (bump G35 · run #65 VERDE 5/5 · masters v9.30).
# Poll: patrón python/urllib del BUMP-G34/G35 — NUNCA grep sobre JSON.
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0055-refactor-Ola2.1-decimoctava-pre-contrato-RAG-publico.patch"
EXPECT_MD5="f3d35cf86719e62e6b73f497cb097bf8"
ANCHOR="a9f8ed8"   # punta real: bump G35 · run #65 VERDE
OUT="download/ola2/OUT-APLICAR-REFACTOR-0055.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-REFACTOR-0055 · parche 0055 (refactor pre-contrato doc_intel · 0 cambio de comportamiento) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = bump G35 · run #65 VERDE 5/5 — el refactor va encima)"
[ "$(git rev-parse HEAD)" = "$REMOTE" ] || { echo "✗ HEAD local != remoto — sync primero (git pull)"; exit 1; }
STAGED="$(git diff --cached --name-only | wc -l | tr -d ' ')"
[ "$STAGED" = "0" ] || { echo "✗ hay $STAGED archivo(s) STAGED — git am exige índice vacío: git restore --staged . y reintentar"; exit 1; }
PATCH_FILES="$(git apply --numstat "$PATCH" | awk '{print $NF}' | sort -u)"
DIRTY="$(git status --porcelain | awk '{print $NF}' | sort -u)"
CLASH="$(comm -12 <(printf '%s\n' "$DIRTY") <(printf '%s\n' "$PATCH_FILES") | tr '\n' ' ')"
[ -z "$CLASH" ] || { echo "✗ colisión preflight: archivo(s) SUCIO(S) que el parche también toca — commiteá o stash: $CLASH"; exit 1; }
DIRTY_N="$(printf '%s\n' "$DIRTY" | grep -c . || true)"
echo "local  : en punta ✓ · índice vacío ✓ · sin colisión ✓ ($DIRTY_N sucio(s) FUERA del parche — download/, worklog.md: no afectan git am)"
[ -f "$PATCH" ] || { echo "✗ falta $PATCH"; exit 1; }
GOT_MD5="$(md5sum "$PATCH" | cut -d' ' -f1)"
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza: $GOT_MD5 (esperado $EXPECT_MD5)"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"
# anclas del refactor: los 7 túneles presentes en la base (antes del parche)
grep -q "self\.repo\.rag\.search_engine\.search" club-platform-castillo_country_club/backend/src/club_mcp/agents/document_intelligence_agent.py \
  || { echo "✗ túnel search_engine ausente (¿base sin a9f8ed8 / parche ya aplicado?)"; exit 1; }
grep -q 'user_role: str = "admin"' club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/document_intelligence_repo.py \
  || { echo "✗ defaults admin ausentes (¿parche ya aplicado?)"; exit 1; }
grep -q 'rag_service = getattr(doc_repo, "_rag_service", None)' club-platform-castillo_country_club/backend/src/club_mcp/bootstrap.py \
  || { echo "✗ getattr bootstrap ausente (¿parche ya aplicado?)"; exit 1; }
echo "anclas : 7 túneles presentes en base ✓ · defaults admin en repo ✓ · getattr bootstrap ✓"

echo ""
echo "── PASO 1 · git am (refactor) + push ──"
git am "$PATCH" || { git am --abort 2>/dev/null; echo "✗ am falló — abortado, nada quedó aplicado"; exit 1; }
NEW="$(git rev-parse --short HEAD)"
echo "✓ 0055 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin audit/p2c3 || { echo "✗ push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${ANCHOR}..${NEW} audit/p2c3 -> audit/p2c3 (run #66 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #66 · 5/5 jobs VERDE (refactor 0-cambio: cifras = las del run #65): consistency 13/13 con v9.30 (BASE=CP=CL) · pytest 941 · persistencia 95/95 · ruff ≤ 1196 (local 1189) · mypy 719 ≤ 723 · smoke B0"
NEWF="$(git rev-parse HEAD)"
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-0055/1.0"}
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
                    print("✓ CI VERDE — REFACTOR 0055 CERRADO: contrato RAG público del repo · 7 túneles agente + 2 auto-túneles + 2 bloques ChromaDB duplicados absorbidos · Q-SEC-04 residuo CERRADO (admin→socio ×2) · 3ª aplicación del patrón refactor→vertical")
                    print("   ESCALERA POST-G35: entrega 2 = Ola 2.2 (Chroma→pgvector · swap de archivo misma API) · entrega 3 = vertical doc_intel (2 tablas · alembic 0019) · entrega 4 = vertical ml_intel (cross-domain + filterwarnings) → Q-PER-01 CERRADO")
                    print("   %s" % run.get("html_url"))
                else:
                    print("✗ CI %s — regla §8: pegame el link del run y el log del job rojo; la sesión se dedica a cerrarlo" % run.get("conclusion"))
                    print("   %s" % run.get("html_url"))
                raise SystemExit(0)
        else:
            print("%d/20 · sin run para %s todavía" % (i, short))
    except SystemExit:
        raise
    except Exception as e:
        print("%d/20 · (%s)" % (i, e))
    time.sleep(30)
print("✗ TIMEOUT esperando el run — verificá Actions y pegá el resultado")
print("   link: https://github.com/AnSoMo28/MCPBoardofDirectors/actions?query=branch:audit/p2c3")
PY

echo ""
echo "══ LISTO · pegá TODO este OUT de vuelta ══"
