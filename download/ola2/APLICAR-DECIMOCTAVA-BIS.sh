#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-DECIMOCTAVA-BIS.sh — parche 0057-bis · fix del run #70
# (Ola 2.1-decimoctava · root cause: get_stats() construía el RAG)
#
# Un SOLO cambio de comportamiento: get_stats() usa rag_service_ready
# (merge rag SOLO si ya fue construido — patrón W-2b de 0055). Aplicado a AMBOS repos (ORM + in-memory) + gate
# en la suite (sin 'rag' key sin build · con key con stub sembrado).
# 0 bytes en bootstrap/agentes/ORM/alembic.
#
# Anclas: 797c214 (0057 aplicado · run #70 ROJO por este bug — el
# fix se aplica SOBRE él). Poll: patrón python/urllib (veredicto
# SOLO al completar).
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0057-bis-fix-Ola2.1-decimoctava-run70-rag-lazy-get_stats.patch"
EXPECT_MD5="240cd4d7a1750a05454d3d30fbc108f4"
ANCHOR="797c214"   # punta: 0057 aplicado (run #70 ROJO — este parche lo arregla)
OUT="download/ola2/OUT-APLICAR-DECIMOCTAVA-BIS.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-DECIMOCTAVA-BIS · parche 0057-bis (fix run #70 · get_stats jamás construye el RAG) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = 0057 aplicado · run #70 rojo por get_stats → este parche lo arregla)"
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
# ancla NEGATIVA por LÍNEA EXACTA (la 797c214 ya contiene el símbolo
# rag_service_ready — property W-2b del propio 0057, líneas 6/195 — y un
# grep por nombre daría falso positivo SIEMPRE): la línea del fix solo
# existe tras aplicar el bis.
grep -q "rag_stats = self.rag_service_ready" club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/document_intelligence_repo.py \
  && { echo "✗ el fix YA está aplicado (get_stats usa rag_service_ready) — ¿0057-bis ya aplicado?"; exit 1; }
grep -q "rag_stats = self.rag.get_stats" club-platform-castillo_country_club/backend/src/club_mcp/db/orm/repositories/document_intelligence_repo.py \
  || { echo "✗ el ORM NO tiene el 'rag_stats = self.rag.get_stats' del 0057 — la base no es 797c214"; exit 1; }
# anclas positivas: la punta ES 797c214 (vertical presente)
[ -f club-platform-castillo_country_club/backend/src/club_mcp/db/orm/document_intelligence_orm.py ] \
  || { echo "✗ falta el ORM del vertical — la base no es 797c214"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0020_document_intelligence.py ] \
  || { echo "✗ falta alembic 0020 — la base no es 797c214"; exit 1; }
echo "anclas : fix ausente ✓ · bug get_stats lazy presente ✓ · vertical 0020 presente ✓ (base correcta)"

echo ""
echo "── PASO 1 · git am (fix 0057-bis) + push ──"
git am "$PATCH" || { git am --abort 2>/dev/null; echo "✗ am falló — abortado, nada quedó aplicado"; exit 1; }
NEW="$(git rev-parse --short HEAD)"
echo "✓ 0057-bis aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin audit/p2c3 || { echo "✗ push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${ANCHOR}..${NEW} audit/p2c3 -> audit/p2c3 (run #71 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado run #71 · 5/5 VERDE: consistency 13/13 (v9.30 intacto — 0 bytes en masters) · pytest 970 (0 tocados) · persistencia 124/124 (stats test ahora sin build) · ruff 1188 = baseline · mypy 721 = baseline · smoke B0"
echo "EVIDENCIA LOCAL (por qué este run va verde — lección run #70 aplicada: validada la CONDICIÓN RUNNER): PG 16 real + pgvector + HF_HUB_OFFLINE=1 + cache HF VACÍO (el runner no tiene cache ni token) — vertical 4/4 en 1.05s (antes: bge-m3 2.27GB >30s = timeout) · suite 970/970 · persistencia 124/124 · agente 48/48 · ruff 16=16 heredada · mypy 16=16 heredada · consistency 13/13 · smoke B0 VERDE · E2E git am sobre 797c214 pristine con re-validación completa."
NEWF="$(git rev-parse HEAD)"
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-0057bis/1.0"}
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
                    print("✓ CI VERDE — RUN #70 REPARADO · OLA 2.1-DECIMOCTAVA CERRADA (18 verticales · Q-PER-01 → 1 repo restante: ml_intelligence)")
                    print("   CAUSA RAÍZ (registrada): get_stats() tocaba la property lazy self.rag → build RAG → SentenceTransformer(bge-m3) → descarga REAL 2.27 GB en el runner (>30s sin cache ni token) → pytest-timeout 30s. Fix: merge rag SOLO si ya construido (rag_service_ready, patrón W-2b) en AMBOS repos.")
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
