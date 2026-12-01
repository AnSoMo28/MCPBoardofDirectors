"""Skills operativas gobernadas — Ola 6.6 (Q-SK-01 · ADR-0023).

PISO (lo que la discusión de harness dejó al desnudo): el conocimiento
procedural del club —cómo se aplica un parche, cómo se responde a un
hit de red-team, cómo se rota un pin— vivía en la guía consolidada y en
conversaciones: legible por humanos, invisible para el gobierno. Un
auditor que pregunta «¿qué procedimientos podía ejecutar este sistema
cuando emitió ese veredicto?» no recibía artefacto, recibía una
carpeta de notas. Este módulo convierte los procedimientos en
CIUDADANOS DE PRIMERA CLASE del gobierno: archivos versionados con
hash, validados contra un índice vivo, atestados en el arranque.

ELEMENTO ÚNICO (LEY 12): los «skills» de 2026 (agent harnesses,
plugin runtimes) son cargables pero NO atestables — nadie puede
demostrar qué procedimientos tenía disponibles un agente en el momento
de una decisión. Acá las skills nacen GOBERNADAS desde el día uno: el
índice declara cada skill con su sha256; ``verificar_skills`` re-deriva
todo contra los archivos vivos (línea de falla individual: skill
faltante, mutada o sin ley); y el guardian de skills del ACTA DE
ARRANQUE (Ola 6.5) sella el sha del índice al ledger — la respuesta a
«¿qué sabía hacer?» viaja en el MISMO evento que «¿qué estaba
cargado?». Skills atestadas: el escalón que ningún harness del mercado
tiene.

POR QUÉ ARCHIVOS MARKDOWN Y NO CÓDIGO: una skill operativa es un
PROCEDIMIENTO (pasos, criterios de salida, responsable), no un
ejecutable. Markdown + front-matter versionado es auditable por un
humano Y verificable por una máquina — el runtime de plugins vendría
después y seria GOBERNADO por esta misma capa (un plugin sin skill
declarada = guardian DENY, doctrina default-DENY de la era).

REGLAS (no convenciones — las hace cumplir el tipo):
- El índice (skills/INDICE.json) es la LEY: declara las skills con
  version y sha256. El validador NO confía: re-calcula el sha de cada
  archivo vivo y lo compara. Skill mutada sin bump = DENY nombrado.
- Determinismo: orden canónico (alfabético por id), JSON canon.
- Fail-closed: sin índice, índice ilegible, skill ausente o mutada →
  ``VeredictoSkills`` con ``permitido=False`` y el fallo NOMBRADO.
- Sin PII: las skills son procedimientos del club, no datos de socios.
"""
from __future__ import annotations

import hashlib
import json
from dataclasses import dataclass
from pathlib import Path
from typing import Any


SKILLS_VERSION = 1
"""Versión del FORMATO de skills (bump obligatorio en toda extensión
del esquema de front-matter o del índice — la ley del corpus)."""

RUTA_SKILLS = Path(__file__).resolve().parent.parent / "skills"
"""El canon vive en el árbol: club_mcp/skills/ (junto al código que
gobierna — las skills SON parte del sistema, no documentación lateral)."""

NOMBRE_INDICE = "INDICE.json"


class SkillsError(Exception):
    """El índice de skills es ilegible — el guardian no puede evaluar."""


@dataclass(frozen=True)
class FalloSkills:
    """Una diferencia índice↔árbol, NOMBRADA (línea de falla individual)."""

    skill: str
    campo: str
    detalle: str


@dataclass(frozen=True)
class VeredictoSkills:
    """Decisión determinista sobre las skills — portable y sellable.

    ``permitido`` es la decisión de gobierno: True solo si el índice
    calza con los archivos vivos, skill por skill, sha por sha. El
    ``indice_sha256`` es el hash del CANON del índice — lo que el acta
    de arranque sella al ledger (Ola 6.5, guardian ``skills``).
    """

    permitido: bool
    skills_version: int
    indice_sha256: str
    skills_verificadas: int
    fallos: tuple[FalloSkills, ...] = ()

    def resumen(self) -> str:
        if self.permitido:
            return (
                f"skills VERDE: {self.skills_verificadas} operativas · "
                f"índice v{self.skills_version} sha {self.indice_sha256[:16]}…"
            )
        primer = self.fallos[0]
        return (
            f"skills DENY: {len(self.fallos)} fallo(s) — p.ej. "
            f"'{primer.skill}' campo '{primer.campo}': {primer.detalle}"
        )


def canon(obj: object) -> str:
    """Serialización determinista: claves ordenadas, separadores compactos."""
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def sha256_texto(texto: str) -> str:
    return hashlib.sha256(texto.encode("utf-8")).hexdigest()


def cargar_indice(ruta: Path | None = None) -> dict[str, Any]:
    """Lee el índice CANON — fail-closed si no existe o no parsea."""
    p = (ruta or RUTA_SKILLS) / NOMBRE_INDICE
    try:
        indice: dict[str, Any] = json.loads(p.read_text(encoding="utf-8"))
    except FileNotFoundError as e:
        raise SkillsError(f"índice de skills ausente: {p}") from e
    except json.JSONDecodeError as e:
        raise SkillsError(f"índice de skills ilegible: {e}") from e
    return indice


def verificar_skills(ruta: Path | None = None) -> VeredictoSkills:
    """Verifica el índice contra los archivos vivos — default-DENY.

    La línea de falla individual de toda la era IaC, aplicada al
    conocimiento procedural: cada skill declarada debe EXISTIR, su
    contenido debe calzar con el sha256 declarado, y el conjunto del
    árbol debe ser EXACTAMENTE el declarado (ni skill huérfana ni
    faltante — el índice es la ley completa).
    """
    base = ruta or RUTA_SKILLS
    indice = cargar_indice(base)
    try:
        version = int(indice["version"])
        declaradas = dict(indice["skills"])
    except (KeyError, TypeError, ValueError) as e:
        raise SkillsError(f"índice de skills incompleto: {e}") from e

    fallos: list[FalloSkills] = []
    # (1) conjunto exacto: ni huérfanas ni faltantes
    archivos_vivos = {
        p.name: p for p in sorted(base.glob("*.md")) if p.name != NOMBRE_INDICE
    }
    for id_skill in sorted(set(declaradas) - set(archivos_vivos)):
        fallos.append(
            FalloSkills(
                skill=str(id_skill),
                campo="archivo",
                detalle="declarada en el índice pero ausente del árbol",
            )
        )
    for nombre in sorted(set(archivos_vivos) - set(declaradas)):
        fallos.append(
            FalloSkills(
                skill=nombre,
                campo="indice",
                detalle="presente en el árbol pero NO declarada — el índice es la ley",
            )
        )
    # (2) sha de cada skill declarada y presente
    verificadas = 0
    for id_skill, sha_decl in sorted(declaradas.items()):
        p = archivos_vivos.get(str(id_skill))
        if p is None:
            continue  # ya nombrada arriba
        sha_vivo = sha256_texto(p.read_text(encoding="utf-8"))
        if sha_vivo != sha_decl:
            fallos.append(
                FalloSkills(
                    skill=str(id_skill),
                    campo="sha256",
                    detalle=f"índice declara {str(sha_decl)[:16]}… ≠ archivo {sha_vivo[:16]}… "
                    "(¿editaron la skill sin bump del índice?)",
                )
            )
        else:
            verificadas += 1

    indice_canon = canon(indice)
    return VeredictoSkills(
        permitido=not fallos,
        skills_version=version,
        indice_sha256=sha256_texto(indice_canon),
        skills_verificadas=verificadas,
        fallos=tuple(fallos),
    )
