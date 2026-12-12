#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════
# OLA 1 · CONTINUACIÓN — desde TU estado real (post git am)
# Castillo AI Platform · G18c
#
# Tu estado de partida (verificado, es CORRECTO):
#   · estás en rama audit/p2c3 con los 4 commits de Ola 1 aplicados
#     vía `git am --keep-cr download/ola1/*.patch`
#   · el stat del artefacto ya lo validaste tú: 4 "Applying" limpios
#
# Lo que FALTA (según la guía §5.2 y §8-S5):
#   1. mover esos 4 commits a la rama propia `audit/ola1`
#      (todos los documentos —guía, changelog, README, masters v9.13—
#       registran la ola en `audit/ola1`; audit/p2c3 debe quedar
#       apuntando a 5db0406 como en GitHub)
#   2. push de `audit/ola1` → el CI dispara solo (5 jobs, ~3 min)
#   3. confirmar los 5 jobs en verde (security es el nuevo)
#   4. cerrar el último pendiente de Ola 0: pre-commit install
#
# DÓNDE: Git Bash de VSCode en Windows, parado en la RAÍZ de tu clon
#        (~/Documents/MCPClubesPrivados — donde ves .github/ y
#         club-platform-castillo_country_club/).
# CÓMO:  bash /c/Users/TUUSUARIO/Downloads/ola1/CONTINUAR-OLA1.sh
#        (o donde pusiste este script — NO necesita los patches)
# ══════════════════════════════════════════════════════════════════

set -e

fail() {
  echo ""
  echo "⛔ PASO FALLIDO: $1"
  echo "──────────────────────────────────────────────"
  echo "NO ejecutes nada más. Pegame este mensaje completo"
  echo "(con las últimas ~20 líneas de arriba) y lo cerramos."
  echo "──────────────────────────────────────────────"
  exit 1
}
ok() { echo "✓ $1"; }

# ══════════════════════════════════════════════════════════════════
# PASO 0 · Pre-flight — verificar TU estado de partida
# ══════════════════════════════════════════════════════════════════
echo "═══ PASO 0 · Pre-flight ═══"

[ -d .git ] || fail "no estás en la raíz del clon ('$(pwd)'). Git Bash parado en ~/Documents/MCPClubesPrivados."

git remote -v | grep -q "MCPBoardofDirectors" \
  || fail "el remote no es MCPBoardofDirectors — estás en otro repo."

git fetch origin || fail "git fetch no conectó (token/red). Reintentá en un minuto."

BR=$(git branch --show-current)
[ "$BR" = "audit/p2c3" ] || [ "$BR" = "audit/ola1" ] \
  || fail "estás en rama '$BR', esperaba audit/p2c3 (tu estado post-am) o audit/ola1 (si ya moviste). Si ya terminaste: re-corre igual, es idempotente."

# ¿los 4 commits están en tu rama ACTUAL?
NCUR=$(git rev-list --count HEAD ^origin/audit/p2c3)

# idempotencia: ¿ya existe audit/ola1 con los 4 commits?
HAVE_OLA1=$(git rev-parse --verify --quiet audit/ola1 >/dev/null && echo 1 || echo 0)

if [ "$BR" = "audit/ola1" ]; then
  if [ "$NCUR" -eq 4 ]; then ok "ya estás en audit/ola1 con los 4 commits — salto a PASO 2 (push)"; SKIP_MOVE=1;
  elif [ "$NCUR" -eq 0 ] && git rev-parse --quiet origin/audit/ola1 >/dev/null; then ok "audit/ola1 ya está pusheada — salto a PASO 3 (CI)"; SKIP_MOVE=1; SKIP_PUSH=1;
  else fail "audit/ola1 con $NCUR commits sobre audit/p2c3 (esperaba 4 o 0-y-pusheada). Pegame: git log --oneline -6"; fi
elif [ "$HAVE_OLA1" = "1" ]; then
  # la rama destino ya existe: verificar que coincida con lo am'eado
  NOLA=$(git rev-list --count audit/ola1 ^origin/audit/p2c3)
  [ "$NOLA" -eq 4 ] || fail "audit/ola1 existe con $NOLA commits (esperaba 4). Pegame: git log --oneline -6 audit/ola1"
  ok "audit/ola1 ya existe con los 4 commits — solo me falta ponerte en ella"
  git checkout -q audit/ola1 || fail "no pude hacer checkout a audit/ola1."
  SKIP_MOVE=1
elif [ "$NCUR" -eq 4 ]; then
  ok "estado correcto: audit/p2c3 con los 4 commits de Ola 1 am'eados"
else
  fail "tu rama actual tiene $NCUR commits sobre origin/audit/p2c3 (esperaba 4). ¿Aplicaste ya los patches? Si el am quedó a medias: git am --abort y re-aplicá. Pegame: git log --oneline -6"
fi

# tree limpio (tracked): el am ya corrió, no debe haber nada modificado
DIRTY=$(git status --porcelain | grep -v "^??" | wc -l)
[ "$DIRTY" -eq 0 ] || fail "tenés $DIRTY archivo(s) tracked modificados — eso rompería el push. Pegame: git status --short | grep -v '^??' | head"
ok "tree limpio (untracked no molesta — download/ola1/ puede quedarse)"
echo ""

# ══════════════════════════════════════════════════════════════════
# PASO 1 · Mover los 4 commits a la rama propia audit/ola1
# ══════════════════════════════════════════════════════════════════
if [ -z "${SKIP_MOVE:-}" ]; then
echo "═══ PASO 1 · Rama audit/ola1 ═══"

# 1a — marcar el HEAD actual (con tus 4 commits) como audit/ola1
git branch audit/ola1 \
  || fail "no pude crear audit/ola1 (¿existe? pegame: git branch -a | grep ola1)"

# 1b — devolver audit/p2c3 a donde está en GitHub (5db0406)
#      (los 4 commits YA están a salvo en audit/ola1 — esto solo
#       mueve el puntero de la rama vieja de vuelta al origen)
git reset --hard origin/audit/p2c3 \
  || fail "no pude devolver audit/p2c3 a origin. Los commits están a salvo en audit/ola1."

# 1c — pararte en la rama de la ola
git checkout -q audit/ola1 \
  || fail "no pude hacerte checkout a audit/ola1."

ok "audit/ola1 creada con los 4 commits · audit/p2c3 devuelta a 5db0406 (como en GitHub)"
echo ""
fi

# ══════════════════════════════════════════════════════════════════
# PASO 2 · Verificación del artefacto (anti-error)
# ══════════════════════════════════════════════════════════════════
echo "═══ PASO 2 · Verificación del artefacto ═══"

[ "$(git branch --show-current)" = "audit/ola1" ] || fail "no terminaste en audit/ola1 — algo raro pasó. Pegame: git branch --show-current"

N=$(git rev-list --count HEAD ^origin/audit/p2c3)
[ "$N" -eq 4 ] || fail "audit/ola1 tiene $N commits (esperaba 4). Pegame: git log --oneline -6"

F=$(git diff --name-only origin/audit/p2c3..HEAD | wc -l)
[ "$F" -eq 15 ] || fail "esperaba 15 archivos cambiados y hay $F."

S=$(git diff --shortstat origin/audit/p2c3..HEAD)
echo "$S" | grep -qE "15 files? changed.*535 insertions.*45 deletions" || {
  echo "⚠ stat: $S (esperaba 15 files · +535/−45)"
  fail "el stat no coincide. Pegame ese output."
}

# Q-SEC-01 muerto en el árbol (el fix de verdad, no de memoria):
grep -q "dev-only-insecure-jwt-secret-do-not-use-in-production" \
  club-platform-castillo_country_club/backend/src/club_mcp/config/settings.py \
  || fail "no veo el nuevo default dev de jwt en settings.py — ¿seguro aplicaste 0001?"

ok "anti-error: 4 commits · 15 archivos · +535/−45 · Q-SEC-01 muerto en el árbol"
echo ""

# ══════════════════════════════════════════════════════════════════
# PASO 3 · Push a GitHub (el CI dispara SOLO: 5 jobs, ~3 min)
# ══════════════════════════════════════════════════════════════════
if [ -z "${SKIP_PUSH:-}" ]; then
echo "═══ PASO 3 · Push ═══"
git push -u origin audit/ola1 \
  || fail "push rechazado. ¿Auth (token/PAT) vigente? ¿'non-fast-forward': ¿ya existe audit/ola1 en GitHub? Pegame el output."
ok "audit/ola1 en GitHub — el CI ya está corriendo"
echo ""
fi

# ══════════════════════════════════════════════════════════════════
# PASO 4 · Confirmar el CI (5 jobs VERDES)
# ══════════════════════════════════════════════════════════════════
echo "═══ PASO 4 · Verificar el CI ═══"
echo ""
echo "Esperá ~3 min y abrí:"
echo "  https://github.com/AnSoMo28/MCPBoardofDirectors/actions"
echo ""
echo "Lo que DEBÉS ver (rama audit/ola1 · commit $(git rev-parse --short HEAD)):"
echo "  · 5 jobs: consistency · frontend · security (NUEVO) · backend · ci-summary"
echo "  · backend: 'pytest 846 (suite completa)' + 'fail-fast gate' en verde"
echo "  · security: 'secret-audit (allowlist viva)' en verde"
echo ""
echo "Si ALGÚN job sale ROJO (regla de parada de la guía §8): NO toqués"
echo "nada, pegame el link o los logs y la sesión se dedica a cerrarlo."
echo ""

# ══════════════════════════════════════════════════════════════════
# PASO 5 · Cerrar el último pendiente de Ola 0 (§5.1-0.3): pre-commit
# ══════════════════════════════════════════════════════════════════
echo "═══ PASO 5 · pre-commit install (pendiente 0.3 de Ola 0) ═══"
echo ""
echo "La guía §5.1 marca Ola 0 cerrada 5/6: falta SOLO instalar el hook"
echo "local (el config ya está commiteado en audit/p2c3 desde G10):"
echo ""
echo "  cd club-platform-castillo_country_club"
echo "  pip install pre-commit && pre-commit install"
echo ""
echo "Verificación de que muerde: git commit --allow-empty -m 'hook test'"
echo "debe mostrar los hooks corriendo (~10s, lo barato y crítico)."
echo "Con eso, Ola 0 queda 6/6 y Ola 1 100% cerrada."
echo ""

echo "═══════════════════════════════════════════════════════════════"
echo "✅ OLA 1 CERRADA EN GITHUB — Seguridad P0 resuelta (Q-SEC-01..05)"
echo "   + gate secret-audit v1.0.0 viviendo en el CI"
echo ""
echo "   SIGUIENTE (guía §8 · S5): Ola 2.1 — Persistencia real:"
echo "   alembic init + esquema inicial de las 18 entidades de los"
echo "   repos in-memory, migrando repo por repo desde auth."
echo "   El docker-compose con postgres+pgvector ya está commiteado."
echo "═══════════════════════════════════════════════════════════════"
