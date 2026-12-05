"""Arranque auditable — Ola 6.5 (Q-DV-06 del charter, cierre de la deuda DV-006).

PISO (lo que un auditor top exige): cuando un tercero pregunta «¿la
política default-DENY activa cuando se emitió ese veredicto era la
sellada?», la respuesta no puede ser un log de arranque que nadie
conserva. Este módulo SELLA el arranque: ejecuta los guardianes de la
era IaC en t=0, VERIFICA lo verificable y escribe el acta al ledger de
gobierno — el mismo libro que amarra veredictos y snapshots. El
arranque deja de ser un evento invisible y pasa a ser un HECHO del
gobierno con cadena, época y (con el próximo sello) recibo Merkle.

ELEMENTO ÚNICO (LEY 12): el «measured boot» de 2026 es cosa de
firmware — TPM/PCR miden el arranque de una MÁQUINA. Acá se mide el
arranque de un GOBIERNO de IA: qué flota se cargó (19/207 contra el
manifest vivo), qué modelos con qué pins, qué política de memoria,
qué manifest RAI, qué constitución, qué skills — cada guardian con su
sha del canon VIVO. El acta es re-verificable offline: quien tenga el
bundle la lee del ledger exportado y recalcula.

POR QUÉ UN ACTA Y NO SOLO LOGS: los logs de arranque son efímeros y
no están amarrados a nada — un arranque con guardian en DENY puede
haber corrido igual y nadie podría demostrar lo contrario. El acta
sellada convierte cada arranque en evidencia: el seq, el hash del
evento y (época cerrada) el recibo Merkle responden la pregunta del
auditor con un artefacto, no con una promesa.

DOCTRINA DE ARRANQUE (fabrica.py, intacta): el arranque NUNCA muere
por el gobierno, pero tampoco opera sin él. ``verificar_arranque``
hereda la doctrina: nunca lanza por un guardian en DENY — devuelve el
acta con ``permitido=False`` y el arranque sigue (warning en dev; el
gate de CI es el que bloquea). Lo que SÍ es fail-closed de verdad es
la INTEGRIDAD del acta: guardian que no se puede ni evaluar (import
roto, excepción) queda registrado como ``error`` con su motivo — el
acta jamás calla un guardian muerto.

REGLAS (no convenciones — las hace cumplir el tipo):
- Determinismo: ``ts`` inyectable, orden de guardianes FIJO (el orden
  es parte del canon del acta), sin relojes internos.
- Sin PII: el acta lleva shas, versiones y conteos — nada de datos de
  socios (regla del ledger, heredada).
- Append-only: el acta se ESCRIBE al ledger (``registrar``) y no
  existe API de edición — la inmutabilidad es la del ledger.
- El acta describe lo que CORRIO, no lo que debería correr: un
  guardian omitido por error de import queda ``estado="error"`` en el
  acta — un arranque a ciegas es un arranque con acta ROJA.

V3 (Ola 6.6 · Q-SK-01 · ADR-0023): el guardian de SKILLS — sexto y
final. Las skills operativas (procedimientos del club versionados en
``club_mcp/skills/``) se verifican contra el índice vivo y entran al
acta con el sha del canon. La era de la auditoría pregunta no solo
«qué corría» sino «qué procedimientos podía ejecutar» — y la
respuesta viaja sellada en el mismo evento.
"""
from __future__ import annotations

from dataclasses import dataclass
from typing import TYPE_CHECKING


if TYPE_CHECKING:
    from collections.abc import Callable

    from club_mcp.agents.base import BaseAgent
    from club_mcp.gobierno.ledger import EventoGobierno, LedgerGobierno


ARRANQUE_VERSION = 1
"""Versión del ACTA (bump obligatorio en toda extensión de los
guardianes medidos — la ley del corpus que solo crece)."""

ACCION_ARRANQUE = "arranque_guardianes"
"""El evento del ledger: el arranque COMO hecho del gobierno."""

# Orden FIJO — parte del canon del acta. El orden es historia: no
# reordenar jamás (rompería la comparabilidad de actas); solo añadir
# al final con bump de ARRANQUE_VERSION.
ORDEN_GUARDIANES: tuple[str, ...] = (
    "flota",
    "modelos",
    "memoria",
    "rai",
    "constitucion",
    "skills",
)


class ArranqueError(Exception):
    """El acta no se puede sellar (ledger ausente/roto) — el arranque
    auditable no miente: si no puede sellarse, falla ruidoso."""


@dataclass(frozen=True)
class EstadoGuardian:
    """Un guardian medido en t=0 — veredicto, sha del canon, cifras.

    ``estado`` es la verdad observada, no la esperada:
    ``"verde"`` · ``"deny"`` · ``"error"`` (guardian ni evaluable).
    ``detalle`` nombra el primer fallo o el error — línea de falla
    individual, la doctrina de toda la era IaC.
    """

    guardian: str
    estado: str
    version: int | None
    sha: str | None
    resumen: str
    detalle: str = ""


@dataclass(frozen=True)
class ActaArranque:
    """El arranque como artefacto: los guardianes medidos y su hash.

    ``hash`` es el canon del acta MISMA (los 6 guardianes con sus
    shas) — NO el hash del evento del ledger. El evento del ledger
    sella ``detalles["acta_sha256"]``; quien tenga el ledger exportado
    recalcula el canon del acta desde SUS detalles y compara. Un
    arranque con acta mutada no calza con el evento — tamper-evidence
    de punta a punta.
    """

    version: int
    ts: str
    permitido: bool
    guardianes: tuple[EstadoGuardian, ...]

    def canon_acta(self) -> str:
        import json

        return json.dumps(
            {
                "version": self.version,
                "ts": self.ts,
                "permitido": self.permitido,
                "guardianes": [
                    {
                        "guardian": g.guardian,
                        "estado": g.estado,
                        "version": g.version,
                        "sha": g.sha,
                        "resumen": g.resumen,
                        "detalle": g.detalle,
                    }
                    for g in self.guardianes
                ],
            },
            ensure_ascii=False,
            sort_keys=True,
            separators=(",", ":"),
        )

    def resumen(self) -> str:
        estados = ", ".join(f"{g.guardian}:{g.estado}" for g in self.guardianes)
        return (
            f"arranque {'VERDE' if self.permitido else 'ROJO'} · "
            f"v{self.version} · {estados}"
        )


def _canon_sha(texto: str) -> str:
    import hashlib

    return hashlib.sha256(texto.encode("utf-8")).hexdigest()


# ── Guardianes individuales (cada uno con SU línea de falla) ──────


def _guardian_flota(agentes: list[BaseAgent] | None) -> EstadoGuardian:
    """5.1 — flota runtime vs manifest vivo (default-DENY)."""
    try:
        from club_mcp.ai.guardian import verificar_flota

        v = verificar_flota(agentes=agentes)
        return EstadoGuardian(
            guardian="flota",
            estado="verde" if v.permitido else "deny",
            version=v.manifest_version,
            sha=v.manifest_sha256,
            resumen=v.resumen(),
            detalle="" if v.permitido else v.fallos[0].detalle,
        )
    except Exception as exc:
        return EstadoGuardian(
            guardian="flota", estado="error", version=None, sha=None,
            resumen="guardian no evaluable", detalle=str(exc),
        )


def _guardian_modelos() -> EstadoGuardian:
    """5.2 — registry de modelos: pins gobernados (default-DENY).

    Desde la Ola 7.3 (ADR-0031 · DV-009) el guardián también SELLA el
    sha del canon del registry (``sha256_registry()`` — el mismo que
    el bundle v4 amarra al veredicto_evals): el acta de arranque
    atestigua el registry CON su hash, como flota/constitución/skills
    hacen con sus canones. Los actas de la era 6.5 con ``sha: None``
    siguen verificando — la historia no se invalida, se extiende.
    """
    try:
        from club_mcp.ai.model_registry import (
            REGISTRY_VERSION,
            sha256_registry,
            verificar_registry,
        )

        fallos = verificar_registry()
        return EstadoGuardian(
            guardian="modelos",
            estado="verde" if not fallos else "deny",
            version=REGISTRY_VERSION,
            sha=sha256_registry(),
            resumen=(
                "registry VERDE — pins gobernados · flota LLM amarrada"
                if not fallos else f"registry DENY — {len(fallos)} fallo(s)"
            ),
            detalle="" if not fallos else f"{fallos[0].pin} · {fallos[0].detalle}",
        )
    except Exception as exc:
        return EstadoGuardian(
            guardian="modelos", estado="error", version=None, sha=None,
            resumen="guardian no evaluable", detalle=str(exc),
        )


def _guardian_memoria() -> EstadoGuardian:
    """5.3 — política de memoria + KG (default-DENY)."""
    try:
        from club_mcp.ai.memoria import verificar_memoria

        v = verificar_memoria()
        return EstadoGuardian(
            guardian="memoria",
            estado="verde" if v.permitido else "deny",
            version=v.memoria_version,
            sha=v.politica_sha256,
            resumen=v.resumen(),
            detalle="" if v.permitido else str(v.fallos[0].detalle),
        )
    except Exception as exc:
        return EstadoGuardian(
            guardian="memoria", estado="error", version=None, sha=None,
            resumen="guardian no evaluable", detalle=str(exc),
        )


def _guardian_rai() -> EstadoGuardian:
    """5.4 — manifest RAI, 7 pilares con evidencia viva (default-DENY)."""
    try:
        from club_mcp.ai.rai import evaluar_rai

        v = evaluar_rai()
        return EstadoGuardian(
            guardian="rai",
            estado="verde" if v.permitido else "deny",
            version=v.rai_version,
            sha=v.rai_sha256,
            resumen=v.resumen(),
            detalle="" if v.permitido else str(v.fallos[0].detalle),
        )
    except Exception as exc:
        return EstadoGuardian(
            guardian="rai", estado="error", version=None, sha=None,
            resumen="guardian no evaluable", detalle=str(exc),
        )


def _guardian_constitucion() -> EstadoGuardian:
    """4.2 — la constitución que gobierna TODO (fail-closed al cargar)."""
    try:
        from club_mcp.gobierno.constitucion import RUTA_CONSTITUCION, cargar_constitucion

        const = cargar_constitucion(RUTA_CONSTITUCION)
        return EstadoGuardian(
            guardian="constitucion",
            estado="verde",
            version=const.version,
            sha=const.sha256,
            resumen=f"constitución v{const.version} cargada y válida",
        )
    except Exception as exc:
        return EstadoGuardian(
            guardian="constitucion", estado="deny", version=None, sha=None,
            resumen="constitución NO carga — fail-closed (motor deniega todo)",
            detalle=str(exc),
        )


def _guardian_skills() -> EstadoGuardian:
    """6.6 — skills operativas gobernadas (Q-SK-01 · ADR-0023).

    Verifica el índice de skills contra los archivos vivos y devuelve
    el sha del canon. Si la era de skills aún no existe (0091 sin
    0092), el guardian se declara ``ausente`` — no es deny (nada se
    prometió) ni error (no hubo excepción): es honestidad sobre lo
    que el árbol contiene. La era IaC cerró sin skills; 6.6 las agrega.
    """
    try:
        # mypy: el módulo nace con Ola 6.6 (0092) — en la era 6.5 el
        # import falla y el guardian se declara "ausente" (honestidad)
        from club_mcp.gobierno.skills import (  # type: ignore[import-untyped]
            verificar_skills,
        )

        v = verificar_skills()
        return EstadoGuardian(
            guardian="skills",
            estado="verde" if v.permitido else "deny",
            version=v.skills_version,
            sha=v.indice_sha256,
            resumen=v.resumen(),
            detalle="" if v.permitido else v.fallos[0].detalle,
        )
    except ImportError:
        # 6.6 no llegó al árbol aún (0091 solo): declarado, no inventado
        return EstadoGuardian(
            guardian="skills", estado="ausente", version=None, sha=None,
            resumen="era de skills no presente en el árbol (nace con Q-SK-01)",
        )
    except Exception as exc:
        return EstadoGuardian(
            guardian="skills", estado="error", version=None, sha=None,
            resumen="guardian no evaluable", detalle=str(exc),
        )


# ── El acta ───────────────────────────────────────────────────────


def medir_arranque(
    *,
    agentes: list[BaseAgent] | None = None,
    ts: Callable[[], str] | None = None,
) -> ActaArranque:
    """Ejecuta los 6 guardianes en ORDEN FIJO y arma el acta.

    Nunca lanza (doctrina de arranque): un guardian en DENY o muerto
    entra al acta con su verdad. ``agentes`` opcional (el bootstrap
    pasa las instancias; sin ellas, flota verifica contra el árbol).
    """
    from club_mcp.gobierno.ledger import utc_now

    guardianes = (
        _guardian_flota(agentes),
        _guardian_modelos(),
        _guardian_memoria(),
        _guardian_rai(),
        _guardian_constitucion(),
        _guardian_skills(),
    )
    permitido = all(
        g.estado in ("verde", "ausente") for g in guardianes
    )
    return ActaArranque(
        version=ARRANQUE_VERSION,
        ts=(ts or utc_now)(),
        permitido=permitido,
        guardianes=guardianes,
    )


def sellar_arranque(
    ledger: LedgerGobierno,
    acta: ActaArranque | None = None,
    *,
    agentes: list[BaseAgent] | None = None,
    ts: Callable[[], str] | None = None,
) -> tuple[ActaArranque, EventoGobierno]:
    """Mide, sella y devuelve: (acta, evento del ledger).

    Fail-closed de INTEGRIDAD (no de arranque): si el ledger no puede
    recibir el evento, ``ArranqueError`` — mejor no acta que acta
    perdida. Los detalles del evento llevan TODO el canon del acta:
    quien tenga el ledger (o el bundle) re-deriva y compara.
    """
    acta = acta or medir_arranque(agentes=agentes, ts=ts)
    canon = acta.canon_acta()
    try:
        evento = ledger.registrar(
            actor="gobierno",
            rol="sistema",
            accion=ACCION_ARRANQUE,
            recurso="arranque",
            detalles={
                "arranque_version": acta.version,
                "acta_sha256": _canon_sha(canon),
                "permitido": acta.permitido,
                "ts": acta.ts,
                "guardianes": [
                    {
                        "guardian": g.guardian,
                        "estado": g.estado,
                        "version": g.version,
                        "sha": g.sha,
                        "resumen": g.resumen,
                        "detalle": g.detalle,
                    }
                    for g in acta.guardianes
                ],
            },
        )
    except Exception as exc:
        raise ArranqueError(f"el acta no se pudo sellar al ledger: {exc}") from exc
    return acta, evento


def acta_de_evento(evento: EventoGobierno) -> ActaArranque:
    """Reconstruye el acta desde SU evento del ledger — sin confiar.

    El round-trip del acta: los detalles del evento son la única
    fuente. Verifica que el evento SEA del arranque y que el canon
    recalculado calze con el ``acta_sha256`` sellado — un evento
    mutado no puede falsear su acta.
    """
    if evento.accion != ACCION_ARRANQUE:
        raise ArranqueError(
            f"evento {evento.accion!r} no es un acta de arranque"
        )
    d = evento.detalles
    try:
        guardianes = tuple(
            EstadoGuardian(
                guardian=str(g["guardian"]),
                estado=str(g["estado"]),
                version=int(g["version"]) if g["version"] is not None else None,
                sha=str(g["sha"]) if g["sha"] is not None else None,
                resumen=str(g["resumen"]),
                detalle=str(g.get("detalle", "")),
            )
            for g in d["guardianes"]
        )
    except (KeyError, TypeError, ValueError) as e:
        raise ArranqueError(f"acta ilegible en el evento: {e}") from e
    acta = ActaArranque(
        version=int(d["arranque_version"]),
        ts=str(d["ts"]),
        permitido=bool(d["permitido"]),
        guardianes=guardianes,
    )
    if _canon_sha(acta.canon_acta()) != str(d["acta_sha256"]):
        raise ArranqueError(
            "acta mutada: el canon recalculado no calza con el "
            "acta_sha256 sellado en el evento"
        )
    return acta
