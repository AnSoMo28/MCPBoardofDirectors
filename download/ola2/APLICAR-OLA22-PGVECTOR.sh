#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-OLA22-PGVECTOR.sh — parche 0056 · swap Chroma→pgvector
# (entrega 2 de la escalera post-G35 · la Ola 2.2 que masters
# exigían ANTES del vertical doc_intelligence).
#
# Anclas: d186c3a (refactor 0055 · run #66 VERDE 5/5).
# Poll: patrón python/urllib (veredicto SOLO al completar).
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0056-feat-Ola2.2-swap-chroma-pgvector.patch"
EXPECT_MD5="52628dfd77bd913140e11d747c2c7dfe"
ANCHOR="d186c3a"   # punta real: refactor 0055 · run #66 VERDE
OUT="download/ola2/OUT-APLICAR-OLA22-PGVECTOR.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-OLA22-PGVECTOR · parche 0056 (swap Chroma→pgvector · opt-in) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = refactor 0055 · run #66 VERDE — el swap va encima)"
[ "$(git rev-parse HEAD)" = "$REMOTE" ] || { echo "✗ HEAD local != remoto — sync primero (git pull)"; exit 1; }
STAGED="$(git diff --cached --name-only | wc -l | tr -d ' ')"
[ "$STAGED" = "0" ] || { echo "✗ $STAGED archivo(s) STAGED — git restore --staged . y reintentar"; exit 1; }
PATCH_FILES="$(git apply --numstat "$PATCH" | awk '{print $NF}' | sort -u)"
DIRTY="$(git status --porcelain | awk '{print $NF}' | sort -u)"
CLASH="$(comm -12 <(printf '%s\n' "$DIRTY") <(printf '%s\n' "$PATCH_FILES") | tr '\n' ' ')"
[ -z "$CLASH" ] || { echo "✗ colisión preflight: $CLASH — commiteá o stash primero"; exit 1; }
DIRTY_N="$(printf '%s\n' "$DIRTY" | grep -c . || true)"
echo "local  : en punta ✓ · índice vacío ✓ · sin colisión ✓ ($DIRTY_N sucio(s) FUERA del parche)"
[ -f "$PATCH" ] || { echo "✗ falta $PATCH"; exit 1; }
GOT_MD5="$(md5sum "$PATCH" | cut -d' ' -f1)"
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza: $GOT_MD5 (esperado $EXPECT_MD5)"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"
# anclas del swap: la base debe tener el refactor 0055 y NO el pg_vectorstore
grep -q "rag_service_ready" club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/document_intelligence_repo.py \
  || { echo "✗ contrato 0055 ausente (¿base sin d186c3a?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/src/club_mcp/rag/pg_vectorstore.py ] \
  && { echo "✗ pg_vectorstore.py YA existe — ¿0056 ya aplicado?"; exit 1; }
grep -q 'user_role: str = "socio"' club-platform-castillo_country_club/backend/src/club_mcp/db/repositories/document_intelligence_repo.py \
  || { echo "✗ Q-SEC-04 ausente (¿base sin d186c3a?)"; exit 1; }
echo "anclas : contrato 0055 ✓ · pg_vectorstore ausente ✓ · Q-SEC-04 ✓"

echo ""
echo "── PASO 1 · git am (swap) + push ──"
git am "$PATCH" || { git am --abort 2>/dev/null; echo "✗ am falló — abortado, nada quedó aplicado"; exit 1; }
NEW="$(git rev-parse --short HEAD)"
echo "✓ 0056 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin audit/p2c3 || { echo "✗ push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${ANCHOR}..${NEW} audit/p2c3 -> audit/p2c3 (run #67 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #67 · 5/5 VERDE: consistency 13/13 · pytest 941+19=960 (67 contrato + 6 PG-real NUEVOS en el service) · persistencia 95+6=101 · ruff ≤1196 (local 1188) · mypy 720 ≤ 723 · smoke B0"
echo "NOTA: los 6 PG-tests corren SOLO con el service pgvector/pgvector:pg16 (skipped local sin PG) — write-restart-read + ACL \$lte + update/delete/stats del PgVectorStore."
NEWF="$(git rev-parse HEAD)"
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-0056/1.0"}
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
                    print("✓ CI VERDE — OLA 2.2 CERRADA: Chroma→pgvector swap 1:1 (PgVectorStore misma API · factory opt-in CLUB_RAG_BACKEND=pgvector · alembic 0019 · suite 19 · seed chroma→pg)")
                    print("   LA ESCALERA: entrega 3 = vertical doc_intel ORM (2 tablas · alembic 0020 · Q-PER-01 → 1) · entrega 4 = vertical ml_intel → Q-PER-01 CERRADO")
                    print("   ADOCIÓN (runtime, cuando quieras): CLUB_RAG_BACKEND=pgvector + alembic upgrade + scripts/seed_rag_chroma_to_pg.py — default sigue chromadb (0 cambio)")
                    print("   %s" % run.get("html_url"))
                else:
                    print("✗ CI %s — regla §8: pegame el link del run y el log del job rojo" % run.get("conclusion"))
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
