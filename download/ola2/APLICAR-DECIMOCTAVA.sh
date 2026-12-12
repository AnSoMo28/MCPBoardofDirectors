#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-DECIMOCTAVA.sh — parche 0057 · vertical document_intelligence
# (Ola 2.1-decimoctava · 18ª vertical · Q-PER-01 → 1 repo restante)
#
# 2 dicts → 2 tablas (documents + knowledge_reports) + repo ORM async
# contrato EXACTO 19/19 AST (pipeline RAG heredado de la 2.2 — la
# property rag conserva el lazy build y rag_service_ready NO dispara
# el build: 0055 W-2b intacto) + alembic 0020 + suite 4 + swap OPT-IN
# 18º repo (bootstrap + db/orm docstring + CI persistence job).
#
# Anclas: 1abed2c (0056-tris aplicado · run #69 VERDE — Ola 2.2
# CERRADA). Poll: patrón python/urllib (veredicto SOLO al completar).
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0057-feat-Ola2.1-decimoctava-vertical-document_intelligence.patch"
EXPECT_MD5="0fe306649ff0e25305e2db3ae433d58a"
ANCHOR="1abed2c"   # punta: 0056-tris aplicado (run #69 VERDE — Ola 2.2 cerrada)
OUT="download/ola2/OUT-APLICAR-DECIMOCTAVA.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-DECIMOCTAVA · parche 0057 (vertical document_intelligence · 18ª · Q-PER-01 → 1) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = 0056-tris aplicado · run #69 VERDE · Ola 2.2 CERRADA)"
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
# anclas del vertical: el ORM del dominio NO existe aún (si existe, ya se aplicó)
[ -f club-platform-castillo_country_club/backend/src/club_mcp/db/orm/document_intelligence_orm.py ] \
  && { echo "✗ document_intelligence_orm YA existe — ¿0057 ya aplicado?"; exit 1; }
# ancla positiva: la punta ES 1abed2c (el listener before_create del 0056-tris presente)
grep -q "before_create" club-platform-castillo_country_club/backend/src/club_mcp/db/orm/rag_orm.py \
  || { echo "✗ rag_orm SIN listener before_create — la base no es 1abed2c (0056-tris no aplicado)"; exit 1; }
# ancla positiva: alembic punta 0019
[ -f club-platform-castillo_country_club/backend/alembic/versions/0019_rag_chunks.py ] \
  || { echo "✗ falta alembic 0019 — la base no es 1abed2c"; exit 1; }
echo "anclas : vertical ausente ✓ · listener 2.2 presente ✓ · alembic punta 0019 ✓ (base correcta)"

echo ""
echo "── PASO 1 · git am (vertical 0057) + push ──"
git am "$PATCH" || { git am --abort 2>/dev/null; echo "✗ am falló — abortado, nada quedó aplicado"; exit 1; }
NEW="$(git rev-parse --short HEAD)"
echo "✓ 0057 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin audit/p2c3 || { echo "✗ push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${ANCHOR}..${NEW} audit/p2c3 -> audit/p2c3 (run #70 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #70 · 5/5 VERDE: consistency 13/13 (v9.30 intacto) · pytest 966→970 · persistencia 101→105 (101+4) · ruff 1188 = baseline · mypy 721 = baseline · smoke B0"
echo "EVIDENCIA LOCAL (por qué este run va verde): sqlite real + sqlalchemy 2.x del lock — suite 4/4 + back-to-back re-runnable · contrato agente 48/48 (0 bytes tocados) · AST 19/19 idéntico (única diferencia de escritura: Optional[X] ≡ X | None) · ruff/mypy del vertical 0 deuda · E2E git am sobre 1abed2c pristine con 52/52 re-ejecutados."
NEWF="$(git rev-parse HEAD)"
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-0057/1.0"}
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
                    print("✓ CI VERDE — OLA 2.1-DECIMOCTAVA CERRADA (18 verticales · Q-PER-01 → 1 repo restante: ml_intelligence)")
                    print("   QUÉ SUBIÓ: documents + knowledge_reports a tabla (2 dicts del in-memory) · repo ORM contrato EXACTO 19/19 (pipeline RAG heredado de 2.2 · rag_service_ready sin build) · columna técnica seq = orden de inserción (ids uuid4 SIN prefijo — lección run #56 aplicada al dominio sin prefijo) · alembic 0020 up/down/up determinista")
                    print("   SIGUIENTE (perfilado post-G35 entrega 4): vertical ml_intelligence — READ-ONLY cross-domain sobre las 18 tablas migradas (SIN tabla propia) + olar prophet con 1 línea filterwarnings ANTES → Q-PER-01 CERRADO (0 in-memory)")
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
