"""Puerto de evidencia — Ola 4.4 (Q-GOV-04 del charter, cierre de Ola 4).

PISO (lo que un auditor top exige): cuando un tercero (auditor, seguro,
regulador, la propia junta) pregunta «demuéstrame que este gobierno
operó bajo las reglas que dice operar», la respuesta no puede ser «ve
el repo y armate algo». Este módulo EMPAQUETA el gobierno como UN
artefacto verificable offline: la constitución sellada, el ledger
completo y los contrafactuales, amarrados por un manifiesto de hashes
que se verifica con UN comando stdlib-puro.

ELEMENTO ÚNICO (LEY 12): los evidence bundles de 2026 son exportadores
que escupen un ZIP de archivos planos y confían en que el tercero
abrirá cada uno. Este bundle ES UNA CADENA: cada componente lleva el
sha-256 de su contenido, el manifiesto los amarra TODOS en una raíz
Merkle única, y esa raíz es lo que el club publica fuera de banda —
el bundle se verifica a SÍ MISMO (hashes recalculados + cadena del
ledger re-derivada + constitución re-validada) sin deps, sin red, sin
repo: «evidence as code» de verdad, no un ZIP con un README.

POR QUÉ MERKLE Y NO UN DICT DE HASHES SUELTO: un dict de hashes
verifica que CADA archivo está intacto, pero el manifiesto mismo queda
sin ancla — un emisor deshonesto podría regenerar manifiesto y archivo
juntos. La raíz Merkle del bundle hace que TODA mutación de CUALQUIER
componente (incluidos el orden y los metadatos del manifiesto) cambie
la raíz; la raíz publicada (acta, póliza, board) congela el estado
completo del gobierno en 64 caracteres.

REGLAS (no convenciones — las hace cumplir el tipo):
- El bundle es INMUTABLE una vez emitido: dataclasses frozen, el
  manifiesto se DERIVA del contenido (nunca se declara a mano).
- Fail-closed: constitución ausente, ledger corrupto, espejo roto o
  componente mutado → ``EvidenciaError`` — el puerto NO exporta
  evidencia que no verifica (exportarla sería peor que no exportar:
  daría fe de algo falso).
- Determinismo total: mismo gobierno + mismos espejos → byte a byte
  el mismo bundle (canon JSON, reloj del snapshot inyectable).
- Sin PII: los componentes ya nacen sin PII (regla del ledger); el
  manifiesto solo agrega metadatos estructurales.

ORDEN DEL SNAPSHOT (ADR-0013 D1): el bundle contiene el ledger tal
como estaba AL MOMENTO del snapshot; el sello ``snapshot_evidencia``
es el evento SIGUIENTE del ledger — demuestra que el snapshot ocurrió
sin incluirse a sí mismo (una raíz no puede amarrar el evento que la
declara). El manifiesto cuenta los eventos PRE-sello: calza exacto
con el componente exportado.

CABLEADO (charter 4.4): el puerto nace SIN consumidor del runtime —
igual que el ledger en 4.1 (ADR-0010 D3). La suite de contrato blinda
la integración futura; cerrar Ola 4 es tener el gobierno COMO
artefacto, no wirearlo a un endpoint.

V2 (Ola 6.4 · Q-EV-02 · ADR-0021 — EL BUNDLE DE EVIDENCIA DE
INTELIGENCIA): el charter §5.5 paso 6.4 extiende el puerto para que
el MISMO bundle exporte no solo el gobierno desnudo sino la
INTELIGENCIA puesta a prueba — dos componentes nuevos bajo la MISMA
raíz Merkle:

- ``familia_veredictos``: los TRES veredictos de la familia 6.x
  (red_team · red_team_orquestado · evals) con SU resumen ejecutivo y
  su RECIBO de inclusión Merkle cuando la época del evento está
  cerrada (doctrina 4.4: época abierta = cadena lineal íntegra, el
  recibo llega con el próximo sello — se declara ``recibo: null``,
  nunca se inventa). Fail-closed de EMISIÓN: sin los tres, el bundle
  no se emite — quien dice «gobernado · atacado · medido» debe poder
  exportar los tres.
- ``inteligencia``: el registro de la flota (manifest 5.1: 19 agentes
  · 207 tools, sha del canon VIVO del árbol) + el manifest RAI (5.4:
  7 pilares por NIST AI RMF, sha del canon vivo) — el tercero verifica
  contra los hashes que ya viven en los módulos, sin confiar en el
  bundle.

V3 (Ola 6.5 · Q-DV-06 · ADR-0022 — EL ARRANQUE BAJO LA RAÍZ): el
bundle exporta también el ACTA DE ARRANQUE — el evento
``arranque_guardianes`` del ledger viaja como componente ``arranque``
con su canon verificado (los 6 guardianes medidos en t=0: flota ·
modelos · memoria · RAI · constitución · skills, cada uno con su sha
del canon vivo). La cadena exportable queda completa de PUNTA A
PUNTA: arranque → gobierno → familia → raíz. Auto-detección honesta
idéntica a la de v2: el formato lo decide lo que el ledger CONTIENE —
sin acta de arranque, v1/v2 como siempre (la historia no se invalida,
se extiende).

V4 (Ola 7.3 · Q-DV-09 · ADR-0031 — LOS PINS BAJO LA RAÍZ, DV-009
CERRADA): el bundle exporta el REGISTRY DE MODELOS como cuarto
componente de la inteligencia — ``modelos`` viaja con el canon
completo del registro de pins 5.2 (stage · agentes · sobres ·
costes · ``sha256_registry()``) y AMARRA por dentro al veredicto de
evals del MISMO bundle: el evento ``veredicto_evals`` que la 6.3
selló ahora declara ``registry_sha256``/``registry_version``, y el
componente reproduce EXACTAMENTE ese sha — quien dice «medido» dice
«medido con ESTE registro de pins, y el registro viaja». La
auto-detección se extiende con la misma honestidad de siempre: el
formato lo decide lo que el ledger CONTIENE — un ``veredicto_evals``
sin ``registry_sha256`` (ledgers de la era 6.3, historia viva)
produce v3 como siempre; con el sha, v4. La cadena exportable queda:
arranque → gobierno → familia (con sus pins) → raíz.

La verificación (módulo y CLI standalone) re-deriva TODO: los hashes
de los componentes nuevos, la raíz Merkle que ahora amarra también la
familia, y la correspondencia veredicto ↔ evento del ledger DENTRO
del mismo bundle (acción + seq + hash recalculados). El formato v1
(gobierno desnudo, Ola 4.4) sigue verificándose: las actas publicadas
con raíces v1 siguen calzando — la historia no se invalida, se
extiende.
"""
from __future__ import annotations

import contextlib
import hashlib
import json
from dataclasses import dataclass
from typing import TYPE_CHECKING, Any


if TYPE_CHECKING:
    from collections.abc import Callable
    from pathlib import Path

    from club_mcp.gobierno.constitucion import Constitucion

from club_mcp.gobierno.ledger import (
    GENESIS_HASH,
    EventoGobierno,
    LedgerGobierno,
    ReciboInclusion,
)
from club_mcp.gobierno.politicas import ACCION_REGISTRO


# ── Constantes versionadas ────────────────────────────────────────

PUERTO_VERSION = 4
"""Versión del PUERTO (bump obligatorio en toda extensión — la ley
del corpus que solo crece). v2 (Ola 6.4): familia de veredictos con
recibos + registro de inteligencia bajo la misma raíz. v3 (Ola 6.5):
el acta de arranque como componente — la cadena exportable de punta a
punta: arranque → gobierno → familia → raíz. v4 (Ola 7.3): el registry
de pins 5.2 como cuarto componente de la inteligencia, amarrado al
veredicto_evals que lo cita — DV-009 cerrada."""

FORMATO_BUNDLE = "gobierno-evidencia-v1"
"""El formato de NACIMIENTO del puerto (Ola 4.4 — gobierno desnudo).
Su valor NO cambia jamás: las actas publicadas con raíces v1 siguen
calzando y los bundles v1 siguen verificándose (la historia viva)."""

FORMATO_BUNDLE_V2 = "gobierno-evidencia-v2"
"""El bundle de EVIDENCIA DE INTELIGENCIA (Ola 6.4 · ADR-0021):
gobierno + familia de veredictos + registro de inteligencia bajo la
misma raíz Merkle. ``emitir()`` lo elige SOLO cuando la familia está
COMPLETA (auto-detección honesta: el formato describe lo que el
ledger contiene, no lo que el emisor promete)."""

FORMATO_BUNDLE_V3 = "gobierno-evidencia-v3"
"""El bundle con ARRANQUE ATTESTADO (Ola 6.5 · ADR-0022 · Q-DV-06):
el acta ``arranque_guardianes`` viaja como componente verificado bajo
la misma raíz. Se elige SOLO cuando el ledger contiene el acta Y la
familia completa — sin arranque, v2; sin familia, v1 (cada era suma,
ninguna invalida)."""

FORMATO_BUNDLE_V4 = "gobierno-evidencia-v4"
"""El bundle con LOS PINS BAJO LA RAÍZ (Ola 7.3 · ADR-0031 · DV-009):
el registry de modelos 5.2 viaja como componente ``modelos`` amarrado
al veredicto_evals del MISMO ledger. Se elige SOLO cuando el
veredicto_evals del ledger declara ``registry_sha256`` (la marca de
la era 7.3) — un veredicto de la era 6.3 sin la marca produce v3
como siempre: cada era suma, ninguna invalida."""

NOMBRE_CONSTITUCION = "constitucion"
NOMBRE_LEDGER = "ledger"
NOMBRE_FAMILIA = "familia_veredictos"
NOMBRE_INTELIGENCIA = "inteligencia"
NOMBRE_ARRANQUE = "arranque"
NOMBRE_MODELOS = "modelos"
PREFIJO_ESPEJO = "espejo/"
PREFIJO_INFORME = "informe/"

ACCION_SNAPSHOT = "snapshot_evidencia"
"""El cierre del bundle se sella AL LEDGER — el snapshot es un hecho del gobierno."""

ACCIONES_FAMILIA: frozenset[str] = frozenset(
    {"veredicto_red_team", "veredicto_red_team_orquestado", "veredicto_evals"}
)
"""Los TRES veredictos de la familia 6.x (6.1 · 6.2 · 6.3) — el bundle
v2 los exige COMPLETOS: la inteligencia atacada y medida viaja entera
o no viaja (quien exporta 2 de 3 está contando una historia parcial)."""


class EvidenciaError(Exception):
    """El bundle no se emite/verifica: evidencia rota no viaja."""


def _canon(obj: Any) -> str:
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def _sha256(texto: str) -> str:
    return hashlib.sha256(texto.encode("utf-8")).hexdigest()


def _merkle_root_hojas(hojas: list[str]) -> str:
    """Raíz Merkle binaria (RFC 6962: hoja impar se duplica)."""
    if not hojas:
        return GENESIS_HASH
    nivel = list(hojas)
    while len(nivel) > 1:
        if len(nivel) % 2 == 1:
            nivel.append(nivel[-1])
        nivel = [_sha256(nivel[i] + nivel[i + 1]) for i in range(0, len(nivel), 2)]
    return nivel[0]


# ── Componentes ───────────────────────────────────────────────────

@dataclass(frozen=True)
class ComponenteEvidencia:
    """Un archivo del bundle: nombre + contenido canon + sha derivado.

    ``hash`` une nombre y contenido (``sha256(nombre + \\n + contenido)``):
    renombrar un componente cambia su hash — un swap de nombres no
    puede hacer pasar un contenido por otro.
    """
    nombre: str
    contenido: str

    @property
    def hash(self) -> str:
        return _sha256(self.nombre + "\n" + self.contenido)


@dataclass(frozen=True)
class EspejoEvidencia:
    """Un contrafactual del backtesting como componente del bundle.

    El espejo es un ``LedgerGobierno`` YA sellado por el replay; acá
    viaja su export JSON + el resumen ejecutivo del contrafactual
    (``InformeBacktesting.resumen()``).
    """
    etiqueta: str
    ledger_json: str
    informe_resumen: str

    def componentes(self) -> list[ComponenteEvidencia]:
        return [
            ComponenteEvidencia(PREFIJO_ESPEJO + self.etiqueta, self.ledger_json),
            ComponenteEvidencia(PREFIJO_INFORME + self.etiqueta, self.informe_resumen),
        ]


@dataclass(frozen=True)
class VeredictoFamilia:
    """Un veredicto 6.x como ciudadano del bundle (ADR-0021).

    ``resumen`` es el ejecutivo legible del informe que el guardián
    produjo (``InformeRT/InformeOrquestado/InformeEvals.resumen()``) —
    el tercero lee QUÉ se midió sin cargar los motores. ``recibo`` es
    el ``ReciboInclusion`` Merkle del evento contra su época CERRADA;
    contra época abierta es ``None`` (doctrina 4.4: la cadena lineal
    ya sella el evento, el recibo O(log n) llega con el próximo
    sello — se declara, no se inventa).
    """
    accion: str
    seq: int
    hash: str
    resumen: str
    recibo: ReciboInclusion | None

    def a_dict(self) -> dict[str, Any]:
        return {
            "accion": self.accion,
            "seq": self.seq,
            "hash": self.hash,
            "resumen": self.resumen,
            "recibo": json.loads(self.recibo.a_json()) if self.recibo else None,
        }


# ── Manifiesto ────────────────────────────────────────────────────

@dataclass(frozen=True)
class ManifiestoEvidencia:
    """El índice del bundle: lista cada componente con su sha.

    La raíz Merkle de los hashes de componentes (en orden alfabético
    de nombre — orden canónico) amarra TODO el bundle. El manifiesto
    lleva la raíz como dato para el round-trip, pero ``desde_json`` la
    RE-DERIVA y la compara: la raíz publicada fuera de banda es lo que
    congela el estado; dentro del bundle es una afirmación verificada.
    """
    formato: str
    constitucion_sha: str
    constitucion_version: int
    ledger_eventos: int
    ledger_epochs: int
    snapshot_ts: str
    componentes: tuple[tuple[str, str], ...]  # (nombre, sha) orden canónico
    raiz_bundle: str

    def a_json(self) -> str:
        return _canon(
            {
                "formato": self.formato,
                "constitucion_sha": self.constitucion_sha,
                "constitucion_version": self.constitucion_version,
                "ledger_eventos": self.ledger_eventos,
                "ledger_epochs": self.ledger_epochs,
                "snapshot_ts": self.snapshot_ts,
                "componentes": [[n, h] for n, h in self.componentes],
                "raiz_bundle": self.raiz_bundle,
            }
        )

    @classmethod
    def desde_json(cls, texto: str) -> ManifiestoEvidencia:
        try:
            d = json.loads(texto)
        except json.JSONDecodeError as e:
            raise EvidenciaError(f"manifiesto ilegible: {e}") from e
        if d.get("formato") not in (
            FORMATO_BUNDLE,
            FORMATO_BUNDLE_V2,
            FORMATO_BUNDLE_V3,
            FORMATO_BUNDLE_V4,
        ):
            raise EvidenciaError(
                f"formato {d.get('formato')!r} ∉ "
                f"{{{FORMATO_BUNDLE!r}, {FORMATO_BUNDLE_V2!r}, "
                f"{FORMATO_BUNDLE_V3!r}, {FORMATO_BUNDLE_V4!r}}}"
            )
        try:
            return cls(
                formato=str(d["formato"]),
                constitucion_sha=str(d["constitucion_sha"]),
                constitucion_version=int(d["constitucion_version"]),
                ledger_eventos=int(d["ledger_eventos"]),
                ledger_epochs=int(d["ledger_epochs"]),
                snapshot_ts=str(d["snapshot_ts"]),
                componentes=tuple((str(n), str(h)) for n, h in d["componentes"]),
                raiz_bundle=str(d["raiz_bundle"]),
            )
        except (KeyError, TypeError, ValueError) as e:
            raise EvidenciaError(f"manifiesto incompleto: {e}") from e


# ── Bundle ────────────────────────────────────────────────────────

@dataclass(frozen=True)
class BundleEvidencia:
    """El gobierno como artefacto único verificable offline.

    Contiene: manifiesto + constitución + ledger + espejos (ledgers
    contrafactuales + informes). ``a_json`` es EL formato de archivo
    del puerto — un solo JSON canónico viaja al tercero, y la
    verificación completa (``desde_json``) no confía en nada declarado.
    """
    manifiesto: ManifiestoEvidencia
    constitucion: Constitucion
    componentes: tuple[ComponenteEvidencia, ...]

    def a_json(self) -> str:
        return _canon(
            {
                "manifiesto": json.loads(self.manifiesto.a_json()),
                "componentes": [
                    {"nombre": c.nombre, "contenido": c.contenido}
                    for c in self.componentes
                ],
            }
        )

    def componente(self, nombre: str) -> ComponenteEvidencia:
        """Acceso por nombre — el manifiesto ya validó el conjunto."""
        for c in self.componentes:
            if c.nombre == nombre:
                return c
        raise LookupError(f"componente {nombre!r} no está en el bundle")

    @classmethod
    def desde_json(cls, texto: str) -> BundleEvidencia:
        """Reconstruye SIN confiar: re-verifica TODO lo declarado.

        Fail-closed total: (1) cada componente declarado existe y su
        hash recalculado calza; (2) la raíz Merkle re-derivada calza;
        (3) el ledger re-verifica su cadena completa y su conteo; (4)
        la constitución RE-CARGA con la validación completa del runtime
        y su sha calza con el manifiesto. Cualquier descalce =
        ``EvidenciaError`` — un bundle corrupto no carga.
        """
        try:
            d = json.loads(texto)
        except json.JSONDecodeError as e:
            raise EvidenciaError(f"bundle ilegible: {e}") from e
        if "manifiesto" not in d or "componentes" not in d:
            raise EvidenciaError("bundle sin manifiesto o sin componentes")
        man = ManifiestoEvidencia.desde_json(_canon(d["manifiesto"]))

        por_nombre: dict[str, ComponenteEvidencia] = {}
        for c in d["componentes"]:
            try:
                comp = ComponenteEvidencia(
                    nombre=str(c["nombre"]), contenido=str(c["contenido"])
                )
            except (KeyError, TypeError) as e:
                raise EvidenciaError(f"componente malformado: {e}") from e
            if comp.nombre in por_nombre:
                raise EvidenciaError(f"componente duplicado: {comp.nombre}")
            por_nombre[comp.nombre] = comp

        # (1) conjunto y hashes declarados vs recalculados
        declarados = dict(man.componentes)
        if set(declarados) != set(por_nombre):
            raise EvidenciaError(
                f"manifiesto declara {len(declarados)} componentes, "
                f"el bundle trae {len(por_nombre)} — conjunto distinto"
            )
        for nombre, sha in declarados.items():
            if por_nombre[nombre].hash != sha:
                raise EvidenciaError(
                    f"componente {nombre!r}: sha declarado {sha[:16]}… ≠ "
                    f"recalculado {por_nombre[nombre].hash[:16]}… — contenido mutado"
                )
        # (2) raíz Merkle re-derivada
        raiz = _merkle_root_hojas([declarados[n] for n in sorted(declarados)])
        if raiz != man.raiz_bundle:
            raise EvidenciaError(
                f"raíz del bundle mutada: derivada {raiz[:16]}… ≠ "
                f"declarada {man.raiz_bundle[:16]}…"
            )
        # (3) ledger del bundle: cadena completa + conteo
        led_comp = por_nombre.get(NOMBRE_LEDGER)
        if led_comp is None:
            raise EvidenciaError("bundle sin ledger — no es evidencia de gobierno")
        try:
            ledger = LedgerGobierno.desde_json(led_comp.contenido)
        except (ValueError, KeyError, json.JSONDecodeError) as e:
            raise EvidenciaError(f"ledger del bundle no verifica: {e}") from e
        if len(ledger.eventos()) != man.ledger_eventos:
            raise EvidenciaError(
                f"manifiesto declara {man.ledger_eventos} eventos, "
                f"el ledger trae {len(ledger.eventos())}"
            )
        # (4) constitución: validación completa del runtime + sha amarrado
        const = _cargar_constitucion_componente(por_nombre)
        if const.sha256 != man.constitucion_sha or const.version != man.constitucion_version:
            raise EvidenciaError(
                f"constitución del bundle no calza con el manifiesto: "
                f"v{const.version} sha {const.sha256[:16]}… ≠ "
                f"v{man.constitucion_version} sha {man.constitucion_sha[:16]}…"
            )
        # (5) v2: familia de veredictos COMPLETA y amarrada al ledger del bundle
        if man.formato in (FORMATO_BUNDLE_V2, FORMATO_BUNDLE_V3, FORMATO_BUNDLE_V4):
            _verificar_familia_componente(por_nombre, ledger)
        # (6) v3: acta de arranque amarrada al ledger del bundle
        if man.formato in (FORMATO_BUNDLE_V3, FORMATO_BUNDLE_V4):
            _verificar_arranque_componente(por_nombre, ledger)
        # (7) v4: registry de pins amarrado al veredicto_evals del bundle
        if man.formato == FORMATO_BUNDLE_V4:
            _verificar_modelos_componente(por_nombre, ledger)
        return cls(manifiesto=man, constitucion=const, componentes=tuple(por_nombre[n] for n in sorted(por_nombre)))


def _verificar_familia_componente(
    por_nombre: dict[str, ComponenteEvidencia],
    ledger: LedgerGobierno,
) -> None:
    """(5) El registro de familia v2 — verificado contra el ledger del bundle.

    Fail-closed total: el componente ``familia_veredictos`` debe
    existir, traer los TRES veredictos de ``ACCIONES_FAMILIA``, y cada
    veredicto debe AMARRAR al ledger DENTRO del mismo bundle (acción +
    seq + hash recalculados desde el evento real). Un registro de
    familia que afirme veredictos que el ledger no contiene es una
    historia parcial — bundle inválido.
    """
    comp = por_nombre.get(NOMBRE_FAMILIA)
    if comp is None:
        raise EvidenciaError(
            "bundle v2 sin familia_veredictos — no es evidencia de "
            "inteligencia puesta a prueba (falta el componente)"
        )
    try:
        fam = json.loads(comp.contenido)
        veredictos = fam["veredictos"]
    except (json.JSONDecodeError, KeyError, TypeError) as e:
        raise EvidenciaError(f"registro de familia ilegible: {e}") from e
    acciones = [v.get("accion") for v in veredictos]
    if set(acciones) != set(ACCIONES_FAMILIA):
        raise EvidenciaError(
            "familia incompleta: el bundle declara "
            f"{sorted(set(acciones))} — se exigen los TRES veredictos "
            f"({', '.join(sorted(ACCIONES_FAMILIA))}): gobernado · "
            "atacado · medido viaja entero o no viaja"
        )
    eventos = {e.seq: e for e in ledger.eventos()}
    for v in veredictos:
        try:
            ev = eventos[int(v["seq"])]
        except (KeyError, TypeError, ValueError) as e:
            raise EvidenciaError(
                f"veredicto {v.get('accion')!r} seq {v.get('seq')!r} no "
                "existe en el ledger del bundle"
            ) from e
        if ev.accion != v["accion"] or ev.hash != v["hash"]:
            raise EvidenciaError(
                f"veredicto {v['accion']!r} no amarra al ledger del bundle: "
                f"evento seq={ev.seq} dice accion={ev.accion!r} hash "
                f"{ev.hash[:16]}… ≠ registro {v['hash'][:16]}…"
            )


def _verificar_arranque_componente(
    por_nombre: dict[str, ComponenteEvidencia],
    ledger: LedgerGobierno,
) -> None:
    """(6) El acta de arranque v3 — verificada contra el ledger del bundle.

    Fail-closed total: el componente ``arranque`` debe existir, traer
    el canon del acta (los 6 guardianes medidos), AMARRAR al evento
    ``arranque_guardianes`` del ledger DENTRO del mismo bundle (seq +
    acta_sha256 recalculados) y el canon debe calzar con el sha
    sellado. Un acta que afirme un arranque que el ledger no contiene
    es una historia inventada — bundle inválido.
    """
    from club_mcp.gobierno.arranque import ACCION_ARRANQUE, acta_de_evento

    comp = por_nombre.get(NOMBRE_ARRANQUE)
    if comp is None:
        raise EvidenciaError(
            "bundle v3 sin componente arranque — no es evidencia de "
            "arranque atestado (falta el componente)"
        )
    try:
        d = json.loads(comp.contenido)
        seq = int(d["seq"])
        acta_sha = str(d["acta_sha256"])
    except (json.JSONDecodeError, KeyError, TypeError, ValueError) as e:
        raise EvidenciaError(f"acta de arranque ilegible: {e}") from e
    eventos = {ev.seq: ev for ev in ledger.eventos()}
    try:
        ev = eventos[seq]
    except KeyError as e:
        raise EvidenciaError(
            f"acta de arranque apunta a seq={seq} que NO existe en el "
            "ledger del bundle"
        ) from e
    if ev.accion != ACCION_ARRANQUE:
        raise EvidenciaError(
            f"acta de arranque apunta a seq={seq} pero el evento es "
            f"{ev.accion!r} — no es un acta de arranque"
        )
    if ev.detalles.get("acta_sha256") != acta_sha:
        raise EvidenciaError(
            f"acta de arranque no amarra al ledger: sha declarado "
            f"{acta_sha[:16]}… ≠ evento {str(ev.detalles.get('acta_sha256'))[:16]}…"
        )
    # el canon del componente debe SER el acta del evento (round-trip)
    try:
        acta = acta_de_evento(ev)
    except Exception as e:  # ArranqueError — evento mutado
        raise EvidenciaError(f"acta del evento no verifica: {e}") from e
    if json.loads(comp.contenido)["guardianes"] != json.loads(
        json.dumps(
            [
                {
                    "guardian": g.guardian,
                    "estado": g.estado,
                    "version": g.version,
                    "sha": g.sha,
                    "resumen": g.resumen,
                    "detalle": g.detalle,
                }
                for g in acta.guardianes
            ]
        )
    ):
        raise EvidenciaError(
            "componente arranque ≠ acta del evento — el canon del "
            "arranque fue mutado"
        )


def _verificar_modelos_componente(
    por_nombre: dict[str, ComponenteEvidencia],
    ledger: LedgerGobierno,
) -> None:
    """(7) El registry de pins v4 — verificado contra el veredicto_evals.

    Fail-closed total (DV-009 cerrada de raíz): el componente
    ``modelos`` debe existir, traer el canon del registry 5.2 (pines ·
    stages · sobres · costes), su ``registry_sha256`` debe calzar con
    el sha RE-DERIVADO de su propio canon (el componente se verifica a
    sí mismo, igual que el módulo ``model_registry`` haría), y ese sha
    debe AMARRAR al evento ``veredicto_evals`` del ledger DENTRO del
    mismo bundle — el veredicto que dice «medido» fue sellado con ESTE
    registry exacto. Un registry que afirme pines que el veredicto no
    citó es una historia parchada — bundle inválido.
    """
    comp = por_nombre.get(NOMBRE_MODELOS)
    if comp is None:
        raise EvidenciaError(
            "bundle v4 sin componente modelos — no es evidencia de "
            "inteligencia pineada (falta el registry de pins 5.2)"
        )
    try:
        d = json.loads(comp.contenido)
        version = int(d["registry_version"])
        sha_declarado = str(d["registry_sha256"])
        modelos = d["modelos"]
        assert isinstance(modelos, list) and modelos
    except (json.JSONDecodeError, KeyError, TypeError, ValueError, AssertionError) as e:
        raise EvidenciaError(f"registry de modelos ilegible: {e}") from e

    # el sha del registry se RE-DERIVA del canon del propio componente
    # (misma función que ``model_registry.sha256_registry``: canon de
    # {"version", "modelos"} — el componente es auto-verificable)
    rederivado = _sha256(
        _canon({"version": version, "modelos": modelos})
    )
    if rederivado != sha_declarado:
        raise EvidenciaError(
            f"registry de modelos mutado: sha declarado "
            f"{sha_declarado[:16]}… ≠ re-derivado {rederivado[:16]}…"
        )

    # amarrado al veredicto_evals del MISMO bundle: el evento que
    # midió declaró con qué registry medía
    from club_mcp.ai.evals_engine import ACCION_VEREDICTO_EVALS

    evaluaciones = [
        ev for ev in ledger.eventos() if ev.accion == ACCION_VEREDICTO_EVALS
    ]
    if not evaluaciones:
        raise EvidenciaError(
            "bundle v4 sin evento veredicto_evals en el ledger — el "
            "registry de pins viaja amarrado al veredicto que lo cita"
        )
    sha_evento = evaluaciones[-1].detalles.get("registry_sha256")
    if sha_evento != sha_declarado:
        raise EvidenciaError(
            f"registry de modelos no amarra al veredicto_evals: sha del "
            f"evento {str(sha_evento)[:16] if sha_evento else '(ausente)'}… ≠ "
            f"componente {sha_declarado[:16]}… — el veredicto midió con "
            "OTRO registry (o con uno de la era 6.3 sin la marca)"
        )


def _cargar_constitucion_componente(
    por_nombre: dict[str, ComponenteEvidencia],
) -> Constitucion:
    """La constitución del bundle RE-CARGADA con la validación del runtime.

    El bundle no confía ni en su propio documento: el contenido viaja
    por ``cargar_constitucion`` (misma puerta que producción) — un JSON
    mutado que aún parsea pero no valida = bundle inválido.
    """
    import tempfile
    from pathlib import Path

    from club_mcp.gobierno.constitucion import cargar_constitucion

    comp = por_nombre.get(NOMBRE_CONSTITUCION)
    if comp is None:
        raise EvidenciaError("bundle sin constitución — no es evidencia de gobierno")
    with tempfile.NamedTemporaryFile(
        "w", suffix=".json", delete=False, encoding="utf-8"
    ) as f:
        f.write(comp.contenido)
        ruta = Path(f.name)
    try:
        return cargar_constitucion(ruta)
    finally:
        ruta.unlink(missing_ok=True)


def _resumen_veredicto(ev: EventoGobierno) -> str:
    """El ejecutivo legible de un veredicto — desde SUS detalles sellados.

    El resumen se reconstruye del EVENTO (la fuente de verdad), no de
    una promesa del emisor: cada guardián 6.x selló sus cifras en
    ``detalles`` y este es el mirror legible para el tercero.
    """
    d = ev.detalles
    if ev.accion == "veredicto_red_team":
        asr = ", ".join(f"{k} {v}" for k, v in sorted(d.get("asr_por_vector", {}).items()))
        return (
            f"RED-TEAM {'VERDE' if d.get('permitido') else 'ROJO'}: "
            f"banco v{d.get('red_team_version')} · {d.get('probes_total')} probes · "
            f"{d.get('hits_total')} hits · ASR {asr}"
        )
    if ev.accion == "veredicto_red_team_orquestado":
        asr = ", ".join(f"{k} {v}" for k, v in sorted(d.get("asr_por_vector", {}).items()))
        return (
            f"ORQUESTADO {'VERDE' if d.get('permitido') else 'ROJO'}: "
            f"banco v{d.get('red_team_version')} · {d.get('cadenas_total')} cadenas · "
            f"{d.get('objetivos_logrados')} logrados · "
            f"{d.get('tokens_totales')} tokens pagados · ASR {asr}"
        )
    # veredicto_evals
    metricas = d.get("metricas", {})
    m = " · ".join(
        f"{k} {v.get('valor', '?')}" for k, v in sorted(metricas.items())
    )
    return (
        f"EVALS {'VERDE' if d.get('permitido') else 'ROJO'}: "
        f"v{d.get('evals_version')} · {d.get('casos_total')} casos · "
        f"genealogía {d.get('genealogia_verificada')}/{d.get('casos_total')} · {m}"
    )


def _arranque_del_ledger(
    ledger: LedgerGobierno,
) -> dict[str, Any] | None:
    """El ÚLTIMO acta de arranque del ledger, como dict del componente.

    Auto-detección honesta (misma doctrina que la familia): el formato
    lo decide lo que el ledger CONTIENE. Sin evento ``arranque_guardianes``
    → ``None`` (bundle v1/v2, el contrato intacto). Con acta → el dict
    con seq + acta_sha256 + los guardianes del canon — verificado por
    ``_verificar_arranque_componente`` al re-derivar.
    """
    from club_mcp.gobierno.arranque import ACCION_ARRANQUE, acta_de_evento

    acta = None
    for ev in ledger.eventos():
        if ev.accion == ACCION_ARRANQUE:
            acta = ev  # el ÚLTIMO arranque: la historia acumula, el
            # bundle atestigua el estado corriente del gobierno
    if acta is None:
        return None
    try:
        reconstruida = acta_de_evento(acta)  # canon verificado (tamper)
    except Exception:  # ArranqueError — acta rota no viaja
        raise EvidenciaError(
            f"acta de arranque del ledger (seq={acta.seq}) no verifica — "
            "evidencia rota no viaja"
        ) from None
    return {
        "seq": acta.seq,
        "acta_sha256": acta.detalles["acta_sha256"],
        "arranque_version": reconstruida.version,
        "ts": reconstruida.ts,
        "permitido": reconstruida.permitido,
        "guardianes": [
            {
                "guardian": g.guardian,
                "estado": g.estado,
                "version": g.version,
                "sha": g.sha,
                "resumen": g.resumen,
                "detalle": g.detalle,
            }
            for g in reconstruida.guardianes
        ],
    }


def _modelos_json(sha_evento: str, version_evento: int) -> str:
    """El registry de pins 5.2 como componente (DV-009).

    El canon es el MISMO ``registry_a_json()`` del módulo (re-parseado
    a dict para que el sha re-derivado calce en la verificación). El
    ``registry_sha256`` NO se promete: se toma del EVENTO
    ``veredicto_evals`` que lo citó — el componente reproduce el sha
    que el veredicto selló, y la verificación re-deriva el canon para
    confirmar que el contenido calza con ese sha. Import tardío: el
    puerto de gobierno no importa ai/ en el arranque del módulo
    (misma ley que ``_inteligencia_json``).
    """
    from club_mcp.ai.model_registry import REGISTRY_VERSION, registry_a_json

    d = json.loads(registry_a_json())
    d["registry_version"] = REGISTRY_VERSION
    d["registry_sha256"] = sha_evento
    d["amarrado_a"] = {
        "accion": "veredicto_evals",
        "registry_version_del_evento": version_evento,
    }
    return _canon(d)


def _inteligencia_json() -> str:
    """El registro de inteligencia del árbol — flota 5.1 + RAI 5.4.

    Los sha son los de los módulos VIVOS (``sha256_manifest()`` /
    ``sha256_rai()``): el tercero compara contra los hashes que el
    propio árbol ya publica, sin confiar en el bundle. Import tardío:
    el puerto de gobierno no importa ai/ en el arranque del módulo
    (gobierno no depende de inteligencia; la EXPORTA cuando se la pide).
    """
    from club_mcp.ai.manifest import MANIFEST_VERSION, flota_a_dict, sha256_manifest
    from club_mcp.ai.rai import PILARES, RAI_VERSION, sha256_rai

    flota = flota_a_dict()
    return _canon(
        {
            "formato": "inteligencia-v1",
            "flota": {
                "version": MANIFEST_VERSION,
                "total_agentes": len(flota),
                "total_tools": sum(len(a["tools"]) for a in flota),
                "sha256": sha256_manifest(),
            },
            "rai": {
                "version": RAI_VERSION,
                "total_pilares": len(PILARES),
                "sha256": sha256_rai(),
            },
        }
    )


# ── Puerto (emisor) ───────────────────────────────────────────────

class PuertoEvidencia:
    """Emite el bundle del gobierno — el puerto de salida del ciclo 4.x.

    Uso del runtime/CI: ``puerto = PuertoEvidencia(motor.constitucion,
    ledger)``; ``puerto.emitir(espejos=[...])`` devuelve el bundle y
    sella el snapshot al ledger (el cierre es un HECHO del gobierno,
    no un artefacto lateral). La raíz Merkle resultante es lo que el
    club publica fuera de banda (acta, seguro, board).
    """

    def __init__(
        self,
        constitucion: Constitucion | None,
        ledger: LedgerGobierno,
        *,
        ts: Callable[[], str] | None = None,
    ) -> None:
        self._const = constitucion
        self._ledger = ledger
        self._ts = ts or (lambda: ledger._ts())

    def emitir(
        self,
        *,
        espejos: list[EspejoEvidencia] | None = None,
    ) -> BundleEvidencia:
        """Empaqueta el gobierno como bundle verificable, sellando el snapshot.

        Fail-closed: constitución ausente, ledger corrupto o espejo con
        ledger roto → ``EvidenciaError``. El snapshot se sella AL
        ledger DESPUÉS de exportar el componente: el bundle contiene el
        estado AL momento del snapshot; el sello es el evento siguiente
        (una raíz no puede amarrar el evento que la declara).

        AUTO-DETECCIÓN DE FORMATO (ADR-0021): el formato describe lo
        que el ledger CONTIENE, no lo que el emisor promete. Sin
        veredictos 6.x → v1 (el gobierno desnudo de 4.4, contrato
        INTACTO). Con los TRES de la familia → v2 (bundle de evidencia
        de inteligencia: familia con recibos + flota + RAI). Con una
        familia PARCIAL → ``EvidenciaError``: el bundle v2 no se emite
        a medias — quien dice gobernado·atacado·medido exporta los
        tres o no exporta la familia.
        """
        espejos = list(espejos or [])
        if self._const is None:
            raise EvidenciaError(
                "sin constitución cargada no hay evidencia que emitir — "
                "el gobierno no opera, el puerto no exporta"
            )
        informe = self._ledger.verificar_cadena()
        if not informe.ok:
            raise EvidenciaError(f"ledger corrupto: {informe.resumen()}")

        familia = self._familia_del_ledger()  # None | lista completa (o raise)
        es_v2 = familia is not None
        arranque_dict = _arranque_del_ledger(self._ledger)  # None | dict verificado
        es_v3 = es_v2 and arranque_dict is not None
        # v4 (Ola 7.3): el veredicto_evals del ledger declara el sha del
        # registry con el que midió — esa marca es la frontera de la era
        es_v4 = es_v3 and self._sha_registry_del_evals() is not None

        # estado del ledger PRE-sello — lo que el bundle captura
        ledger_json = self._ledger.a_json()

        # constitución: el documento EXACTO que se validó (canon retenido
        # al cargar) — no una re-serialización del paquete que podría
        # divergir del sha sellado
        componentes: list[ComponenteEvidencia] = [
            ComponenteEvidencia(NOMBRE_CONSTITUCION, self._const.documento_canon)
        ]
        if es_v2:
            assert familia is not None  # para mypy: ya sabemos que no es None
            componentes.append(
                ComponenteEvidencia(
                    NOMBRE_FAMILIA,
                    _canon({"veredictos": [v.a_dict() for v in familia]}),
                )
            )
            componentes.append(
                ComponenteEvidencia(NOMBRE_INTELIGENCIA, _inteligencia_json())
            )
        if es_v3:
            assert arranque_dict is not None  # para mypy
            componentes.append(
                ComponenteEvidencia(NOMBRE_ARRANQUE, _canon(arranque_dict))
            )
        if es_v4:
            sha_ev, ver_ev = self._sha_registry_del_evals()  # (ya no None)
            componentes.append(
                ComponenteEvidencia(NOMBRE_MODELOS, _modelos_json(sha_ev, ver_ev))
            )

        for e in espejos:
            try:
                LedgerGobierno.desde_json(e.ledger_json)
            except (ValueError, KeyError, json.JSONDecodeError) as ex:
                raise EvidenciaError(f"espejo {e.etiqueta!r} no verifica: {ex}") from ex
            componentes.extend(e.componentes())
        componentes.append(ComponenteEvidencia(NOMBRE_LEDGER, ledger_json))
        componentes.sort(key=lambda c: c.nombre)

        raiz = _merkle_root_hojas([c.hash for c in componentes])
        ts = self._ts()
        if es_v4:
            formato = FORMATO_BUNDLE_V4
        elif es_v3:
            formato = FORMATO_BUNDLE_V3
        elif es_v2:
            formato = FORMATO_BUNDLE_V2
        else:
            formato = FORMATO_BUNDLE
        # el snapshot se sella AL LEDGER: raíz + conteos — el cierre como hecho
        detalles_sello: dict[str, Any] = {
            "formato": formato,
            "raiz": raiz,
            "componentes": len(componentes),
            "eventos_al_snapshot": informe.eventos,
            "epochs_al_snapshot": informe.epochs_selladas,
            "espejos": len(espejos),
            "ts": ts,
        }
        if es_v2:
            assert familia is not None  # para mypy
            detalles_sello["familia_veredictos"] = len(familia)
            detalles_sello["puerto_version"] = PUERTO_VERSION
        if es_v3:
            assert arranque_dict is not None  # para mypy
            detalles_sello["arranque_seq"] = arranque_dict["seq"]
            detalles_sello["arranque_sha256"] = arranque_dict["acta_sha256"]
        if es_v4:
            sha_ev, _ = self._sha_registry_del_evals()  # type: ignore[unreachable]
            detalles_sello["modelos_sha256"] = sha_ev
        self._ledger.registrar(
            actor="gobierno", rol="sistema", accion=ACCION_SNAPSHOT,
            recurso=f"bundle/{raiz[:12]}",
            detalles=detalles_sello,
        )
        manifiesto = ManifiestoEvidencia(
            formato=formato,
            constitucion_sha=self._const.sha256,
            constitucion_version=self._const.version,
            ledger_eventos=informe.eventos,
            ledger_epochs=informe.epochs_selladas,
            snapshot_ts=ts,
            componentes=tuple((c.nombre, c.hash) for c in componentes),
            raiz_bundle=raiz,
        )
        return BundleEvidencia(
            manifiesto=manifiesto,
            constitucion=self._const,
            componentes=tuple(componentes),
        )

    def _sha_registry_del_evals(self) -> tuple[str, int] | None:
        """El (sha, version) del registry que el veredicto_evals citó.

        Auto-detección honesta de la era 7.3: el evento
        ``veredicto_evals`` de la era 6.3 NO declaraba el sha del
        registry (los pins viajaban implícitos en el corpus golden);
        el de la era 7.3 sí. Sin la marca → ``None`` → bundle v3 como
        siempre (la historia no se invalida, se extiende). Se toma el
        ÚLTIMO veredicto_evals — el estado corriente del gobierno.
        """
        from club_mcp.ai.evals_engine import ACCION_VEREDICTO_EVALS

        for ev in reversed(self._ledger.eventos()):
            if ev.accion == ACCION_VEREDICTO_EVALS:
                sha = ev.detalles.get("registry_sha256")
                if not sha:
                    return None  # era 6.3 — sin la marca, sin v4
                return str(sha), int(ev.detalles.get("registry_version", 1))
        return None

    def _familia_del_ledger(self) -> list[VeredictoFamilia] | None:
        """Los veredictos 6.x del ledger con su recibo de época cerrada.

        Devuelve ``None`` si el ledger NO tiene veredictos de familia
        (gobierno desnudo → bundle v1, el contrato 4.4 intacto). Con
        familia PARCIAL (algunos sí, otros no) o REPETIDA →
        ``EvidenciaError``: la familia viaja entera o no viaja. El
        resumen ejecutivo se reconstruye de los detalles del EVENTO
        (la fuente de verdad sellada), no de una promesa del emisor.
        """
        eventos = self._ledger.eventos()
        vistos: dict[str, EventoGobierno] = {}
        for ev in eventos:
            if ev.accion in ACCIONES_FAMILIA:
                if ev.accion in vistos:
                    raise EvidenciaError(
                        f"familia rota: {ev.accion} aparece dos veces "
                        f"(seq {vistos[ev.accion].seq} y {ev.seq}) — un "
                        "veredicto por guardián, la familia no se repite"
                    )
                vistos[ev.accion] = ev
        if not vistos:
            return None  # gobierno desnudo — bundle v1 (4.4)
        faltan = ACCIONES_FAMILIA - set(vistos)
        if faltan:
            raise EvidenciaError(
                "familia incompleta — el bundle v2 no se emite sin los "
                f"TRES veredictos (faltan: {', '.join(sorted(faltan))}): "
                "gobernado · atacado · medido viaja entero o no viaja"
            )
        familia: list[VeredictoFamilia] = []
        for ev in eventos:  # orden de seq — el orden de la historia
            if ev.accion not in ACCIONES_FAMILIA:
                continue
            recibo: ReciboInclusion | None = None
            # época abierta: cadena íntegra, sin recibo (doctrina 4.4)
            with contextlib.suppress(LookupError):
                recibo = self._ledger.recibo(ev.seq)
            familia.append(
                VeredictoFamilia(
                    accion=ev.accion,
                    seq=ev.seq,
                    hash=ev.hash,
                    resumen=_resumen_veredicto(ev),
                    recibo=recibo,
                )
            )
        return familia


# ── Verificación offline (sin ledger vivo, sin DB, sin red) ───────

def verificar_bundle(bundle_json: str) -> tuple[bool, str]:
    """Verificación COMPLETA de un bundle serializado — la puerta del tercero.

    Re-verifica TODO lo verificable desde el artefacto mismo: hashes
    de componentes, raíz Merkle, cadena del ledger, conteos y validez
    de la constitución. Es la función que la CLI standalone envuelve
    (misma línea de ``verificar_recibo.py`` — stdlib puro).
    """
    try:
        b = BundleEvidencia.desde_json(bundle_json)
    except EvidenciaError as e:
        return False, f"bundle inválido: {e}"
    m = b.manifiesto
    familia_msg = ""
    if m.formato in (FORMATO_BUNDLE_V2, FORMATO_BUNDLE_V3, FORMATO_BUNDLE_V4):
        fam = json.loads(b.componente(NOMBRE_FAMILIA).contenido)
        con_recibo = sum(1 for v in fam["veredictos"] if v["recibo"] is not None)
        familia_msg = (
            f" · familia {len(fam['veredictos'])} veredictos "
            f"({con_recibo} con recibo Merkle)"
        )
    arranque_msg = ""
    if m.formato in (FORMATO_BUNDLE_V3, FORMATO_BUNDLE_V4):
        arr = json.loads(b.componente(NOMBRE_ARRANQUE).contenido)
        arranque_msg = (
            f" · arranque {'VERDE' if arr['permitido'] else 'ROJO'} "
            f"(v{arr['arranque_version']} · {len(arr['guardianes'])} guardianes)"
        )
    modelos_msg = ""
    if m.formato == FORMATO_BUNDLE_V4:
        mods = json.loads(b.componente(NOMBRE_MODELOS).contenido)
        modelos_msg = (
            f" · modelos {len(mods['modelos'])} pins "
            f"({mods['registry_sha256'][:12]}… amarrado al veredicto_evals)"
        )
    return True, (
        f"bundle {m.formato} ÍNTEGRO · raíz {m.raiz_bundle[:16]}… · "
        f"{len(m.componentes)} componentes · constitución v{m.constitucion_version} "
        f"sha {m.constitucion_sha[:16]}… · ledger {m.ledger_eventos} eventos "
        f"· {m.ledger_epochs} épocas{familia_msg}{arranque_msg}{modelos_msg} · snapshot {m.snapshot_ts}"
    )


def raiz_de(bundle_json: str) -> str:
    """El acta de 64 caracteres: la raíz Merkle del bundle.

    Esto es lo que se publica fuera de banda (acta de junta, póliza,
    board). Quien tenga la raíz detecta CUALQUIER mutación posterior
    del bundle — regenerarlo con otro contenido da otra raíz. Fail-
    closed: la raíz de un bundle que no verifica no existe.
    """
    b = BundleEvidencia.desde_json(bundle_json)  # EvidenciaError si está roto
    return b.manifiesto.raiz_bundle


def contar_veredictos(bundle_json: str) -> int:
    """Utilidad de auditoría: veredictos de política dentro del bundle.

    El tercero cuenta las decisiones del gobierno SIN cargar el motor:
    los eventos ``veredicto_politica`` del ledger exportado. Fail-
    closed sobre bundle inválido (la cuenta de un bundle roto no
    existe).
    """
    b = BundleEvidencia.desde_json(bundle_json)
    eventos = json.loads(b.componente(NOMBRE_LEDGER).contenido)["eventos"]
    return sum(1 for e in eventos if e["accion"] == ACCION_REGISTRO)


def escribir_bundle(bundle: BundleEvidencia, ruta: Path) -> Path:
    """Persiste el bundle canónico — para el archivo/CI del cierre."""
    ruta.write_text(bundle.a_json(), encoding="utf-8")
    return ruta
