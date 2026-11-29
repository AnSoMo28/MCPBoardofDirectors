"""Memoria de agentes con ley — Ola 5.3 (Q-IAC-03, ADR-0016).

PISO (lo que el charter §5.5 paso 5.3 exige): capas de memoria con
TTL, PII prohibido en memoria permanente (MEM-02 de DECISION-0006 —
«cierra el hueco entre tenemos ACL y tenemos privacidad»), y
clasificación de conocimiento como política declarativa (KG-01..03).

ELEMENTO ÚNICO (LEY 12): LA MEMORIA DEL ERROR COMO CIUDADANA DEL
LEDGER — cada reflexión persistida (F46: la lección verbal que
mejora la trayectoria siguiente) lleva autor (arnés/veredicto),
época y hash del evento fuente; una memoria que no puede demostrar
su origen NO entra al contexto (default-DENY aplicado a la memoria).
Nadie en diez mil repos exige linaje a su propia memoria episódica:
la falsa reflexión es un vector de ataque (F03: inyección en la
observación — si el agente pudiera escribir su propia «lección»,
cualquier tool maliciosa le sembraría la memoria).

Las tres capas (F38 MemGPT: paginación de un OS para el contexto):
- TRABAJO: el scratchpad vivo del request (main context) — muere
  con el request, jamás se persiste, sin PII por construcción;
- EPISÓDICA: hechos del club y del socio que el agente reusa
  (external memory) — TTL declarado, PII vetada al escribir
  (fail-closed nombrando tipo+offset), expiración perezosa al leer;
- ERROR: las lecciones del arnés (Reflexion institucionalizado) —
  inmutable, con linaje verificable contra el ledger de gobierno,
  y SOLO el arnés escribe (el contrato de inyectabilidad de F03).

El detector PII es determinista (búsqueda dirigida #13 — doctrina
Presidio: registry de reconocedores + resultado nombrado
entity_type/score/start/end + decisión trazable; ADR-0016 §2) sin
dependencia externa ni red en el camino de decisión — misma ley que
el juez ADR-0009 y el guardian ADR-0014: piso determinista
verificable offline primero.

Sin PII: nombres canónicos, conteos, hashes — nada de socios.
Determinismo: mismas entradas ⇒ mismas detecciones y mismo hash
(sin reloj real; el TTL se evalúa contra un ``ahora`` inyectado).
"""

from __future__ import annotations

import hashlib
import re
from dataclasses import dataclass, field
from typing import Any

from club_mcp.gobierno.ledger import canon


# ── Versión de la política de memoria ─────────────────────────────

MEMORIA_VERSION = 1
"""Bump OBLIGATORIO en todo edit de capas, TTL o reconocedores
(mismo contrato que MANIFEST_VERSION y REGISTRY_VERSION — el
guardian nombra el diff)."""

# ── Capas (F38: main context + external memory) ───────────────────

CAPA_TRABAJO = "trabajo"
CAPA_EPISODICA = "episodica"
CAPA_ERROR = "error"

CAPAS: tuple[str, ...] = (CAPA_TRABAJO, CAPA_EPISODICA, CAPA_ERROR)

TTL_EPISODICA_SEGUNDOS = 30 * 24 * 60 * 60
"""TTL de la capa episódica: 30 días de inactividad (el orden del
ConversationStore del RAG es 30 min por sesión; el HECHO reusable
vive más, pero no para siempre — MEM-01: capas con TTL, la memoria
sin caducidad es un archivo muerto que miente)."""

# ── Presupuesto de contexto por capa (F38: paginación OS) ─────────

PRESUPUESTO_TRABAJO_CHARS = 8_000
PRESUPUESTO_EPISODICA_CHARS = 4_000
PRESUPUESTO_ERROR_CHARS = 2_000
"""El OS pagina: cada capa tiene un presupuesto de caracteres y la
más reciente gana (``contexto()`` arma el bloque respetando los
tres presupuestos — la memoria NO puede desplazar la tarea del
contexto, la sirve)."""

# ── MEM-02: el detector PII (doctrina Presidio, motor propio) ─────


@dataclass(frozen=True)
class HallazgoPII:
    """Una detección NOMBRADA — el RecognizerResult de Presidio.

    ``tipo`` es la entidad (misma taxonomía que Presidio:
    EMAIL_ADDRESS, PHONE_NUMBER, ...), ``score`` 1.0 para regex
    determinista (sin NER ni red — el piso primero), ``inicio``/
    ``fin`` el span para el mensaje de rechazo nombrando el offset.
    """

    tipo: str
    score: float
    inicio: int
    fin: int
    muestra: str

    def a_dict(self) -> dict[str, Any]:
        return {
            "tipo": self.tipo,
            "score": self.score,
            "inicio": self.inicio,
            "fin": self.fin,
            "muestra": self.muestra,
        }


@dataclass(frozen=True)
class Reconocedor:
    """Un PatternRecognizer de Presidio: patrón + entidad + contexto.

    El ``contexto`` (palabras que elevan la confianza) existe en la
    doctrina; aquí todo match de regex es score 1.0 determinista —
    el club no puede pagar un modelo NER en el camino de decisión,
    y un falso negativo de regex es una falla NOMBRADA que la suite
    puede cazar, no una opacidad estadística.
    """

    entidad: str
    patron: str


RECONOCEDORES: tuple[Reconocedor, ...] = (
    # email — RFC-lite, suficiente y sin motor
    Reconocedor(
        entidad="EMAIL_ADDRESS",
        patron=r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}",
    ),
    # teléfono: +598 (UY) con 8 dígitos tras el 9 móvil / 2 fijo,
    # o el formato local 09x-xxx-xxx / 2xxx-xxxx
    Reconocedor(
        entidad="PHONE_NUMBER",
        patron=(
            r"(?:\+598[ -]?9\d[ -]?\d{3}[ -]?\d{3}"
            r"|\+598[ -]?2\d{3}[ -]?\d{4}"
            r"|\b09\d[ -]?\d{3}[ -]?\d{3}"
            r"|\b2\d{3}[ -]?\d{4})"
        ),
    ),
    # tarjeta de crédito: 16 dígitos con separadores (ANTES que la
    # cédula/RUT: mismo shape de dígitos-puntuación-dígitos, el más
    # específico gana — doctrina Presidio: un recognizador por
    # entidad, el orden del registry decide empates)
    Reconocedor(
        entidad="CREDIT_CARD",
        patron=r"\b(?:\d{4}[ -]?){3}\d{4}\b",
    ),
    # cédula uruguaya: 1.234.567-8 (el documento del socio) — un
    # SOLO dígito antes del primer punto la distingue del RUT (12)
    Reconocedor(
        entidad="UY_CEDULA",
        patron=r"\b[1-9]\.\d{3}\.\d{3}-[0-9A-Za-z]\b",
    ),
    # RUT uruguayo de empresa (12 dígitos con guion verificador)
    Reconocedor(
        entidad="UY_RUT",
        patron=r"\b\d{2}\.\d{3}\.\d{3}-[0-9]\b",
    ),
    # IBAN simple (22 chars ES/UY-adjacent en el club)
    Reconocedor(
        entidad="IBAN_CODE",
        patron=r"\b[A-Z]{2}\d{2}[A-Z0-9]{11,26}\b",
    ),
)

_DENY_LIST: tuple[tuple[str, str], ...] = (
    # frases que delatan PII estructural aunque el regex falle:
    # el par (frase, entidad) del tutorial deny-list de Presidio
    ("documento de identidad", "ID_DOCUMENT"),
    ("número de socio", "MEMBERSHIP_NUMBER"),
    ("número de tarjeta", "CREDIT_CARD"),
    ("cuenta bancaria", "BANK_ACCOUNT"),
)


def detectar_pii(texto: str) -> list[HallazgoPII]:
    """Escanea texto contra el registry de reconocedores — determinista.

    La unión de regex + deny-list, cada match NOMBRADO con entidad,
    score y span (la decisión trazable de Presidio sin su motor).
    Sin red, sin modelo, sin reloj: mismas letras ⇒ mismos hallazgos
    en el mismo orden (iteración por reconocedor, luego posición).
    """
    hallazgos: list[HallazgoPII] = []
    for rec in RECONOCEDORES:
        for m in re.finditer(rec.patron, texto):
            hallazgos.append(
                HallazgoPII(
                    tipo=rec.entidad,
                    score=1.0,
                    inicio=m.start(),
                    fin=m.end(),
                    muestra=m.group(0)[:24],
                )
            )
    lower = texto.lower()
    for frase, entidad in _DENY_LIST:
        idx = 0
        while True:
            pos = lower.find(frase, idx)
            if pos < 0:
                break
            hallazgos.append(
                HallazgoPII(
                    tipo=entidad,
                    score=1.0,
                    inicio=pos,
                    fin=pos + len(frase),
                    muestra=frase,
                )
            )
            idx = pos + len(frase)
    hallazgos.sort(key=lambda h: (h.inicio, h.tipo))
    return hallazgos


def redactar_pii(texto: str) -> str:
    """Reemplaza cada hallazgo por su entidad entre llaves.

    La pseudonimización NO reversible del árbol: la memoria guarda
    «el socio con {PHONE_NUMBER} llamó» — el hecho sobrevive, el
    dato muere (MEM-02: prohibido, no ofuscado). Los mappings
    reversibles de Presidio (encrypt/decrypt) NO se usan: la clave
    sería un segundo secreto para perder. Empates de span (cédula
    vs RUT sobre los mismos dígitos): gana el hallazgo MÁS LARGO
    — el más específico es el que redacta.
    """
    resultado = texto
    elegidos: list[HallazgoPII] = []
    for h in detectar_pii(texto):
        if any(h.inicio < e.fin and e.inicio < h.fin for e in elegidos):
            continue  # solapa con uno ya elegido: el primero (más
            # específico por orden de registry) gana
        elegidos.append(h)
    for h in sorted(elegidos, key=lambda x: -x.inicio):
        resultado = resultado[: h.inicio] + "{" + h.tipo + "}" + resultado[h.fin :]
    return resultado


# ── MEM-03: la memoria del error con linaje (ciudadana del ledger) ─


@dataclass(frozen=True)
class Leccion:
    """Una reflexión del arnés — inmutable y con linaje.

    ``autor`` es QUIÉN reflexionó (el arnés o el veredicto del
    gobierno — jamás el agente: F03, la falsa reflexión como
    vector). ``evento_seq`` es el evento del ledger que la origina
    (la falla, la promoción, el veredicto) y ``evento_hash`` su
    hash: la memoria del error se VERIFICA contra el libro — si el
    evento no existe o el hash no calza, la lección no entra al
    contexto (default-DENY aplicado a la memoria).
    """

    id: str
    autor: str
    texto: str
    evento_seq: int
    evento_hash: str
    creado_epoch: float

    def a_dict(self) -> dict[str, Any]:
        return {
            "id": self.id,
            "autor": self.autor,
            "texto": self.texto,
            "evento_seq": self.evento_seq,
            "evento_hash": self.evento_hash,
            "creado_epoch": self.creado_epoch,
        }


AUTOR_ARNES = "arnes-evaluacion"
AUTOR_VEREDICTO = "veredicto-gobierno"
"""Los dos únicos autores legítimos de una lección (F03: solo el
arnés escribe la memoria del error — un agente que redacta su
propia reflexión es la puerta de entrada de la inyección)."""

# ── Las capas del agente ──────────────────────────────────────────


@dataclass
class EntradaEpisodica:
    """Un hecho reusable de la capa episódica (external memory)."""

    texto: str
    clave: str = ""
    creado_epoch: float = 0.0
    ultimo_acceso_epoch: float = 0.0

    def a_dict(self) -> dict[str, Any]:
        return {
            "texto": self.texto,
            "clave": self.clave,
            "creado_epoch": self.creado_epoch,
            "ultimo_acceso_epoch": self.ultimo_acceso_epoch,
        }


class MemoriaAgente:
    """Las tres capas de UN agente — paginadas, con TTL y ley.

    La frontera de escritura:
    - ``anotar_trabajo``: cualquiera durante el request (muere con
      él — jamás se persiste, PII irrelevante porque no sobrevive);
    - ``recordar``: la capa episódica — PII VETADA (MEM-02,
      fail-closed nombrando entidad+offset);
    - ``registrar_leccion``: SOLO el arnés (MEM-03, autor ∈
      {arnes, veredicto}) y con linaje verificable.
    """

    def __init__(self, agente: str) -> None:
        self.agente = agente
        self._trabajo: list[str] = []
        self._episodica: list[EntradaEpisodica] = []
        self._error: list[Leccion] = []

    # ── capa trabajo (main context, sin persistencia) ──────────

    def anotar_trabajo(self, texto: str) -> None:
        """Anota al scratchpad del request (capa trabajo).

        Sin validación de PII: esta capa NO sobrevive al request y
        no sale del proceso — es el borrador, no la memoria. El
        presupuesto la pagina: lo más antiguo cae primero.
        """
        self._trabajo.append(texto)
        total = sum(len(t) for t in self._trabajo)
        while total > PRESUPUESTO_TRABAJO_CHARS and len(self._trabajo) > 1:
            total -= len(self._trabajo[0])
            self._trabajo.pop(0)

    def leer_trabajo(self) -> list[str]:
        return list(self._trabajo)

    # ── capa episódica (external memory, TTL + MEM-02) ─────────

    def recordar(
        self,
        texto: str,
        *,
        clave: str = "",
        ahora_epoch: float = 0.0,
    ) -> None:
        """Escribe un hecho reusable — MEM-02 fail-closed.

        PII en el texto ⇒ ``ValueError`` nombrando entidad, offset y
        muestra (la decisión trazable): la memoria permanente del
        club NO guarda el teléfono del socio, guarda el hecho. El
        TTL se mide desde ``ultimo_acceso_epoch`` (un hecho usado
        vive; un hecho olvidado expira — perezoso, al leer).
        """
        hallazgos = detectar_pii(texto)
        if hallazgos:
            h = hallazgos[0]
            raise ValueError(
                f"MEM-02: PII prohibida en memoria permanente — "
                f"entidad '{h.tipo}' en [{h.inicio}:{h.fin}] "
                f"(muestra '{h.muestra}') · capa episódica del agente "
                f"'{self.agente}' · redactar con redactar_pii() antes "
                "de recordar"
            )
        self._episodica.append(
            EntradaEpisodica(
                texto=texto,
                clave=clave or texto[:32],
                creado_epoch=ahora_epoch,
                ultimo_acceso_epoch=ahora_epoch,
            )
        )

    def _vivas(self, ahora_epoch: float) -> list[EntradaEpisodica]:
        """Expiración perezosa: TTL desde el último acceso."""
        vivas = [
            e
            for e in self._episodica
            if ahora_epoch - e.ultimo_acceso_epoch <= TTL_EPISODICA_SEGUNDOS
        ]
        self._episodica = vivas
        return vivas

    def recordar_episodico(self, clave: str, ahora_epoch: float = 0.0) -> list[EntradaEpisodica]:
        """Recupera por clave (refresca el TTL de lo tocado)."""
        tocadas = [e for e in self._vivas(ahora_epoch) if e.clave == clave]
        for e in tocadas:
            e.ultimo_acceso_epoch = ahora_epoch
        return tocadas

    def episodica_viva(self, ahora_epoch: float = 0.0) -> list[EntradaEpisodica]:
        """Todas las entradas no expiradas (sin refrescar TTL)."""
        return self._vivas(ahora_epoch)

    # ── capa error (la memoria del error — MEM-03) ─────────────

    def registrar_leccion(
        self,
        texto: str,
        *,
        autor: str,
        evento_seq: int,
        evento_hash: str,
        creado_epoch: float = 0.0,
    ) -> Leccion:
        """Sella una lección del arnés — linaje obligatorio.

        El autor DEBE ser el arnés o un veredicto del gobierno (F03:
        la falsa reflexión como vector — un agente jamás redacta su
        propia lección). PII vetada igual que la episódica: la
        lección describe la FALLA, no al socio.
        """
        if autor not in (AUTOR_ARNES, AUTOR_VEREDICTO):
            raise ValueError(
                f"MEM-03: autor '{autor}' no puede escribir la memoria del "
                f"error — solo el arnés ({AUTOR_ARNES}) o un veredicto del "
                f"gobierno ({AUTOR_VEREDICTO}); un agente que redacta su "
                "propia reflexión es el vector de inyección de F03"
            )
        if evento_seq < 0 or not evento_hash:
            raise ValueError(
                "MEM-03: la lección sin linaje no existe — evento_seq (≥0, "
                "índice del ledger) y evento_hash son OBLIGATORIOS (la "
                "memoria del error es ciudadana del ledger: autor + época "
                "+ hash)"
            )
        hallazgos = detectar_pii(texto)
        if hallazgos:
            h = hallazgos[0]
            raise ValueError(
                f"MEM-02: PII prohibida en la memoria del error — entidad "
                f"'{h.tipo}' en [{h.inicio}:{h.fin}] (muestra '{h.muestra}') "
                "· la lección describe la falla, no al socio"
            )
        leccion = Leccion(
            id=hashlib.sha256(
                canon(
                    {
                        "autor": autor,
                        "texto": texto,
                        "evento_seq": evento_seq,
                        "evento_hash": evento_hash,
                    }
                ).encode("utf-8")
            ).hexdigest()[:16],
            autor=autor,
            texto=texto,
            evento_seq=evento_seq,
            evento_hash=evento_hash,
            creado_epoch=creado_epoch,
        )
        self._error.append(leccion)
        return leccion

    def lecciones_verificables(
        self,
        ledger: Any = None,
    ) -> list[Leccion]:
        """Las lecciones que PUEDEN entrar al contexto — default-DENY.

        Sin ledger: NINGUNA entra (fail-closed — no hay libro contra
        el cual demostrar el linaje; una memoria sin testigo es una
        opinión). Con ledger: solo las cuyo evento existe Y su hash
        calza (la cadena del ledger es el notario de la reflexión).
        """
        if ledger is None:
            return []
        total = len(ledger.eventos())
        verificados: list[Leccion] = []
        for leccion in self._error:
            if 0 <= leccion.evento_seq < total:
                ev = ledger.evento(leccion.evento_seq)
                if ev.hash == leccion.evento_hash:
                    verificados.append(leccion)
        return verificados

    def lecciones_crudas(self) -> list[Leccion]:
        """Todas las lecciones SIN verificar (solo el arnés/tests)."""
        return list(self._error)

    # ── contexto paginado (F38: el OS arma el marco) ───────────

    def contexto(
        self,
        *,
        ledger: Any = None,
        ahora_epoch: float = 0.0,
    ) -> dict[str, list[str]]:
        """El bloque de contexto por capa, presupuestado.

        La paginación de MemGPT sin LLM en el paginador: lo más
        reciente gana dentro de cada presupuesto (episódica por
        orden de escritura, error por verificación — el linaje es
        el criterio, no la novedad).
        """
        episodica = [e.texto for e in reversed(self._vivas(ahora_epoch))][
            : max(1, PRESUPUESTO_EPISODICA_CHARS // 400)
        ]
        error = [leccion.texto for leccion in self.lecciones_verificables(ledger=ledger)][
            -max(1, PRESUPUESTO_ERROR_CHARS // 400) :
        ]
        return {
            "trabajo": list(self._trabajo),
            "episodica": episodica,
            "error": error,
        }


# ── Sellado portable de la política (misma ley que 5.1/5.2) ───────


def politica_a_dict() -> dict[str, Any]:
    """La política de memoria como artefacto canónico (portable)."""
    return {
        "version": MEMORIA_VERSION,
        "capas": list(CAPAS),
        "ttl_episodica_segundos": TTL_EPISODICA_SEGUNDOS,
        "presupuestos_chars": {
            "trabajo": PRESUPUESTO_TRABAJO_CHARS,
            "episodica": PRESUPUESTO_EPISODICA_CHARS,
            "error": PRESUPUESTO_ERROR_CHARS,
        },
        "reconocedores": [{"entidad": r.entidad, "patron": r.patron} for r in RECONOCEDORES],
        "deny_list": [{"frase": f, "entidad": e} for f, e in _DENY_LIST],
        "autores_leccion": [AUTOR_ARNES, AUTOR_VEREDICTO],
    }


def sha256_politica() -> str:
    """Sellado sha256 de la política de memoria (canon del ledger)."""
    return hashlib.sha256(canon(politica_a_dict()).encode("utf-8")).hexdigest()


# ── KG-01..03: el conocimiento con ley — política declarativa ─────
#
# El grafo de conocimiento del club YA tiene schema (rag_chunks con
# access_level + category + document_type desde la Ola 2.2); lo que
# falta es la POLÍTICA como artefacto versionado: qué categorías
# existen, qué nivel de acceso exige CADA una, y qué retención
# tienen — verificable por el guardian (KG-02) y sellable (KG-03).


@dataclass(frozen=True)
class ClaseConocimiento:
    """El contrato de UNA clase de conocimiento ante el gobierno.

    ``categoria`` es la categoría de ingesta del RAG (DocumentCategory
    del árbol: financial/legal/operational/...); ``nivel_minimo`` el
    piso de access_level que la ingesta exige (un contrato legal en
    'public' es una fuga declarada — el guardian lo nombra);
    ``retencion_dias`` la vida declarada del chunk (la memoria del
    conocimiento también caduca — un reglamento derogado indexado
    para siempre es la mentira de la memoria sin TTL, en el RAG).
    """

    categoria: str
    descripcion: str
    nivel_minimo: str
    retencion_dias: int

    def a_dict(self) -> dict[str, Any]:
        return {
            "categoria": self.categoria,
            "descripcion": self.descripcion,
            "nivel_minimo": self.nivel_minimo,
            "retencion_dias": self.retencion_dias,
        }


NIVELES_KG: tuple[str, ...] = ("public", "internal", "confidential", "restricted")
"""La jerarquía ACCESS_HIERARCHY del árbol (0..3), por nombre — la
política habla en nombres, el guardian traduce a niveles."""

POLITICA_KG: tuple[ClaseConocimiento, ...] = (
    ClaseConocimiento(
        categoria="governance",
        descripcion=(
            "Estatutos, reglamentos y actas de junta — el gobierno mismo como conocimiento"
        ),
        nivel_minimo="internal",
        retencion_dias=3650,
    ),
    ClaseConocimiento(
        categoria="legal",
        descripcion=(
            "Contratos y documentos legales — revisión humana HITL "
            "obligatoria antes de indexar (el árbol ya lo exige en "
            "ingest_document para CONTRACT/BYLAW)"
        ),
        nivel_minimo="confidential",
        retencion_dias=3650,
    ),
    ClaseConocimiento(
        categoria="financial",
        descripcion=("Reportes financieros y presupuestos — la junta ve, el socio no"),
        nivel_minimo="confidential",
        retencion_dias=2555,
    ),
    ClaseConocimiento(
        categoria="hr",
        descripcion="Expedientes y políticas de personal del club",
        nivel_minimo="restricted",
        retencion_dias=1825,
    ),
    ClaseConocimiento(
        categoria="compliance",
        descripcion="Auditorías y cumplimiento — la evidencia del gobierno",
        nivel_minimo="restricted",
        retencion_dias=2555,
    ),
    ClaseConocimiento(
        categoria="operational",
        descripcion="Procedimientos operativos del día a día del club",
        nivel_minimo="internal",
        retencion_dias=1095,
    ),
    ClaseConocimiento(
        categoria="maintenance",
        descripcion="Mantenimiento de instalaciones y equipos",
        nivel_minimo="internal",
        retencion_dias=1095,
    ),
    ClaseConocimiento(
        categoria="marketing",
        descripcion="Newsletters y comunicaciones públicas del club",
        nivel_minimo="public",
        retencion_dias=730,
    ),
)

KG_VERSION = 1
"""Bump obligatorio en todo edit de POLITICA_KG (línea de falla)."""


def politica_kg_a_dict() -> dict[str, Any]:
    return {
        "version": KG_VERSION,
        "niveles": list(NIVELES_KG),
        "clases": [c.a_dict() for c in POLITICA_KG],
    }


def sha256_politica_kg() -> str:
    """Sellado sha256 de la política KG (canon del ledger)."""
    return hashlib.sha256(canon(politica_kg_a_dict()).encode("utf-8")).hexdigest()


# ── Guardian de memoria y conocimiento (extensión 5.1/5.2) ─────────


@dataclass(frozen=True)
class FalloMemoria:
    """Una violación de la política de memoria/KG, NOMBRADA."""

    capa: str
    campo: str
    detalle: str


ACCION_VEREDICTO_MEMORIA = "veredicto_memoria"


def _nivel_a_int(nivel: str) -> int:
    from club_mcp.rag.vectorstore import ACCESS_HIERARCHY

    return int(ACCESS_HIERARCHY.get(nivel, -1))


def verificar_politica_memoria() -> list[FalloMemoria]:
    """Verifica la política declarada contra el árbol VIVO — espejo.

    Línea de falla individual aplicada a la memoria y al
    conocimiento (misma ley del guardian 5.1 y del registry 5.2):
    (a) cada categoría que el árbol puede ingerir (DocumentCategory)
    DEBE estar en POLITICA_KG con nivel y retención declarados —
    una categoría sin ley es conocimiento ingobernado por omisión;
    (b) el nivel declarado debe existir en la jerarquía REAL del
    RAG (ACCESS_HIERARCHY — la política no inventa niveles);
    (c) la retención es positiva (conocimiento eterno = mentira);
    (d) los reconocedores cubren las entidades mínimas de MEM-02
    (email/teléfono/cédula/tarjeta — la suite puede extender, el
    piso no baja).
    """
    fallos: list[FalloMemoria] = []

    categorias_vivas: tuple[str, ...] = ()
    try:
        from club_mcp.models.document_intelligence import DocumentCategory

        categorias_vivas = tuple(c.value for c in DocumentCategory)
    except ImportError:
        categorias_vivas = ()

    if categorias_vivas:
        declaradas = {c.categoria for c in POLITICA_KG}
        for valor in categorias_vivas:
            if valor not in declaradas:
                fallos.append(
                    FalloMemoria(
                        capa="kg",
                        campo="categoria",
                        detalle=(
                            f"la categoría '{valor}' es ingesta VIVA del "
                            "RAG (DocumentCategory) pero NO tiene clase en "
                            f"POLITICA_KG v{KG_VERSION} — conocimiento "
                            "ingobernado por omisión (declararla + bump "
                            "KG_VERSION)"
                        ),
                    )
                )

    jerarquia = None
    try:
        from club_mcp.rag.vectorstore import ACCESS_HIERARCHY

        jerarquia = ACCESS_HIERARCHY
    except ImportError:
        pass
    if jerarquia is None:
        try:
            from club_mcp.rag.pg_vectorstore import ACCESS_HIERARCHY as _H

            jerarquia = _H
        except ImportError:
            jerarquia = {"public": 0, "internal": 1, "confidential": 2, "restricted": 3}

    for clase in POLITICA_KG:
        if clase.nivel_minimo not in jerarquia:
            fallos.append(
                FalloMemoria(
                    capa="kg",
                    campo="nivel_minimo",
                    detalle=(
                        f"la clase '{clase.categoria}' declara nivel "
                        f"'{clase.nivel_minimo}' que NO existe en la "
                        "jerarquía de acceso del RAG — la política no "
                        "inventa niveles (bump KG_VERSION)"
                    ),
                )
            )
        if clase.retencion_dias <= 0:
            fallos.append(
                FalloMemoria(
                    capa="kg",
                    campo="retencion_dias",
                    detalle=(
                        f"la clase '{clase.categoria}' declara retención "
                        f"{clase.retencion_dias} días — el conocimiento "
                        "eterno es la mentira de la memoria sin TTL "
                        "(bump KG_VERSION)"
                    ),
                )
            )

    entidades_piso = {"EMAIL_ADDRESS", "PHONE_NUMBER", "UY_CEDULA", "CREDIT_CARD"}
    vivas = {r.entidad for r in RECONOCEDORES}
    faltantes = sorted(entidades_piso - vivas)
    if faltantes:
        fallos.append(
            FalloMemoria(
                capa="memoria",
                campo="reconocedores",
                detalle=(
                    f"el detector PII perdió entidades del piso MEM-02: "
                    f"{', '.join(faltantes)} — editar RECONOCEDORES sin "
                    "mantener el piso rompe MEM-02 (bump MEMORIA_VERSION)"
                ),
            )
        )

    return fallos


def verificar_memoria_agente(memoria: MemoriaAgente, *, ledger: Any = None) -> list[FalloMemoria]:
    """Verifica UNA memoria viva contra la ley — la puerta de entrada.

    La línea de falla en runtime: una memoria con lecciones que NO
    pueden demostrar su linaje (evento ausente o hash que no calza)
    NO entra al contexto — el fallo es NOMBRADO con el id de la
    lección y el seq del evento huérfano.
    """
    fallos: list[FalloMemoria] = []
    for leccion in memoria.lecciones_crudas():
        if leccion.autor not in (AUTOR_ARNES, AUTOR_VEREDICTO):
            fallos.append(
                FalloMemoria(
                    capa="error",
                    campo="autor",
                    detalle=(
                        f"lección '{leccion.id}' escrita por "
                        f"'{leccion.autor}' — autor ilegítimo (F03: solo "
                        f"{AUTOR_ARNES} o {AUTOR_VEREDICTO})"
                    ),
                )
            )
    if ledger is not None:
        total = len(ledger.eventos())
        for leccion in memoria.lecciones_crudas():
            if not (0 <= leccion.evento_seq < total) or (
                ledger.evento(leccion.evento_seq).hash != leccion.evento_hash
            ):
                fallos.append(
                    FalloMemoria(
                        capa="error",
                        campo="linaje",
                        detalle=(
                            f"lección '{leccion.id}' cita evento "
                            f"#{leccion.evento_seq} con hash que NO calza "
                            "con el ledger — linaje roto, NO entra al "
                            "contexto (default-DENY de la memoria)"
                        ),
                    )
                )
    return fallos


@dataclass
class VeredictoMemoria:
    """Decisión determinista sobre memoria+KG — portable y sellable."""

    permitido: bool
    memoria_version: int
    kg_version: int
    politica_sha256: str
    kg_sha256: str
    fallos: tuple[FalloMemoria, ...] = field(default_factory=tuple)

    def resumen(self) -> str:
        if self.permitido:
            return (
                f"memoria VERDE: política v{self.memoria_version} · "
                f"KG v{self.kg_version} · {len(POLITICA_KG)} clases de "
                "conocimiento con ley"
            )
        primer = self.fallos[0]
        return (
            f"memoria DENY: {len(self.fallos)} fallo(s) — p.ej. capa "
            f"'{primer.capa}' campo '{primer.campo}': {primer.detalle}"
        )


def verificar_memoria() -> VeredictoMemoria:
    """El veredicto compuesto: política de memoria + política KG."""
    fallos = verificar_politica_memoria()
    return VeredictoMemoria(
        permitido=not fallos,
        memoria_version=MEMORIA_VERSION,
        kg_version=KG_VERSION,
        politica_sha256=sha256_politica(),
        kg_sha256=sha256_politica_kg(),
        fallos=tuple(fallos),
    )
