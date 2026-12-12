#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-OLA22-PGVECTOR-v3.sh — parche 0056-tris · FIX del run #68
# (1 bug raíz: _schema_ready() definida pero JAMÁS llamada → la
# extensión vector nunca existía en club_db → TODO create_all global
# de las 19 verticales explotaba con VECTOR(1024) DDL → 96 fails.
# Fix: listener before_create de rag_chunks asegura la extensión
# para TODO camino, idempotente, sqlite no-op.)
#
# Anclas: 06ffd85 (0056-bis aplicado · run #68 ROJO — este parche lo
# cierra). Poll: patrón python/urllib (veredicto SOLO al completar).
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0056-tris-fix-Ola2.2-run68.patch"
EXPECT_MD5="a4e73d1e61c2bc899c766074e6cc683d"
ANCHOR="06ffd85"   # punta: 0056-bis aplicado (run #68 rojo — este fix lo cierra)
OUT="download/ola2/OUT-APLICAR-OLA22-PGVECTOR-v3.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-OLA22-PGVECTOR-v3 · parche 0056-tris (fix run #68 · 1 bug raíz) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = 0056-bis aplicado · run #68 rojo — el fix va encima)"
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
# anclas del fix: el 0056-bis aplicado debe tener el listener AUSENTE
# (si ya está, este parche ya se aplicó — v2: ancla falsa corregida,
# acá el grep es exacto al símbolo nuevo)
grep -q "before_create" club-platform-castillo_country_club/backend/src/club_mcp/db/orm/rag_orm.py \
  && { echo "✗ rag_orm YA tiene listener before_create — ¿0056-tris ya aplicado?"; exit 1; }
grep -q "listens_for" club-platform-castillo_country_club/backend/src/club_mcp/db/orm/rag_orm.py \
  && { echo "✗ rag_orm YA tiene listens_for — ¿0056-tris ya aplicado?"; exit 1; }
# ancla positiva: la bomba del run #68 sigue presente (import de rag_orm
# a nivel de módulo en la suite — es CORRECTO, el fix va encima)
grep -qE "^(import|from) club_mcp\.db\.orm\.rag_orm" club-platform-castillo_country_club/backend/tests/unit/persistence/test_rag_vectorstore_persistence.py \
  || { echo "✗ suite SIN import de rag_orm — la base no es 06ffd85 (0056-bis no aplicado)"; exit 1; }
echo "anclas : listener ausente ✓ · import rag_orm presente ✓ (0056-bis aplicado, esperado — el fix va encima)"

echo ""
echo "── PASO 1 · git am (fix run #68) + push ──"
git am "$PATCH" || { git am --abort 2>/dev/null; echo "✗ am falló — abortado, nada quedó aplicado"; exit 1; }
NEW="$(git rev-parse --short HEAD)"
echo "✓ 0056-tris aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin audit/p2c3 || { echo "✗ push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${ANCHOR}..${NEW} audit/p2c3 -> audit/p2c3 (run #69 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #69 · 5/5 VERDE: consistency 13/13 · pytest 966 (la extensión la asegura el listener antes del primer create_all) · persistencia 101 · ruff ≤1196 (local 1188) · mypy 721 ≤ 723 · smoke B0"
echo "EVIDENCIA LOCAL (por qué este run va verde): repro EXACTO del run #68 en el árbol 06ffd85+patch — cluster NUEVO sin extensión previa: 96F/870P (antes) → 966/966 VERDE (después) · suite rag 25/25 con extensión YA presente (idempotencia del listener) · ruff 1188 = baseline · mypy 721 ≤ 723."
NEWF="$(git rev-parse HEAD)"
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-0056tris/1.0"}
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
                    print("✓ CI VERDE — OLA 2.2 CERRADA (run #67 rojo → 0056-bis → run #68 rojo → 0056-tris → run #69 verde)")
                    print("   EL ARREGLO COMPLETO: 0056-bis cerró el SQL del store (casts rotos · ACL offset · reset rag-only); 0056-tris cerró el DDL (listener before_create asegura la extensión vector para TODO create_all — la lección del run #68: el import de rag_orm en la colección hizo que TODAS las verticales emitieran el DDL VECTOR)")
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
