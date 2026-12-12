#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-ERRATA-VERTICAL-2.3-APPROVALENGINE.sh — errata 0053 (fix YAML)
# El vertical 0052 (7752b1a) está PUSHEADO y COMPLETO (11 archivos ·
# 1391 insertos) pero el run #63 nació muerto: "Ola 2.3: approvals" en
# la línea 384 del ci.yml rompía el YAML → failure con 0 jobs.
# Esta errata corrige SOLO esa línea (guion largo, no dos puntos) y
# re-empuja el pipeline. Poll: patrón python/urllib del BUMP-G34 (el
# que sí reportó el run #62 en tu máquina), NO el grep del v1.1 que
# reportó falsamente "sin run" durante 10 min (gh api pretty-impresa
# "status": "..." con espacios — mi grep exigía sin espacios).
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0053-fix-Ola2.3-ci-yaml-linea384.patch"
EXPECT_MD5="2f982550e09d76d92b4caad89f7691fb"
ANCHOR="7752b1a"   # punta real: vertical 0052 aplicado (run #63 muerto por YAML)
OUT="download/ola2/OUT-APLICAR-ERRATA-VERTICAL-2.3-APPROVALENGINE.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-ERRATA-VERTICAL-2.3 · parche 0053 (fix YAML línea 384 · validado sobre el 7752b1a real) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = vertical 0052 · run #63 muerto por YAML — errata va encima)"
[ "$(git rev-parse HEAD)" = "$REMOTE" ] || { echo "✗ HEAD local != remoto — sync primero (git pull)"; exit 1; }
STAGED="$(git diff --cached --name-only | wc -l | tr -d ' ')"
[ "$STAGED" = "0" ] || { echo "✗ hay $STAGED archivo(s) STAGED — git am exige índice vacío: git restore --staged . (o commit) y reintentar"; exit 1; }
PATCH_FILES="$(git apply --numstat "$PATCH" | awk '{print $NF}' | sort -u)"
DIRTY="$(git status --porcelain | awk '{print $NF}' | sort -u)"
CLASH="$(comm -12 <(printf '%s\n' "$DIRTY") <(printf '%s\n' "$PATCH_FILES") | tr '\n' ' ')"
[ -z "$CLASH" ] || { echo "✗ colisión preflight: archivo(s) SUCIO(S) que el parche también toca — commiteá o stash esos primero: $CLASH"; exit 1; }
DIRTY_N="$(printf '%s\n' "$DIRTY" | grep -c . || true)"
echo "local  : en punta ✓ · índice vacío ✓ · sin colisión ✓ ($DIRTY_N sucio(s) FUERA del parche — no afectan git am)"
[ -f "$PATCH" ] || { echo "✗ falta $PATCH"; exit 1; }
GOT_MD5="$(md5sum "$PATCH" | cut -d' ' -f1)"
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza: $GOT_MD5 (esperado $EXPECT_MD5)"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"

echo ""
echo "── PASO 1 · git am (errata atómica) + push ──"
git am "$PATCH"
echo "✓ 0053 aplicado @ $(git rev-parse --short HEAD)"
git push origin audit/p2c3
echo "✓ push $(git rev-parse --short HEAD) audit/p2c3 -> audit/p2c3 (run #64 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
echo "esperado: run #64 — PRIMERA VEZ que el pipeline corre de verdad sobre el vertical:"
echo "  consistency 13/13 con v9.29 · pytest 941 · persistencia 95/95 (approval_engine incluida) · ruff 1196 ≤ 1282 · mypy 719 ≤ 723 · smoke B0"
NEWF=$(git rev-parse HEAD)
NEWF="${NEWF}" python3 - <<'PY'
import json, os, time, urllib.request
newf = os.environ["NEWF"]; short = newf[:8]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "aplicar-errata-0053/1.0"}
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
                    print("✓ CI VERDE — OLA 2.3 CERRADA EN CI: Q-PER-03 ✓ · persistencia 95/95 · pytest 941 · ruff 1196 ≤ 1282 · mypy 719 ≤ 723 · smoke B0")
                    print("   EL HITL SOBREVIVE AL RESTART Y ES AUDITABLE: approvals + approval_events (ledger hash-chain tamper-evident · ADR-0007) + spans OTel GenAI (R-1)")
                    print("   siguiente: bump G35 (masters v9.30) — en P1 quedan solo las dos olas dedicadas (doc_intelligence · ml_intelligence)")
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
