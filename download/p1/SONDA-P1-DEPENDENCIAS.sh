#!/usr/bin/env bash
# ============================================================================
#  SONDA P1 — PRE-FLIGHT DE DEPENDENCIAS · SOLO LECTURA
#  A) doc_intelligence — requiere Ola 2.2 (Chroma->pgvector) EN el arbol
#  B) ml_intelligence  — requiere numpy/sklearn/prophet (olar ANTES)
#  NO aplica parches · NO hace push · NO escribe archivos del arbol.
# ============================================================================
set -u

G() { grep -rn "$@" . 2>/dev/null; }
EX_MD="--include=*.md --exclude=worklog.md --exclude-dir=download --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=.venv"
EX_PY="--include=*.py --exclude-dir=download --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=.venv"

echo "============================================================"
echo " SONDA P1 · $(date -u +%Y-%m-%dT%H:%M:%SZ) · SOLO LECTURA"
echo "============================================================"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "ERROR: ejecutar desde la raiz del repositorio MCPBoardofDirectors."
  exit 1
fi

echo ""
echo "=== [0] ESTADO GIT ==="
echo "rama:   $(git rev-parse --abbrev-ref HEAD)"
echo "HEAD:   $(git rev-parse HEAD)"
echo "remoto: $(git remote get-url origin)"
echo "--- ultimos 6 commits ---"
git log --oneline -6
echo "--- archivos sucios (primeros 30) ---"
git status --short | head -30

echo ""
echo "=== [1] ANCLA MASTERS v9.30 ==="
out=$(G -E $EX_MD '9\.30' | head -12)
[ -n "$out" ] && echo "$out" || echo "(sin coincidencias de 9.30 fuera de download/)"

echo ""
echo "=== [2] OLA 2.2 · Chroma->pgvector ==="
echo "--- marcas en docs (*.md) ---"
out=$(G -iE $EX_MD 'ola[ _-]?2\.2|chroma|pgvector' | head -20)
[ -n "$out" ] && echo "$out" || echo "(sin marcas en docs)"
echo "--- marcas en codigo (*.py) ---"
out=$(G -iE $EX_PY 'chroma|pgvector' | head -20)
[ -n "$out" ] && echo "$out" || echo "(sin marcas en codigo)"
echo "--- stubs ML en codigo (*.py) ---"
out=$(G -iE $EX_PY 'numpy|sklearn|scikit|prophet' | head -12)
[ -n "$out" ] && echo "$out" || echo "(sin stubs ML en codigo)"

echo ""
echo "=== [3] DEPS ML · DECLARADAS ==="
for f in pyproject.toml requirements.txt requirements-dev.txt setup.py setup.cfg Pipfile; do
  if [ -f "$f" ]; then
    echo "--- $f ---"
    out=$(grep -nE 'numpy|scikit|sklearn|prophet|pandas|scipy' "$f" | head -12)
    [ -n "$out" ] && echo "$out" || echo "(sin deps ML)"
  fi
done

echo ""
echo "=== [4] DEPS ML · ENTORNO LOCAL ==="
PY=python3
command -v python3 >/dev/null 2>&1 || PY=python
echo "interprete: $($PY --version 2>&1)"
for m in numpy sklearn prophet scipy; do
  v=$($PY -c "import $m; print($m.__version__)" 2>&1 | tail -1)
  echo "$m -> $v"
done

echo ""
echo "=== [5] CI · INSTALACION DE DEPS ==="
out=$(grep -nE 'pip install|poetry|uv sync|requirements|pyproject' .github/workflows/*.yml 2>/dev/null | head -20)
[ -n "$out" ] && echo "$out" || echo "(workflows no encontrados)"

echo ""
echo "=== [6] CI · ULTIMOS RUNS (audit/p2c3) ==="
if command -v gh >/dev/null 2>&1; then
  gh run list --branch audit/p2c3 --limit 3 2>&1 || echo "(gh fallo)"
else
  echo "gh CLI no disponible — omitido"
fi

echo ""
echo "=== [7] VEREDICTO PROVISIONAL (heuristico) ==="
N_PGV_PY=$(G -lE $EX_PY 'pgvector' | wc -l)
N_CHR_PY=$(G -lE $EX_PY 'chroma' | wc -l)
N_22_MD=$(G -lE $EX_MD 'pgvector|ola[ _-]?2\.2' | wc -l)
echo "archivos .py con pgvector          : $N_PGV_PY"
echo "archivos .py con chroma            : $N_CHR_PY"
echo "archivos .md con pgvector/Ola 2.2  : $N_22_MD"

if [ "$N_PGV_PY" -ge 2 ] && [ "$N_CHR_PY" -eq 0 ]; then
  echo ">> Ola 2.2 (Chroma->pgvector): APARENTA COMPLETA -> doc_intelligence VIABLE"
elif [ "$N_PGV_PY" -eq 0 ]; then
  echo ">> Ola 2.2 (Chroma->pgvector): SIN RASTRO EN CODIGO -> doc_intelligence BLOQUEADA"
else
  echo ">> Ola 2.2 (Chroma->pgvector): PARCIAL/AMBIGUA — el orquestador decidira con el OUT"
fi

DEPS_OK=0
for m in numpy sklearn prophet; do
  "$PY" -c "import $m" >/dev/null 2>&1 && DEPS_OK=$((DEPS_OK+1)) || true
done
echo "deps ML importables localmente: $DEPS_OK/3 (numpy, sklearn, prophet)"
if [ "$DEPS_OK" -eq 3 ]; then
  echo ">> ml_intelligence: deps PRESENTES en local — revisar declaracion en pyproject/CI"
else
  echo ">> ml_intelligence: deps INCOMPLETAS en local ($DEPS_OK/3) — declararlas antes de aterrizar"
fi

echo ""
echo "============================================================"
echo " SONDA COMPLETA · NADA FUE MODIFICADO (solo lecturas)"
echo " Pegar el OUT COMPLETO al orquestador."
echo "============================================================"
