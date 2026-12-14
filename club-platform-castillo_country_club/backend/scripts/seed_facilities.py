"""Seed CLI de facilities — G69·D4 (PATH Ola 2.1: "seed → tabla + script seed").

    python scripts/seed_facilities.py [--url ...]

Siembra las 12 instalaciones DEMO del in-memory de forma idempotente
(mecánica member360._ensure_seed + seed_users.py). Correrlo dos veces
seguidas deja el MISMO conteo (12): esa es la prueba del PATH.

CAUSA RAÍZ que cura: el repo ORM nace VACÍO por diseño (§3.8-OCTAVA)
y ningún path poblaba el catálogo → el modal "Nueva reserva" abría
el overlay con blur y SmartBooking solo podía mostrar EmptyState
("Sin instalaciones disponibles") — el panel quedaba mudo.
"""
from __future__ import annotations

import argparse
import asyncio
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))


async def _run(url: str) -> int:
    from club_mcp.db.orm.engine import get_engine
    from club_mcp.db.orm.repositories.facility_management_repo import (
        FacilityManagementRepository,
    )
    from club_mcp.db.orm.base import Base
    from club_mcp.db.orm import facility_management_orm  # noqa: F401 — registra tablas

    engine = get_engine() if not url else None
    if engine is None:
        from club_mcp.db.orm.session import make_engine

        engine = make_engine(url)
    # schema idempotente: create_all SOLO crea lo que falta (la fuente
    # de verdad canónica es alembic — esto es el arranque de dev/seed)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    repo = FacilityManagementRepository(engine)
    try:
        total = await repo.seed_idempotent()
        print(
            f"seed OK: {total} facilities "
            "(idempotente — re-run = mismo conteo)"
        )
        return 0
    finally:
        await engine.dispose()


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Seed facilities demo (idempotente)"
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
