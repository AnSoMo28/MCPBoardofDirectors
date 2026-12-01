#!/usr/bin/env python3
"""verificar_arranque — CLI standalone del acta de arranque (Ola 6.5 · Q-DV-06).

La puerta del TERCERO para el arranque atestado: dado el LEDGER
exportado del bundle (o un bundle v3 completo), reconstruye el acta
de arranque de SU evento, recalcula el canon y lo compara con el sha
sellado — stdlib puro, sin repo, sin deps, sin red (misma línea que
``verificar_recibo.py`` / ``verificar_bundle.py``).

Uso:
  python verificar_arranque.py ledger.json            # acta del ledger
  python verificar_arranque.py --bundle bundle.json   # acta dentro del bundle v3

El exit code es la verdad: 0 = acta ÍNTEGRA (verde o roja, pero
ÍNTEGRA — el acta es evidencia, su color es historia); 1 = acta
mutada o ausente (evidencia rota).
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any


# ── espejo stdlib de las constantes del módulo (H-11: portabilidad) ──
# El drift lo blinda el TEST de equivalencia (test_arranque.py:
# constantes CLI == constantes módulo), no el build — DV-003 resuelto
# por decisión, mismo precio documentado que verificar_bundle.py.
ACCION_ARRANQUE = "arranque_guardianes"


def _canon(obj: object) -> str:
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def _sha256(texto: str) -> str:
    import hashlib

    return hashlib.sha256(texto.encode("utf-8")).hexdigest()


def _acta_de_evento_dict(ev: dict[str, Any]) -> dict[str, Any]:
    """Espejo stdlib de arranque.acta_de_evento — SIN confiar en nada.

    Re-deriva el canon del acta desde los detalles del evento y lo
    compara con el ``acta_sha256`` sellado: un evento mutado no puede
    falsear su acta. Lanza ValueError si no calza (el CLI lo traduce
    a exit 1 con el motivo).
    """
    if ev.get("accion") != ACCION_ARRANQUE:
        raise ValueError(f"evento seq={ev.get('seq')} no es un acta de arranque")
    d = ev["detalles"]
    assert isinstance(d, dict)
    guardianes = [
        {
            "guardian": str(g["guardian"]),
            "estado": str(g["estado"]),
            "version": g["version"],
            "sha": g["sha"],
            "resumen": str(g["resumen"]),
            "detalle": str(g.get("detalle", "")),
        }
        for g in d["guardianes"]
        if isinstance(g, dict)
    ]
    canon = _canon(
        {
            "version": int(d["arranque_version"]),
            "ts": str(d["ts"]),
            "permitido": bool(d["permitido"]),
            "guardianes": guardianes,
        }
    )
    if _sha256(canon) != str(d["acta_sha256"]):
        raise ValueError(
            f"acta mutada: canon recalculado {_sha256(canon)[:16]}… ≠ "
            f"sellado {str(d['acta_sha256'])[:16]}…"
        )
    return {
        "seq": int(ev["seq"]),
        "ts": str(d["ts"]),
        "permitido": bool(d["permitido"]),
        "arranque_version": int(d["arranque_version"]),
        "guardianes": guardianes,
    }


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("archivo", help="ledger.json (export del bundle) o bundle.json con --bundle")
    ap.add_argument("--bundle", action="store_true", help="el archivo es un bundle v3 completo")
    args = ap.parse_args(argv)

    ruta = Path(args.archivo)
    try:
        texto = ruta.read_text(encoding="utf-8")
    except OSError as e:
        print(f"✗ no pude leer {ruta}: {e}", file=sys.stderr)
        return 1

    try:
        doc = json.loads(texto)
    except json.JSONDecodeError as e:
        print(f"✗ {ruta} no es JSON: {e}", file=sys.stderr)
        return 1

    # ── el evento de arranque: del ledger directo o del bundle ──
    try:
        if args.bundle:
            man = doc.get("manifiesto", {})
            if man.get("formato") != "gobierno-evidencia-v3":
                print(
                    f"✗ bundle {man.get('formato')!r} no es v3 — sin componente "
                    "de arranque (v1/v2: la era pre-6.5)",
                    file=sys.stderr,
                )
                return 1
            comps = {c["nombre"]: c["contenido"] for c in doc["componentes"]}
            if "arranque" not in comps:
                print("✗ bundle v3 sin componente arranque", file=sys.stderr)
                return 1
            acta_decl = json.loads(comps["arranque"])
            # amarra al ledger del bundle: el seq declarado debe existir
            ledger = json.loads(comps["ledger"])
            eventos = {e["seq"]: e for e in ledger["eventos"]}
            ev = eventos.get(int(acta_decl["seq"]))
            if ev is None:
                print(
                    f"✗ arranque declara seq={acta_decl['seq']} ausente del ledger del bundle",
                    file=sys.stderr,
                )
                return 1
        else:
            eventos = doc.get("eventos")
            if eventos is None:
                print("✗ no es un ledger (falta 'eventos') — ¿quisiste --bundle?", file=sys.stderr)
                return 1
            ev_ultimo: dict[str, Any] | None = None
            for ev_cand in eventos:  # el ÚLTIMO arranque: el estado corriente
                if ev_cand.get("accion") == ACCION_ARRANQUE:
                    ev_ultimo = ev_cand
            if ev_ultimo is None:
                print(
                    "✗ el ledger NO contiene acta de arranque — era pre-6.5",
                    file=sys.stderr,
                )
                return 1
            ev = ev_ultimo
        acta = _acta_de_evento_dict(ev)
    except (KeyError, TypeError, ValueError) as e:
        print(f"✗ acta de arranque NO verifica: {e}", file=sys.stderr)
        return 1

    # bundle: el componente debe calzar con el acta re-derivada del evento
    if args.bundle and acta_decl.get("acta_sha256") != _sha256(
        _canon(_canon_acta_de(acta))
    ):
        print("✗ componente arranque ≠ acta del evento (mutación)", file=sys.stderr)
        return 1

    color = "VERDE" if acta["permitido"] else "ROJA"
    print(f"✓ acta de arranque ÍNTEGRA · seq={acta['seq']} · {color} · v{acta['arranque_version']}")
    print(f"  sellada: {acta['ts']}")
    for g in acta["guardianes"]:
        marca = {"verde": "✓", "deny": "✗", "error": "⚠", "ausente": "·"}[g["estado"]]
        extra = f" — {g['detalle']}" if g["detalle"] else ""
        print(f"  {marca} {g['guardian']}: {g['estado']}{extra}")
        if g["sha"]:
            print(f"      sha {g['sha'][:24]}… · {g['resumen']}")
    return 0


def _canon_acta_de(acta: dict[str, Any]) -> dict[str, Any]:
    """El canon del acta reconstruida (espejo de ActaArranque.canon_acta)."""
    return {
        "version": acta["arranque_version"],
        "ts": acta["ts"],
        "permitido": acta["permitido"],
        "guardianes": acta["guardianes"],
    }


if __name__ == "__main__":
    sys.exit(main())
