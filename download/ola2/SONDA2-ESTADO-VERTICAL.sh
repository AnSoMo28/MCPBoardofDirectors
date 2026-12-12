#!/usr/bin/env bash
# ============================================================================
#  SONDA 2 — ESTADO VERTICAL doc_intelligence + DECLARACION DE DEPS (ml)
#  Cierra los 2 huecos de la sonda 1:
#   H1) pyproject/uv.lock viven en backend/ (la sonda 1 los busco en la raiz)
#   H2) ChromaVectorStore: ?fachada pgvector o chromadb activo? (a nivel archivo)
#  SOLO LECTURA · NO aplica parches · NO push · NO escribe en el arbol.
# ============================================================================
set -u

B=club-platform-castillo_country_club
G() { grep -n "$@" 2>/dev/null; }
cnt() { local x; x=$(grep -c "$@" 2>/dev/null) || true; echo "${x:-0}"; }

echo "============================================================"
echo " SONDA 2 · $(date -u +%Y-%m-%dT%H:%M:%SZ) · SOLO LECTURA"
echo "============================================================"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "ERROR: ejecutar desde la raiz del repositorio."; exit 1
fi
if [ ! -d "$B/backend" ]; then
  echo "ERROR: no se encuentra $B/backend."; exit 1
fi

echo ""
echo "=== [0] GIT (deriva) ==="
echo "rama: $(git rev-parse --abbrev-ref HEAD) · HEAD: $(git rev-parse --short HEAD)"
echo "deriva vs a9f8ed8: $([ "$(git rev-parse --short HEAD)" = "a9f8ed8" ] && echo NO || echo SI)"
echo "sucios: $(git status --short | wc -l) entradas (esperado: untracked download/)"
git log --oneline -2

echo ""
echo "=== [1] MASTERS · HOJA DE RUTA P1 (texto exacto) ==="
echo "--- MASTER_CHECKLIST.md 40-56 ---";   sed -n '40,56p'   "$B/MASTER_CHECKLIST.md"
echo "--- MASTER_CHECKPOINT.md 250-272 ---"; sed -n '250,272p' "$B/MASTER_CHECKPOINT.md"
echo "--- MASTER_BASE.md 58-70 (Ola 2.2 cerrada) ---"; sed -n '58,70p' "$B/MASTER_BASE.md"
echo "--- MASTER_BASE.md · menciones doc/ml ---"
G -E 'doc_intelligence|ml_intelligence' "$B/MASTER_BASE.md" | head -12

echo ""
echo "=== [2] VECTORSTORE · ¿fachada pgvector o chromadb? ==="
VS="$B/backend/src/club_mcp/rag/vectorstore.py"
if [ -f "$VS" ]; then
  echo "lineas: $(wc -l < "$VS") · import chromadb: $(cnt 'import chromadb' "$VS") · evidencia pgvector/<=>: $(cnt -iE 'pgvector|<=>' "$VS")"
  echo "--- imports / clases / evidencia ---"
  G -E '^(import|from) |^class |pgvector|chromadb|asyncpg|<=>|halfvec|CREATE EXTENSION|embedding' "$VS" | head -45
else
  echo "NO EXISTE $VS — listar rag/:"; ls -1 "$B/backend/src/club_mcp/rag/" 2>/dev/null | head -12
fi

echo ""
echo "=== [3] DOC_INTEL REPO · contrato + tablas ==="
R="$B/backend/src/club_mcp/db/repositories/document_intelligence_repo.py"
echo "lineas: $(wc -l < "$R")"
G -E '^(from|import) |^class |^    (async )?def ' "$R" | head -45
echo "--- toques chroma/vectorstore en el repo ---"
G -iE 'chroma|vectorstore' "$R" | head -12
echo "--- __tablename__ (todas las tablas del dominio) ---"
grep -rnE '__tablename__' "$B/backend/src/club_mcp/db" 2>/dev/null | head -25

echo ""
echo "=== [4] ROUTES documents.py · superficie ==="
D="$B/backend/src/club_mcp/api/routes/documents.py"
echo "lineas: $(wc -l < "$D")"
G -E '^(from|import) |@router|^(async )?def ' "$D" | head -30

echo ""
echo "=== [5] AGENT document_intelligence · superficie + bloque Chroma ==="
A="$B/backend/src/club_mcp/agents/document_intelligence_agent.py"
echo "lineas: $(wc -l < "$A")"
G -E '^(from|import) |^class |^    (async )?def ' "$A" | head -40
echo "--- bloque ChromaDB metadata (465-490) ---"
sed -n '465,490p' "$A"

echo ""
echo "=== [6] ALEMBIC · cadena ==="
ls -1 "$B/backend" | head -20
VD=""
for c in "$B/backend/alembic/versions" "$B/backend/migrations/versions"; do
  [ -d "$c" ] && VD="$c" && break
done
if [ -n "$VD" ]; then
  echo "--- versiones ($VD) ---"; ls -1 "$VD" | head -25
  echo "--- pares revision/down_revision (ultimos 6) ---"
  for f in $(ls -1 "$VD"/*.py | tail -6); do
    echo "-- $(basename "$f")"; grep -E '^(revision|down_revision)' "$f"
  done
else
  echo "NO ENCONTRADO directorio de versiones alembic"
fi

echo ""
echo "=== [7] DEPS DECLARADAS (backend/pyproject.toml + uv.lock) ==="
ls -la "$B/backend/pyproject.toml" "$B/backend/uv.lock" 2>/dev/null || echo "(falta pyproject y/o uv.lock en backend/)"
if [ -f "$B/backend/pyproject.toml" ]; then
  echo "--- pyproject · deps relevantes ---"
  G -E 'numpy|scikit|sklearn|prophet|pandas|scipy|chromadb|pgvector|asyncpg|ollama|dependencies|optional' "$B/backend/pyproject.toml" | head -25
fi
if [ -f "$B/backend/uv.lock" ]; then
  echo "--- uv.lock · paquetes clave (lo UNICO que instala uv sync --frozen) ---"
  grep -nE '^name = "(numpy|scikit-learn|prophet|pandas|scipy|chromadb|pgvector|asyncpg|holidays|cmdstanpy)"' "$B/backend/uv.lock" | head -15
  echo "lineas del lock: $(wc -l < "$B/backend/uv.lock")"
fi

echo ""
echo "=== [8] PGVECTOR · amplitud (lista de archivos .py) ==="
grep -rlE 'pgvector' --include='*.py' --exclude-dir=.git --exclude-dir=.venv --exclude-dir=node_modules --exclude-dir=download . 2>/dev/null | head -25

echo ""
echo "=== [9] TESTS · doc/rag/ml ==="
T="$B/backend/tests"
if [ -d "$T" ]; then
  ls -1 "$T" | head -25
  echo "--- tests que tocan doc/rag/ml ---"
  grep -rlEi 'document_intelligence|vectorstore|rag_|ml_intelligence|prophet|sklearn' "$T" 2>/dev/null | head -15
  echo "--- conteo def test_ (esos archivos) ---"
  for f in $(grep -rlEi 'document_intelligence|vectorstore|rag_|ml_intelligence' "$T" 2>/dev/null | head -8); do
    echo "$(grep -c 'def test_' "$f") · $(basename "$f")"
  done
else
  echo "(sin $T — buscar tests)"
  find "$B/backend" -maxdepth 3 -type d -name 'test*' 2>/dev/null | head -5
fi

echo ""
echo "=== [10] ML STUB · contrato actual ==="
MR="$B/backend/src/club_mcp/db/repositories/ml_intelligence_repo.py"
echo "lineas: $(wc -l < "$MR")"
G -E '^(from|import) |^class |^    (async )?def |_HAS_PROPHET|IsolationForest' "$MR" | head -35
MA="$B/backend/src/club_mcp/agents/ml_intelligence.py"
echo "agent lineas: $(wc -l < "$MA")"
G -E '^(from|import) |^class |^    (async )?def ' "$MA" | head -25

echo ""
echo "=== [11] CI · estructura para el proximo gate ==="
G -E '^jobs:|^  [a-z][a-z0-9_-]+:|pgvector/pgvector|write-restart-read|Ola 2.3 — approvals|persist' .github/workflows/ci.yml | head -25

echo ""
echo "=== [12] SINTESIS ==="
echo "archivos .py con pgvector          : $(grep -rlE 'pgvector' --include='*.py' --exclude-dir=.git --exclude-dir=.venv --exclude-dir=download . 2>/dev/null | wc -l)"
echo "vectorstore.py · import chromadb   : $(cnt 'import chromadb' "$VS")"
echo "vectorstore.py · evidencia pgvector: $(cnt -iE 'pgvector|<=>' "$VS")"
for dep in numpy scikit-learn prophet chromadb; do
  echo "$dep: pyproject=$(cnt "\"$dep" "$B/backend/pyproject.toml") · uv.lock=$(cnt "^name = \"$dep\"" "$B/backend/uv.lock")"
done

echo ""
echo "============================================================"
echo " SONDA 2 COMPLETA · NADA FUE MODIFICADO (solo lecturas)"
echo " Pegar el OUT COMPLETO al orquestador."
echo "============================================================"
