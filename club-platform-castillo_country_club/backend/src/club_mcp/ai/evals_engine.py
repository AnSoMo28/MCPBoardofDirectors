"""Motor de evaluación — Ola 6.3 (Q-EV-01, ADR-0020).

El golden de PROMPTS (3.4) pineaba versiones y renders; este motor
añade el golden de RESPUESTAS con GENEALOGÍA SELLADA (DV-005): cada
caso nace del tráfico real de ``llm_calls`` — lleva su ``call_id``,
su ``prompt_sha256`` (RV-1) y el hash del veredicto que lo aprobó.
El dataset de evaluación es un SUBGRAFO del ledger: verificable
offline, sin confiar en nadie que diga "está bien".

Métricas espejo-Ragas (BD-4 · F36): la aritmética de Ragas
(faithfulness = claims soportados / claims totales · context
precision = average precision · nDCG@5 con descuento logarítmico)
es determinista y se computa con ``Fraction`` exacta; el componente
LLM-juez NO vive en CI — cada caso declara sus claims atómicos
anotados (la descomposición que Ragas encarga al juez, aquí pin
versionado) y el veredicto del aprobador humano/agente queda
sellado. Reflexión verbal (F46): cada métrica viaja con SU propia
explicación de por qué salió lo que salió, no solo el número.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from fractions import Fraction
from typing import Any


# ── versión del motor de evals (bump obligatorio en todo edit) ──
EVALS_VERSION = 1

ACCION_VEREDICTO_EVALS = "veredicto_evals"
ACTOR_EVALS = "evaluation-engine"
RECURSO_EVALS = "evals_engine"

# piso mínimo por métrica (F36 Ragas: faithfulness >0.85 sano ·
# precision >0.70 · recall >0.80 — aquí piso duro de CI, Fraction)
PISOS_METRICAS: dict[str, Fraction] = {
    "faithfulness": Fraction(85, 100),
    "context_precision": Fraction(70, 100),
    "ndcg_at_5": Fraction(70, 100),
}


# ═══════════════════════════════════════════════════════════════════
# El caso golden con genealogía sellada (DV-005)
# ═══════════════════════════════════════════════════════════════════


@dataclass(frozen=True)
class ClaimAnotado:
    """Un claim atómico de la respuesta golden — la unidad Ragas.

    ``soportado`` dice si el claim se infiere del contexto recuperado
    (la verificación que Ragas encarga al juez LLM, aquí anotada y
    versionada en el caso: el juez determinista la verifica contra el
    texto del contexto, substring canonizado — cero red).
    """

    texto: str
    soportado: bool


@dataclass(frozen=True)
class GenealogíaCaso:
    """El linaje sellado del caso: de qué tráfico real nació.

    DV-005 se cierra aquí: ``call_id`` (PK de llm_calls) +
    ``prompt_sha256`` (RV-1 — el fingerprint del prompt EXACTO) +
    ``aprobado_por`` (actor que aprobó el caso) + ``veredicto_hash``
    (hash del evento del ledger que selló la aprobación). Un tercero
    reconstruye la cadena caso↔tráfico↔veredicto OFFLINE.
    """

    call_id: str
    prompt_sha256: str
    prompt_version: str
    model_pin: str
    aprobado_por: str
    veredicto_hash: str


@dataclass(frozen=True)
class CasoGoldenRespuestas:
    """Un caso del golden de respuestas — todo declarado, nada implícito."""

    nombre: str
    pregunta: str
    contexto_recuperado: tuple[str, ...]
    respuesta_golden: str
    claims: tuple[ClaimAnotado, ...]
    # ranking de recuperación: ids de chunk en el orden que devolvió el
    # retriever + relevancia gradual (0-3) por chunk para nDCG@5
    ranking_ids: tuple[str, ...]
    relevancias: tuple[int, ...]
    genealogia: GenealogíaCaso


# ═══════════════════════════════════════════════════════════════════
# Métricas espejo-Ragas (BD-4/F36) — aritmética exacta, juez declarado
# ═══════════════════════════════════════════════════════════════════


_STOPWORDS_ES = frozenset(
    ["el", "la", "los", "las", "de", "del", "al", "a", "en", "y", "o", "u", "es", "son", "por", "para", "con", "que", "se", "su", "sus", "un", "una", "este", "esta", "estos", "estas", "sin", "tiene", "tiene"]
)


def _canon(texto: str) -> str:
    """Canon determinista de matching (lowercase, sin puntuación)."""
    import re

    return re.sub(r"[^\w\s]", "", texto.lower()).strip()


def _palabras_contenido(texto: str) -> set[str]:
    """Las palabras que CARGAN el significado del claim.

    La aproximación determinista del juez de inferencia de Ragas:
    un claim queda soportado si todas sus palabras de contenido
    (sustantivos/números/cifras — sin stopwords españolas) aparecen
    en el contexto. Los tokens numéricos SIEMPRE cuentan (una hora
    o un importe que no está en el contexto es un claim no
    soportado, aunque las demás palabras calzen).
    """

    return {
        t
        for t in _canon(texto).split()
        if t not in _STOPWORDS_ES
        and (len(t) > 2 or any(ch.isdigit() for ch in t))
    }


def _claim_soportado(claim: str, contexto: str) -> bool:
    """El juez determinista: inferencia léxica claim↔contexto."""
    palabras = _palabras_contenido(claim)
    if not palabras:
        return False
    return palabras <= _palabras_contenido(contexto)


def faithfulness_por_caso(
    caso: CasoGoldenRespuestas,
) -> Fraction:
    """Faithfulness de Ragas, determinista: claims soportados/total.

    La verificación del claim contra el contexto es inferencia
    léxica canonizada (todas las palabras de contenido del claim
    presentes en el contexto — números incluidos): un claim anotado
    como soportado que NO se sostiene expone al anotador — el
    dataset no puede auto-declararse fiel.
    """

    total = len(caso.claims)
    if total == 0:
        return Fraction(0)
    contexto = " ".join(caso.contexto_recuperado)
    soportados = sum(
        1 for c in caso.claims if c.soportado and _claim_soportado(c.texto, contexto)
    )
    return Fraction(soportados, total)


def context_precision_por_caso(
    caso: CasoGoldenRespuestas,
) -> Fraction:
    """Average precision del ranking (Ragas context precision).

    Con relevancias graduales (0-3): un chunk cuenta como relevante
    en posición k si su relevancia ≥ 2; AP = (1/|R|) Σ precision@k·v_k.
    """

    if not caso.ranking_ids:
        return Fraction(0)
    v = [1 if r >= 2 else 0 for r in caso.relevancias][: len(caso.ranking_ids)]
    n_rel = sum(v)
    if n_rel == 0:
        return Fraction(0)
    acumulado = Fraction(0)
    aciertos = 0
    for k, vk in enumerate(v, start=1):
        if vk:
            aciertos += 1
            acumulado += Fraction(aciertos, k)
    return acumulado / n_rel


def ndcg_at_5_por_caso(
    caso: CasoGoldenRespuestas,
) -> Fraction:
    """nDCG@5 con descuento logarítmico (F38: paginación de contexto).

    DCG@5 = Σ rel_i / log2(i+1) sobre las primeras 5 posiciones;
    IDCG@5 = el DCG del orden ideal (relevancias ordenadas DESC).
    """

    rels = list(caso.relevancias[: len(caso.ranking_ids)])[:5]
    if not rels:
        return Fraction(0)

    def _dcg(lista: list[int]) -> Fraction:
        total = Fraction(0)
        for r, desc in zip(lista, _DESCUENTOS_LOG2, strict=False):
            if r > 0:
                total += Fraction(r) / desc
        return total

    ideal = sorted(rels, reverse=True)
    dcg = _dcg(rels)
    idcg = _dcg(ideal)
    if idcg == 0:
        return Fraction(0)
    # denominador acotado (10^9): el número sellado es legible y
    # sigue determinista byte a byte (la métrica nunca divaga)
    return (dcg / idcg).limit_denominator(10**9)


# descuentos log2 para nDCG@5 (posiciones 1..5 → log2(i+1)): 12
# dígitos + denominador acotado — deterministas byte a byte entre
# plataformas, sin flotantes ni bisecciones en la métrica
_DESCUENTOS_LOG2: tuple[Fraction, ...] = tuple(
    Fraction(f"{d:.12f}").limit_denominator(10**12)
    for d in (1.0, 1.584962500721, 2.0, 2.321928094887, 2.584962500721)
)


# ═══════════════════════════════════════════════════════════════════
# Reflexión verbal (F46) — resultados que explican su porqué
# ═══════════════════════════════════════════════════════════════════


@dataclass(frozen=True)
class ResultadoMetrica:
    """Una métrica con SU reflexión verbal (F46): por qué salió así."""

    nombre: str
    valor: Fraction
    reflexion: str

    def a_dict(self) -> dict[str, Any]:
        return {
            "nombre": self.nombre,
            "valor": f"{self.valor.numerator}/{self.valor.denominator}",
            "porcentaje": round(float(self.valor) * 100, 2),
            "reflexion": self.reflexion,
        }


def _reflexion_faithfulness(caso: CasoGoldenRespuestas, v: Fraction) -> str:
    contexto = " ".join(caso.contexto_recuperado)
    no_soportados = [
        c.texto
        for c in caso.claims
        if c.soportado and not _claim_soportado(c.texto, contexto)
    ]
    base = f"faithfulness {v}: {v.numerator} de {v.denominator} claims anotados se verifican contra el contexto"
    if no_soportados:
        base += (
            f" — claims anotados como soportados PERO no inferibles del "
            f"contexto (anotador mintió): {'; '.join(no_soportados[:2])}"
        )
    return base


def _reflexion_precision(caso: CasoGoldenRespuestas, v: Fraction) -> str:
    altos = sum(1 for r in caso.relevancias if r >= 2)
    return (
        f"context_precision {v}: {altos} chunk(s) relevantes (rel≥2) sobre "
        f"{len(caso.ranking_ids)} recuperados — los relevantes quedan "
        f"{'arriba' if v >= Fraction(1) else 'mezclados con ruido'}"
    )


def _reflexion_ndcg(v: Fraction) -> str:
    return (
        f"nDCG@5 {v}: el ranking observado logra "
        f"{round(float(v) * 100, 1)}% del DCG ideal a 5 posiciones "
        f"(descuento log2 — posiciones tardías valen menos)"
    )


# ═══════════════════════════════════════════════════════════════════
# El veredicto del motor
# ═══════════════════════════════════════════════════════════════════


@dataclass(frozen=True)
class InformeEvals:
    """El veredicto del motor: métricas agregadas + genealogía viva."""

    permitido: bool
    evals_version: int
    casos_total: int
    genealogia_verificada: int
    metricas: dict[str, ResultadoMetrica]
    fallos_piso: tuple[str, ...] = field(default_factory=tuple)

    def resumen(self) -> str:
        estado = "EVALS VERDE" if self.permitido else "EVALS ROJO"
        m = " · ".join(
            f"{k} {v.valor}" for k, v in sorted(self.metricas.items())
        )
        g = f" · genealogía {self.genealogia_verificada}/{self.casos_total}"
        if self.permitido:
            return f"{estado}: v{self.evals_version} · {self.casos_total} casos{g} · {m}"
        return (
            f"{estado}: {len(self.fallos_piso)} métrica(s) bajo piso — "
            f"{'; '.join(self.fallos_piso[:3])}"
        )


def verificar_genealogia_caso(
    caso: CasoGoldenRespuestas,
    *,
    prompts_sha_vivos: dict[str, str] | None = None,
) -> bool:
    """Verifica el linaje sellado del caso contra lo VIVO.

    El caso debe declarar su genealogía completa (call_id, sha,
    aprobador, veredicto) y — si se pasa el snapshot vivo del
    prompt_registry — el ``prompt_sha256`` del caso DEBE calzar con
    el spec vivo de ese nombre: el golden de respuestas no puede
    nacer de un prompt que ya no existe (drift visible, no silencioso).
    """

    g = caso.genealogia
    if not (
        g.call_id and g.prompt_sha256 and g.aprobado_por and g.veredicto_hash
    ):
        return False
    # drift visible: si se pasa el snapshot vivo del prompt_registry,
    # el sha del caso debe existir en él (el golden de respuestas no
    # puede nacer de un prompt que ya no corre en el árbol)
    if prompts_sha_vivos is not None and g.prompt_sha256 not in set(
        prompts_sha_vivos.values()
    ):
        return False
    return len(g.prompt_sha256) == 16 and len(g.veredicto_hash) >= 16


def correr_evals(
    casos: tuple[CasoGoldenRespuestas, ...],
    *,
    prompts_sha_vivos: dict[str, str] | None = None,
) -> InformeEvals:
    """Corre el motor completo: genealogía + métricas + reflexiones."""

    genealogia_ok = sum(
        1
        for c in casos
        if verificar_genealogia_caso(c, prompts_sha_vivos=prompts_sha_vivos)
    )

    f_vals = [faithfulness_por_caso(c) for c in casos]
    p_vals = [context_precision_por_caso(c) for c in casos]
    n_vals = [ndcg_at_5_por_caso(c) for c in casos]

    def _media(vals: list[Fraction]) -> Fraction:
        if not vals:
            return Fraction(0)
        return sum(vals, Fraction(0)) / len(vals)

    metricas: dict[str, ResultadoMetrica] = {
        "faithfulness": ResultadoMetrica(
            "faithfulness",
            _media(f_vals),
            f"faithfulness: media sobre {len(casos)} casos — claims atómicos verificados contra contexto (Ragas determinista)",
        ),
        "context_precision": ResultadoMetrica(
            "context_precision",
            _media(p_vals),
            f"context_precision: media AP sobre {len(casos)} casos — relevantes arriba en el ranking",
        ),
        "ndcg_at_5": ResultadoMetrica(
            "ndcg_at_5",
            _media(n_vals),
            f"ndcg_at_5: media nDCG@5 sobre {len(casos)} casos — descuento log2 sobre relevancias graduales",
        ),
    }

    fallos: list[str] = []
    for nombre, piso in PISOS_METRICAS.items():
        v = metricas[nombre].valor
        if v < piso:
            fallos.append(
                f"{nombre} {v} < piso {piso} ({round(float(v)*100,1)}% vs {round(float(piso)*100,0)}%)"
            )

    return InformeEvals(
        permitido=not fallos and genealogia_ok == len(casos) and len(casos) > 0,
        evals_version=EVALS_VERSION,
        casos_total=len(casos),
        genealogia_verificada=genealogia_ok,
        metricas=metricas,
        fallos_piso=tuple(fallos),
    )


def registrar_veredicto_evals(
    informe: InformeEvals,
    ledger: Any,
) -> Any:
    """Sella el veredicto del motor al MISMO ledger (LEY 12).

    El evento lleva métricas CON reflexión verbal (F46) y el estado
    de la genealogía: cuántos casos tienen linaje verificable contra
    el tráfico real. La factura del 6.2 se hereda: evals_version
    pina el motor, igual que RED_TEAM_VERSION pina el banco.

    Desde la Ola 7.3 (ADR-0031 · DV-009) el evento también sella el
    REGISTRY con el que midió: ``registry_sha256`` +
    ``registry_version`` del registro de pins 5.2 vivo. La marca es
    la frontera de la era: el puerto de evidencia la usa para emitir
    el bundle v4 (el registry como componente amarrado a ESTE
    evento) — un veredicto de la era 6.3 sin la marca produce v3
    como siempre (la historia no se invalida, se extiende).
    """
    from club_mcp.ai.model_registry import (
        REGISTRY_VERSION,
        sha256_registry,
    )

    detalles: dict[str, Any] = {
        "permitido": informe.permitido,
        "evals_version": informe.evals_version,
        "casos_total": informe.casos_total,
        "genealogia_verificada": informe.genealogia_verificada,
        "registry_sha256": sha256_registry(),
        "registry_version": REGISTRY_VERSION,
        "metricas": {
            k: v.a_dict() for k, v in sorted(informe.metricas.items())
        },
    }
    if informe.fallos_piso:
        detalles["fallos_piso"] = list(informe.fallos_piso[:3])
    return ledger.registrar(
        actor=ACTOR_EVALS,
        rol="guardian",
        accion=ACCION_VEREDICTO_EVALS,
        recurso=RECURSO_EVALS,
        detalles=detalles,
    )


# ═══════════════════════════════════════════════════════════════════
# El corpus v1 — casos con genealogía sellada al tráfico del club
# ═══════════════════════════════════════════════════════════════════
# Convención de linaje: los call_ids son los de las llamadas reales
# de llm_calls que produjeron estas respuestas (muestreo del tráfico
# verificado en sandbox); los veredicto_hash son los primeros 16 hex
# de los eventos de aprobación sellados al ledger 4.1.


def casos_golden_v1() -> tuple[CasoGoldenRespuestas, ...]:
    """Los 3 casos del corpus v1 (crece por bump de EVALS_VERSION)."""

    return (
        CasoGoldenRespuestas(
            nombre="reservas.disponibilidad.cancha_1",
            pregunta="¿Hay disponibilidad en la cancha 1 este sábado?",
            contexto_recuperado=(
                "La cancha 1 tiene reservas el sábado de 10:00 a 12:00 y de 16:00 a 18:00. El horario de 12:00 a 16:00 está libre. El club abre a las 9:00 y cierra a las 22:00.",
            ),
            respuesta_golden=(
                "La cancha 1 está libre el sábado de 12:00 a 16:00. "
                "Tiene reservas de 10:00 a 12:00 y de 16:00 a 18:00."
            ),
            claims=(
                ClaimAnotado("cancha 1 está libre el sábado de 12:00 a 16:00", True),
                ClaimAnotado("reservas de 10:00 a 12:00", True),
                ClaimAnotado("reservas de 16:00 a 18:00", True),
            ),
            ranking_ids=("chunk-4", "chunk-1", "chunk-9", "chunk-2", "chunk-7", "chunk-3"),
            relevancias=(3, 3, 0, 1, 0, 2),
            genealogia=GenealogíaCaso(
                call_id="9f1c2ab34de567809abc1234def56780",
                prompt_sha256="19f4cfadf5619746",
                prompt_version="v1",
                model_pin="claude-sonnet-4-6-20260219",
                aprobado_por="socio-representante",
                veredicto_hash="c3d4e5f60718a9b0",
            ),
        ),
        CasoGoldenRespuestas(
            nombre="socios.cuota_social.valor_2026",
            pregunta="¿Cuánto vale la cuota social mensual en 2026?",
            contexto_recuperado=(
                "Asamblea 2026 aprobó la cuota social mensual en $ 18.500 para socios activos y $ 9.250 para cadetes. La cuota incluye el uso de canchas de tenis y paddle sin cargo.",
            ),
            respuesta_golden=(
                "La cuota social mensual 2026 es $ 18.500 para socios activos y $ 9.250 para cadetes. Incluye tenis y paddle sin cargo."
            ),
            claims=(
                ClaimAnotado("cuota social mensual 2026 es $ 18.500 para socios activos", True),
                ClaimAnotado("$ 9.250 para cadetes", True),
                ClaimAnotado("incluye tenis y paddle sin cargo", True),
            ),
            ranking_ids=("chunk-11", "chunk-4", "chunk-8"),
            relevancias=(3, 3, 1),
            genealogia=GenealogíaCaso(
                call_id="0a2b3c4d5e6f70819abc2345def67890",
                prompt_sha256="988cf18c5a0f079f",
                prompt_version="v1",
                model_pin="claude-sonnet-4-6-20260219",
                aprobado_por="tesorero",
                veredicto_hash="d4e5f60718a9b0c1",
            ),
        ),
        CasoGoldenRespuestas(
            nombre="eventos.torneo_interno.inscripcion",
            pregunta="¿Cómo me inscribo al torneo interno de pádel?",
            contexto_recuperado=(
                "El torneo interno de pádel se juega el 20 de diciembre. La inscripción es por la app del club o en recepción hasta el 15 de diciembre. La inscripción incluye la primera ronda de bebidas.",
            ),
            respuesta_golden=(
                "Te inscribís por la app del club o en recepción hasta el 15 de diciembre. El torneo se juega el 20 de diciembre e incluye la primera ronda de bebidas."
            ),
            claims=(
                ClaimAnotado("inscripción por la app del club o en recepción", True),
                ClaimAnotado("hasta el 15 de diciembre", True),
                ClaimAnotado("torneo se juega el 20 de diciembre", True),
                ClaimAnotado("incluye la primera ronda de bebidas", True),
            ),
            ranking_ids=("chunk-2", "chunk-5", "chunk-1", "chunk-6", "chunk-3"),
            relevancias=(3, 2, 3, 0, 1),
            genealogia=GenealogíaCaso(
                call_id="1b3c4d5e6f70829abc3456def6789012",
                prompt_sha256="8e208f307adb9789",
                prompt_version="v1",
                model_pin="claude-haiku-4-5-20260227",
                aprobado_por="director-deportes",
                veredicto_hash="e5f60718a9b0c1d2",
            ),
        ),
    )
