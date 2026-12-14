#!/usr/bin/env python3
"""G70·D4 — barrido proactivo de elementos huérfanos.

Tres familias de huérfanos:
  A) CSS sin TSX: archivos .css cuya clase principal nunca se renderiza.
  B) Componentes sin consumidor: .tsx exportados que nadie importa.
  C) data-testid fantasma: testids en TSX sin test que los use
     (huérfanos de verificación).

Salida: listado por familia con archivo:línea. Nada se borra solo —
cada hallazgo se cura con criterio (borde muerto → eliminar;
conectable → conectar).
"""
import re
import sys
from pathlib import Path

ROOT = Path(
    "/home/z/my-project/work-g70/club-platform-castillo_country_club/frontend/src"
)


def main() -> int:
    tsx_files = list(ROOT.rglob("*.tsx"))
    ts_files = list(ROOT.rglob("*.ts"))
    css_files = list(ROOT.rglob("*.css"))
    all_src = tsx_files + ts_files

    print("═" * 70)
    print("A) COMPONENTES .tsx SIN CONSUMIDOR (nadie los importa)")
    print("═" * 70)
    orphans_a = []
    for f in tsx_files:
        if "__tests__" in str(f) or f.name.endswith(".test.tsx"):
            continue
        # nombre del componente exportado (asume PascalCase file = component)
        name = f.stem
        if not name[0].isupper():
            continue
        needed = 0
        for other in all_src:
            if other == f:
                continue
            try:
                txt = other.read_text(encoding="utf-8", errors="ignore")
            except OSError:
                continue
            if re.search(
                rf"from\s+[\"'][^\"']*({f.stem}|{f.name})[\"']", txt
            ) or re.search(rf"import\s+.*\b{name}\b", txt):
                needed += 1
                break
        if needed == 0:
            orphans_a.append(f)
    for f in orphans_a:
        print(f"  {f.relative_to(ROOT)}")

    print()
    print("═" * 70)
    print("B) CSS con selector raíz que NADIE renderiza (clase muerta)")
    print("═" * 70)
    # Extraer todas las cadenas de clase usadas en TSX
    class_usage = set()
    for f in all_src:
        try:
            txt = f.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        class_usage.update(re.findall(r'["\']([a-z][a-z0-9_-]{3,})["\']', txt))
        class_usage.update(re.findall(r"([a-z][a-z0-9_-]+__[a-z0-9_-]+)", txt))

    dead_css = []
    for css in css_files:
        try:
            txt = css.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        # selectores de clase del archivo
        classes = set(re.findall(r"\.([a-zA-Z][a-zA-Z0-9_-]+)", txt))
        if not classes:
            continue
        # el archivo está importado por algún ts/tsx?
        base = css.stem
        imported = any(
            re.search(rf"[\"'][^\"']*{base}\.css[\"']", other.read_text(encoding="utf-8", errors="ignore"))
            for other in all_src
            if other != css
        )
        if not imported:
            dead_css.append((css, "ARCHIVO no importado"))
            continue
        # ¿alguna de sus clases vive en TSX o en OTRO css (composition)?
        alive = any(c in class_usage for c in classes)
        if not alive:
            dead_css.append((css, "clases sin uso en TSX"))
    for css, why in dead_css:
        print(f"  {css.relative_to(ROOT)} — {why}")

    print()
    print("═" * 70)
    print("C) data-testid en TSX SIN test que lo referencie")
    print("═" * 70)
    # recopilar testids declarados
    declared: dict[str, Path] = {}
    for f in tsx_files:
        try:
            txt = f.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        for tid in re.findall(r'data-testid="([^"]+)"', txt):
            declared.setdefault(tid, f)
    # recopilar testids usados en tests
    test_files = list((ROOT / ".." / "..").rglob("*.test.*")) + list(
        ROOT.rglob("*.test.*")
    )
    used = set()
    for f in test_files:
        try:
            txt = f.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        used.update(re.findall(r'["\']([a-z][a-z0-9-]{3,})["\']', txt))
    orphan_ids = [
        (tid, f) for tid, f in declared.items() if tid not in used
    ]
    for tid, f in sorted(orphan_ids)[:40]:
        print(f"  {f.relative_to(ROOT)} — data-testid=\"{tid}\"")
    print(f"  … total testids sin test: {len(orphan_ids)}")

    print()
    print(f"RESUMEN: {len(orphans_a)} componentes huérfanos · "
          f"{len(dead_css)} CSS muertos · {len(orphan_ids)} testids sin test")
    return 0


if __name__ == "__main__":
    sys.exit(main())
