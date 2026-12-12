#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-BUMP-G35.sh — bump de masters v9.29 → v9.30 (docs-only)
# G35 absorbe la Ola 2.3: vertical 0052 + errata 0053 + run #64
# VERDE 5/5 @ 774eddb (persistencia 95/95 · pytest 941 · ruff 1196 ·
# mypy 719 · R-1/R-6 entregados · Q-PER-03 CERRADO).
# Anatomía = bump G34: SOLO los 3 masters, sin re-baseline.
# Poll: patrón python/urllib del BUMP-G34 (el que reportó el run #62
# y el #64) — NUNCA grep sobre JSON de gh (lección errata 0053).
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0054-chore-G35-masters-v9.30-Ola-2.3-approvalengine-absorbida.patch"
EXPECT_MD5="8b19e68ed82fbad64e4bc5b98c9c9352"
ANCHOR="774eddb"   # punta real: errata 0053 · run #64 VERDE
OUT="download/ola2/OUT-APLICAR-BUMP-G35.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-BUMP-G35 · parche 0054 (masters v9.29 → v9.30 · docs-only) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = errata 0053 · run #64 VERDE 5/5 — el bump va encima)"
[ "$(git rev-parse HEAD)" = "$REMOTE" ] || { echo "✗ HEAD local != remoto — sync primero (git pull)"; exit 1; }
STAGED="$(git diff --cached --name-only | wc -l | tr -d ' ')"
[ "$STAGED" = "0" ] || { echo "✗ hay $STAGED archivo(s) STAGED — git am exige índice vacío: git restore --staged . (o commit) y reintentar"; exit 1; }
PATCH_FILES="$(git apply --numstat "$PATCH" | awk '{print $NF}' | sort -u)"
DIRTY="$(git status --porcelain | awk '{print $NF}' | sort -u)"
CLASH="$(comm -12 <(printf '%s\n' "$DIRTY") <(printf '%s\n' "$PATCH_FILES") | tr '\n' ' ')"
[ -z "$CLASH" ] || { echo "✗ colisión preflight: archivo(s) SUCIO(S) que el parche también toca — commiteá o stash esos primero: $CLASH"; exit 1; }
DIRTY_N="$(printf '%s\n' "$DIRTY" | grep -c . || true)"
echo "local  : en punta ✓ · índice vacío ✓ · sin colisión ✓ ($DIRTY_N sucio(s) FUERA del parche — download/, worklog.md: no afectan git am)"
[ -f "$PATCH" ] || { echo "✗ falta $PATCH"; exit 1; }
GOT_MD5="$(md5sum "$PATCH" | cut -d' ' -f1)"
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza: $GOT_MD5 (esperado $EXPECT_MD5)"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"
# anclas: los masters aún v9.29 (bump pendiente) · el vertical REAL en el árbol
grep -q "Version: 9.29" club-platform-castillo_country_club/MASTER_BASE.md \
  || { echo "✗ masters NO están en v9.29 (¿bump ya aplicado?)"; exit 1; }
grep -q "Version: 9.30" club-platform-castillo_country_club/MASTER_BASE.md \
  && { echo "✗ masters ya en v9.30 — ¿0054 ya aplicado?"; exit 1; }
grep -q "store: ApprovalStoreProtocol | None = None" club-platform-castillo_country_club/backend/src/club_mcp/hitl/approval_engine.py \
  || { echo "✗ ctor store=None OPT-IN del vertical AUSENTE (¿base sin el 0052?)"; exit 1; }
[ -f club-platform-castillo_country_club/backend/alembic/versions/0018_approvalengine.py ] \
  || { echo "✗ alembic 0018_approvalengine ausente (¿base sin el 0052?)"; exit 1; }
grep -q "approval_engine \[Ola 2.3 — approvals" .github/workflows/ci.yml \
  || { echo "✗ ci.yml sin el fix de la errata 0053 (¿base sin el 774eddb?)"; exit 1; }
echo "anclas : masters v9.29 (bump pendiente) ✓ · vertical 0052 + errata 0053 en árbol ✓"

echo ""
echo "── PASO 1 · git am (bump docs-only) + push ──"
git am "$PATCH" || { git am --abort 2>/dev/null; echo "✗ am falló — abortado, nada quedó aplicado"; exit 1; }
NEW="$(git rev-parse --short HEAD)"
echo "✓ 0054 aplicado @ ${NEW} · autor $(git log -1 --format='%an <%ae>' HEAD)"
git push origin audit/p2c3 || { echo "✗ push falló — commit local intacto, reintentá el push"; exit 1; }
echo "✓ push ${ANCHOR}..${NEW} audit/p2c3 -> audit/p2c3 (run #65 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #65 · 5/5 jobs VERDE (docs-only — cifras = las del run #64): consistency 13/13 con v9.30 (BASE=CP=CL) · pytest 941 · persistencia 95/95 · ruff 1196 ≤ 1282 · mypy 719 ≤ 723 · smoke B0"
NEWF="$(git rev-parse HEAD)"
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-g35/1.0"}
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
                    print("✓ CI VERDE — BUMP G35 CERRADO: masters v9.30 · Ola 2.3 absorbida · G35 GENERACIÓN COMPLETA (Q-PER-03 CERRADO · persistencia 95/95 · pytest 941 · ruff 1196 · mypy 719 · R-1/R-6 entregados · ADR-0007)")
                    print("   EN P1 QUEDAN SOLO LAS DOS OLAS DEDICADAS: doc_intelligence (requiere 2.2 Chroma→pgvector) · ml_intelligence (numpy/sklearn/prophet — olar la dependencia ANTES)")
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
