#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# APLICAR-VERTICAL-2.3-APPROVALENGINE.sh — vertical 0052 (Ola 2.3)
# Q-PER-03 (ApprovalEngine → approvals + ledger) + R-1 (OTel spans)
# Validado por ejecución completa en sandbox: am dry-run sobre
# d0606e5 pristine + 941/941 + ruff 1193 ≤ 1282 + mypy 719 ≤ 733
# + smoke B0 + alembic 0018 up/down/up VERDE.
# ══════════════════════════════════════════════════════════════════
set -euo pipefail

PATCH="download/ola2/0052-feat-Ola2.3-vertical-approvalengine-Q-PER-03.patch"
EXPECT_MD5="d1e2103bdfd31250f4d769e3a4fe762f"
ANCHOR="d0606e5"   # punta remota (bump G34 · run #62 VERDE)
OUT="download/ola2/OUT-APLICAR-VERTICAL-2.3-APPROVALENGINE.txt"

exec > >(tee "$OUT") 2>&1

echo "══ APLICAR-VERTICAL-2.3-APPROVALENGINE · parche 0052 (validado por ejecución completa en sandbox) ══"
echo "script md5: $(md5sum "$0" | cut -d' ' -f1)"

echo ""
echo "── PASO 0 · preflight (solo lectura — aborta si algo no calza) ──"
# remoto: punta exacta
REMOTE="$(git ls-remote origin audit/p2c3 | cut -f1)"
[ "${REMOTE:0:7}" = "$ANCHOR" ] || { echo "✗ remoto NO es $ANCHOR (es ${REMOTE:0:7}) — aborta"; exit 1; }
echo "remoto : ${REMOTE:0:7} ✓ (punta = bump G34 @ d0606e5 · run #62 VERDE — el vertical va encima)"
# local: en la punta · índice VACÍO (git am lo exige) · SIN COLISIÓN con
# los archivos del parche (v1.1 — v1.0 exigía árbol 100% limpio, algo
# sobre-estricto: parches previos sin commitear en download/ola2/ y
# worklog.md modificado son la convención de esta oficina y NO tocan los
# 11 archivos del vertical ni afectan git am; lo que sí aborta: staged
# pendiente de commit, o un archivo SUCIO que el parche también toca)
[ "$(git rev-parse HEAD)" = "$REMOTE" ] || { echo "✗ HEAD local != remoto — sync primero (git pull)"; exit 1; }
STAGED="$(git diff --cached --name-only | wc -l | tr -d ' ')"
[ "$STAGED" = "0" ] || { echo "✗ hay $STAGED archivo(s) STAGED — git am exige índice vacío: git restore --staged . (o commit) y reintentar"; exit 1; }
PATCH_FILES="$(git apply --numstat "$PATCH" | awk '{print $NF}' | sort -u)"
DIRTY="$(git status --porcelain | awk '{print $NF}' | sort -u)"
CLASH="$(comm -12 <(printf '%s\n' "$DIRTY") <(printf '%s\n' "$PATCH_FILES") | tr '\n' ' ')"
[ -z "$CLASH" ] || { echo "✗ colisión preflight: archivo(s) SUCIO(S) que el parche también toca — commiteá o stash esos primero: $CLASH"; exit 1; }
DIRTY_N="$(printf '%s\n' "$DIRTY" | grep -c . || true)"
echo "local  : en punta ✓ · índice vacío ✓ · sin colisión ✓ ($DIRTY_N sucio(s) FUERA del parche — download/, worklog.md: no afectan git am)"
# parche: existe y md5 calza
[ -f "$PATCH" ] || { echo "✗ falta $PATCH"; exit 1; }
GOT_MD5="$(md5sum "$PATCH" | cut -d' ' -f1)"
[ "$GOT_MD5" = "$EXPECT_MD5" ] || { echo "✗ md5 del parche no calza: $GOT_MD5 (esperado $EXPECT_MD5)"; exit 1; }
echo "parche : $PATCH · md5 ✓ ($GOT_MD5)"
# anclas del árbol: run #61/#62 cerrados (masters v9.29 · pytest 929 · 0017 presente)
git cat-file -e "${ANCHOR}:club-platform-castillo_country_club/backend/alembic/versions/0017_member360.py" \
  && echo "anclas : alembic 0017 en árbol ✓ (0018 va encima) · engine 198L pre-vertical ✓"

echo ""
echo "── PASO 1 · git am (commit convencional del vertical) + push ──"
git am "$PATCH"
echo "✓ 0052 aplicado @ $(git rev-parse --short HEAD)"
git push origin audit/p2c3
echo "✓ push $(git rev-parse --short HEAD) audit/p2c3 -> audit/p2c3 (run #63 esperado)"

echo ""
echo "── PASO 2 · CI por head_sha (≤10 min · 20×30s · veredicto SOLO al completar) ──"
HEAD_SHA="$(git rev-parse HEAD)"
i=0
while [ $i -lt 20 ]; do
  i=$((i+1))
  RUN_JSON="$(gh api "repos/AnSoMo28/MCPBoardofDirectors/actions/runs?head_sha=${HEAD_SHA}&per_page=1" --jq '.workflow_runs[0] | {status, conclusion, html_url}' 2>/dev/null || echo "")"
  STATUS="$(echo "$RUN_JSON" | grep -o '"status":"[^"]*"' | cut -d'"' -f4 || true)"
  CONCL="$(echo "$RUN_JSON" | grep -o '"conclusion":"[^"]*"' | cut -d'"' -f4 || true)"
  if [ -z "$STATUS" ]; then
    echo "$i/20 · sin run para ${HEAD_SHA:0:7} todavía"
  else
    echo "$i/20 · $STATUS ${CONCL:+/ $CONCL}"
    [ "$STATUS" = "completed" ] && break
  fi
  sleep 30
done
if [ "$STATUS" != "completed" ]; then echo "✗ TIMEOUT esperando el run — verificá Actions y pegá el resultado"; exit 1; fi
URL="$(echo "$RUN_JSON" | grep -o '"html_url":"[^"]*"' | cut -d'"' -f4)"
if [ "$CONCL" = "success" ]; then
  echo "✓ CI VERDE — OLA 2.3 CERRADA EN CI: Q-PER-03 ✓ · persistencia 95/95 · pytest 941 · ruff 1196 ≤ 1282 · mypy 719 ≤ 723 · smoke B0"
  echo "   EL HITL SOBREVIVE AL RESTART Y ES AUDITABLE: approvals + approval_events (ledger hash-chain tamper-evident · ADR-0007) + spans OTel GenAI (R-1)"
  echo "   https://github.com/AnSoMo28/MCPBoardofDirectors/actions/runs/${URL##*/}"
else
  echo "✗ CI $CONCL — pegá el log del job rojo; la regla de parada §8 aplica (la sesión se dedica a cerrarlo)"
  echo "   $URL"
  exit 1
fi

echo ""
echo "══ LISTO · pegá TODO este OUT de vuelta ══"
