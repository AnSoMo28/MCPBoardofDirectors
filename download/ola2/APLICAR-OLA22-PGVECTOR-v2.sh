#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-OLA22-PGVECTOR-v2.sh — parche 0056-bis · FIX del run #67
# (3 bugs raíz del PgVectorStore contra PG real, cerrados y
# validados por ejecución contra PostgreSQL 16 + pgvector local).
#
# Anclas: fbc2f7b (0056 aplicado · run #67 ROJO — este parche lo
# cierra). Poll: patrón python/urllib (veredicto SOLO al completar).
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0056-bis-fix-Ola2.2-run67.patch"
EXPECT_MD5="716c0d3309422be098a6033938c5cadd"
ANCHOR="fbc2f7b"   # punta: 0056 aplicado (run #67 rojo — este fix lo cierra)
OUT="download/ola2/OUT-APLICAR-OLA22-PGVECTOR-v2.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-OLA22-PGVECTOR-v2 · parche 0056-bis (fix run #67 · 3 bugs raíz) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = 0056 aplicado · run #67 rojo — el fix va encima)"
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
# anclas del fix: el 0056 aplicado debe tener los casts ROTOS presentes
grep -q "::jsonb::vector" club-platform-castillo_country_club/backend/src/club_mcp/rag/pg_vectorstore.py \
  || { echo "✗ casts rotos ausentes — ¿0056 ya fixeado o base no es fbc2f7b?"; exit 1; }
# ancla REAL de "suite ya fixeada": el import efectivo de rag_orm al inicio
# de módulo (la mención en el docstring original da falso positivo).
grep -qE "^(import|from) club_mcp\.db\.orm\.rag_orm" club-platform-castillo_country_club/backend/tests/unit/persistence/test_rag_vectorstore_persistence.py \
  && { echo "✗ suite YA importa rag_orm (import real) — ¿0056-bis ya aplicado?"; exit 1; }
echo "anclas : casts rotos presentes ✓ · suite sin import real de rag_orm ✓ (0056 original, esperado — docstring lo menciona, no confunde)"

echo ""
echo "── PASO 1 · git am (fix run #67) + push ──"
git am "$PATCH" || { git am --abort 2>/dev/null; echo "✗ am falló — abortado, nada quedó aplicado"; exit 1; }
NEW="$(git rev-parse --short HEAD)"
echo "✓ 0056-bis aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin audit/p2c3 || { echo "✗ push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${ANCHOR}..${NEW} audit/p2c3 -> audit/p2c3 (run #68 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #68 · 5/5 VERDE: consistency 13/13 · pytest 941+25=966 (6 PG-tests AHORA corren de verdad contra el service) · persistencia 95+6=101 · ruff ≤1196 (local 1188) · mypy 721 ≤ 723 · smoke B0"
echo "EVIDENCIA LOCAL (por qué este run va verde): los 6 PG-tests corrieron 25/25 contra PostgreSQL 16.2 REAL con pgvector (pgserver del sandbox) — write-restart-read · ACL \$lte por rol (offset de numeración \$n arreglado) · update/delete/stats · register_vector + Vector params canónicos del README oficial."
NEWF="$(git rev-parse HEAD)"
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-0056bis/1.0"}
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
                    print("✓ CI VERDE — OLA 2.2 CERRADA (run #67 rojo → 0056-bis → run #68 verde): swap Chroma→pgvector completo con SQL REAL validado")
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
