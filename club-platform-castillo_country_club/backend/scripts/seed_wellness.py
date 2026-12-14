"""Seed CLI de wellness — G70·D3 (PATH "seed → tabla + script seed").

    python scripts/seed_wellness.py [--url ...]

Siembra el dataset demo de bienestar de las 8 familias del contrato
(fam-001..fam-008: perfiles + 8 metas + 33 actividades) de forma
idempotente. Correrlo dos veces deja los MISMOS conteos.

CAUSA RAÍZ que cura: el dominio wellness nacía VACÍO en la base
persistida (criterio §3.8: sin seed) → wellness_profile_get devolvía
not_found → el dashboard de familia caía a EmptyState y el propietario
percibía "desapareciste una de las pantallas más hermosas".
"""
from __future__ import annotations

import argparse
import asyncio
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))


async def _run(url: str) -> int:
    from club_mcp.db.orm.engine import get_engine
    from club_mcp.db.orm.repositories.wellness_repo import WellnessRepository
    from club_mcp.db.orm.base import Base
    from club_mcp.db.orm import wellness_orm  # noqa: F401 — registra tablas

    engine = get_engine() if not url else None
    if engine is None:
        from club_mcp.db.orm.session import make_engine

        engine = make_engine(url)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    repo = WellnessRepository(engine)
    try:
        counts = await repo.seed_idempotent()
        print(
            f"seed OK: {counts['profiles']} perfiles · "
            f"{counts['goals']} metas · {counts['activities']} actividades "
            "(idempotente — re-run = mismos conteos)"
        )
        return 0
    finally:
        await engine.dispose()


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Seed wellness demo (idempotente)"
    )
    ap.add_argument("--url", default="", help="database URL (default: settings)")
    args = ap.parse_args()
    try:
        return asyncio.run(_run(args.url))
    except Exception as exc:  # CLI: mensaje claro y exit != 0
        print(f"seed FAIL: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
