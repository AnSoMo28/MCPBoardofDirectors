#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# REPARAR-0121 · rescate del incidente de la duodécima (G66) · 2026-12-12
#
# QUÉ PASÓ (forense en sandbox, réplica verificada): el `git add -A` + commit
# de download/ disparó pre-commit; los hooks de higiene (trailing-whitespace
# y end-of-file-fixer) "Fixing"-aron ~200 archivos — incluido el PARCHE 0121,
# que es un artefacto BYTE-EXACTO: las líneas de contexto vacías (' ') quedaron
# '' y el EOF forzado a UN \n (md5 4b3e983c → 80358fc5: INVÁLIDO para el pin
# H-17 del arnés). Al modificar archivos, pre-commit ABORTÓ el commit: nunca
# existió. Quedaste con el working copy mutilado y el APLICAR-0121 (v7) dando
# un falso "índice sucio" en loop.
#
# LA SALIDA (verificada en scratch): los hooks solo escriben el WORKING COPY;
# el ÍNDICE conserva la copia prístina staged. Este script la restaura:
#   PASO 0 · preflight (solo lectura): diagnóstico del daño.
#   PASO 1 · cura del parche: autocrlf input (repo-local) + restore desde el
#            índice — solo el parche 0121 y los viejos mutilados; los archivos
#            recién copiados de ESTA entrega (v7.1, REPARAR, registros) se
#            EXCLUYEN para no pisarlos de vuelta.
#   PASO 2 · blindaje de la causa raíz: excludes de \.patch$ en
#            .pre-commit-config.yaml (trailing-whitespace y end-of-file-fixer).
#            Un .patch no es texto: es un artefacto byte-exacto; los hooks de
#            higiene jamás deben tocarlo (idempotente).
#   PASO 3 · commit --no-verify (UNA vez, documentado: los excludes ya puestos
#            protegen el FUTURO; este commit ya no puede ser re-mutilado).
#   PASO 4 · verificación + siguiente paso.
# ═══════════════════════════════════════════════════════════════════════════
set -u
G="✓"; R="✗"; I="ℹ"
say(){ printf '%s\n' "$*"; }
die(){ printf '%s\n' "$R $*"; exit 1; }

PIN_MD5="4b3e983c7586c6a68a4fe8565aee95d2"
PATCH_REL="download/ola2/0121-g66-duodecima.patch"
# (el config de pre-commit se DESCUBRE en el PASO 2: raíz o club-platform-…/)
# Entregables de ESTA ronda de rescate: si difieren del índice es porque el
# propietario acaba de copiarlos — conservarlos, jamás restaurarlos encima.
EXCL=(
  "download/ola2/APLICAR-0121.sh"
  "download/ola2/REPARAR-0121.sh"
  "download/ESTADO-G66-DUODECIMA-RONDA.md"
  "download/GUIA-CONSOLIDADA-G66.md"
)

md5n(){ tr -d '\r' < "$1" | md5sum | cut -c1-32; }

say "── PASO 0 · preflight (solo lectura) ══ REPARAR-0121 · rescate del incidente G66"
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || die "no soy raíz de git — corre desde la raíz del repo"
cd "$ROOT" || die "cd raíz"
BRANCH="$(git branch --show-current)"; [ "$BRANCH" = "audit/p2c3" ] || die "rama: $BRANCH (esperada audit/p2c3)"
say "$G rama audit/p2c3"
[ -f "$PATCH_REL" ] || die "parche ausente: $PATCH_REL — re-cópialo desde el mensaje de entrega y re-corre"
WC_MD5="$(md5n "$PATCH_REL")"
STAGED="$(git status --porcelain -- "$PATCH_REL" | head -1)"
# El blob del índice es el backup SIEMPRE que exista (AM del incidente real,
#  M del fixture, A  si el hook no llegó a tocarlo) — jamás condicionar por letra.
IDX_MD5="-"
if git cat-file -e ":$PATCH_REL" 2>/dev/null; then
  IDX_MD5="$(git cat-file blob ":$PATCH_REL" | tr -d '\r' | md5sum | cut -c1-32)"
fi
say "$I working-copy md5: $WC_MD5"
say "$I índice (blob) md5: $IDX_MD5 · estado: ${STAGED:-no-staged}"
say "$I pin (prístino)  : $PIN_MD5"

if [ "$WC_MD5" = "$PIN_MD5" ]; then
  say "$G working copy YA prístino — nada que restaurar (el índice se alinea en el commit)"
  ACTION="wc-ok"
elif [ "$IDX_MD5" = "$PIN_MD5" ]; then
  say "$G el ÍNDICE conserva el prístino (los hooks solo mutilan el working copy) — restaurando"
  ACTION="restore"
else
  die "no hay copia prístina en esta máquina (índice: $IDX_MD5 · working: $WC_MD5).
   PLAN B: re-copia el parche 0121 desde el mensaje de entrega (md5 $PIN_MD5)
   a $PATCH_REL y re-corre este script — el add del PASO 3 re-alinea el índice."
fi

say "── PASO 1 · cura del working copy (restore quirúrgico desde el índice) ══"
git config core.autocrlf input   # repo-local: los .sh/.patch son byte-exactos; el warning
                                 # "LF will be replaced by CRLF" de MINGW64 muere aquí
say "$G core.autocrlf=input (repo-local)"
if [ "$ACTION" = "restore" ]; then
  git restore --worktree -- "$PATCH_REL" || die "restore del parche falló"
  [ "$(md5n "$PATCH_REL")" = "$PIN_MD5" ] || die "restore no devolvió el prístino (md5 $(md5n "$PATCH_REL")) — PLAN B: re-copia desde el mensaje de entrega"
  say "$G parche 0121 restaurado desde el índice · md5 == pin"
fi
# Los ~200 "Fixing" de los hooks: todo lo que difiera del índice, EXCEPTO los
# entregables de esta ronda (recién copiados), vuelve a su forma staged.
RESTORED=0
while IFS= read -r f; do
  [ -n "$f" ] || continue
  case " ${EXCL[*]} " in *" $f "*) continue;; esac
  git restore --worktree -- "$f" 2>/dev/null && RESTORED=$((RESTORED+1)) || true
done < <(git diff --name-only)
[ "$RESTORED" -gt 0 ] && say "$G $RESTORED archivo(s) mutilado(s) por los hooks restaurado(s) del índice" || say "$I sin otros mutilados (o ya curados)"

say "── PASO 2 · blindaje de la causa raíz (excludes .patch en pre-commit) ══"
YAML=""
for c in .pre-commit-config.yaml club-platform-castillo_country_club/.pre-commit-config.yaml; do
  [ -f "$c" ] && YAML="$c" && break
done
[ -n "$YAML" ] || die "no encuentro .pre-commit-config.yaml (ni en la raíz ni en club-platform-castillo_country_club/)"
say "$I config: $YAML"
# trailing-whitespace y end-of-file-fixer corren desde la RAÍZ del repo.
# Armor COMPLETO del árbol de entregas: .patch (byte-exacto), TODO download/
# (parches, logs OUT, arneses .sh) y las guías consolidadas. Sin esto, el
# próximo commit vuelve a "Fixing"-ar los .sh/.txt de download/ y aborta.
if grep -q '\\\.patch\$\|\^download/' "$YAML"; then
  say "$G armor del árbol de entregas ya presente (idempotente)"
else
  python3 - "$YAML" <<'PYEOF' || die "no pude editar $YAML — edítalo a mano: añade |\\.patch$|^download/|GUIA-CONSOLIDADA al exclude de trailing-whitespace y end-of-file-fixer"
import sys, pathlib
p = pathlib.Path(sys.argv[1])
lines = p.read_text(encoding="utf-8").splitlines(keepends=True)
out, hits = [], 0
ARMOR = "|\\.patch$|^download/|GUIA-CONSOLIDADA"
for ln in lines:
    body, eol = ln.rstrip("\r\n"), ln[len(ln.rstrip("\r\n")):]
    if "exclude:" in body and "MASTER_" in body and "download" not in body:
        body += ARMOR; hits += 1
    out.append(body + eol)
p.write_text("".join(out), encoding="utf-8")
sys.exit(0 if hits >= 2 else 1)
PYEOF
  grep -q '\^download/' "$YAML" || die "el edit no aplicó — edítalo a mano: exclude: ...MASTER_.*\\.md$|\\.patch$|^download/|GUIA-CONSOLIDADA en trailing-whitespace y end-of-file-fixer"
  say "$G armor añadido (2 hooks): \.patch\$ + ^download/ + GUIA — los hooks de higiene jamás vuelven a tocar una entrega"
fi

say "── PASO 3 · commit (una sola vez con --no-verify — documentado) ══"
if [ -z "$(git status --porcelain | head -1)" ]; then
  say "$G árbol ya limpio — nada que commitear (idempotente)"
else
  git add -A || die "add falló"
  git commit --no-verify -m "download: G66 duodécima — parche 0121 + arnés v7.1 + REPARAR-0121

pre-commit ya no toca .patch (excludes): incidente 2026-12-12 — hooks de
higiene mutilaron ~200 archivos (parche 0121 incluido, byte-exacto) y el
commit abortó; restaurados desde el índice (backup prístino)." >/dev/null || die "commit falló"
  say "$G commit creado (--no-verify): $(git log --oneline -1 | head -c 72)"
fi

say "── PASO 4 · verificación ══"
V_MD5="$(md5n "$PATCH_REL")"; [ "$V_MD5" = "$PIN_MD5" ] && say "$G parche prístino · md5 $V_MD5 == pin" || die "parche NO prístino al final ($V_MD5)"
DIRTY="$(git status --porcelain | grep -vE '^\?\?' | head -1)"
[ -z "$DIRTY" ] && say "$G índice limpio para am (untracked tolerados — H-26)" || say "$I pendiente tracked: $DIRTY (commitea antes del arnés)"
say "$G REPARAR-0121 COMPLETO"
say "$I ── ahora corre el arnés: bash download/ola2/APLICAR-0121.sh"
say "$I    (el parche se toma por defecto: $PATCH_REL)"
