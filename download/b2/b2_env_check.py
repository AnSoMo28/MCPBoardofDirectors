"""b2_env_check — diagnostica el entorno ANTES de culpar al código.

Windows: cd backend && python ..\..\download\b2\b2_env_check.py
Linux:   cd backend && PYTHONPATH=src python ../../download/b2/b2_env_check.py
"""
from __future__ import annotations

import sys

print(f"Python: {sys.version.split()[0]}  ({sys.executable})")

missing: list[str] = []
mods = [
    "pydantic", "fastapi", "httpx", "uvicorn", "structlog", "sqlalchemy",
    "anthropic", "numpy", "pandas", "sklearn", "fastmcp", "jwt",
]
for m in mods:
    try:
        __import__(m)
        print(f"  [ok] {m}")
    except ModuleNotFoundError:
        missing.append(m)
        print(f"  [FALTA] {m}")

try:
    import club_mcp  # noqa: F401
    print("  [ok] club_mcp importable (PYTHONPATH/instalación correcta)")
except ModuleNotFoundError as e:
    print(f"  [FALTA] club_mcp: {e}")
    print("          → ejecutá desde backend/ con PYTHONPATH=src (o instalá -e .)")

if missing:
    print(f"\nDiagnóstico: faltan {len(missing)} dependencias — el fallo es del")
    print("ENTORNO, no de los patches. Instalación recomendada (Windows):")
    print("  cd club-platform-castillo_country_club\\backend")
    print("  uv sync            (si usás uv — respeta uv.lock)")
    print("  uv run python scripts\\smoke_b0.py")
    print("\nAlternativa pip:")
    print("  py -3.12 -m venv .venv && .venv\\Scripts\\activate")
    print("  pip install -e . && python scripts\\smoke_b0.py")
    sys.exit(1)

print("\nEntorno OK — podés correr smoke_b0.py y b2_verify.py tal cual.")
