"""Suite de contrato — skills operativas gobernadas (Ola 6.6 · Q-SK-01 · ADR-0023).

Blinda las CUATRO promesas de la capa:

1. EL ÍNDICE ES LA LEY: 6 skills declaradas, cada una con su sha — y
   el verificador re-deriva TODO contra los archivos vivos.
2. LÍNEA DE FALLA INDIVIDUAL: skill mutada, ausente u huérfana queda
   NOMBRADA (deny con el primer fallo legible — default-DENY de la era).
3. ATESTACIÓN EN EL ARRANQUE: el guardian de skills del acta 6.5 pasa
   de 'ausente' a 'verde' — las skills viajan en el MISMO evento que
   la flota y la constitución (el cierre de la secuencia 6.5→6.6).
4. DRIFT BLINDADO: editar una skill sin bump del índice = deny (la
   suite lo simula y lo caza).
"""
from __future__ import annotations

import json
from typing import TYPE_CHECKING

import pytest

from club_mcp.gobierno.skills import (
    SKILLS_VERSION,
    VeredictoSkills,
    verificar_skills,
)
from club_mcp.gobierno.skills import (
    cargar_indice as cargar_indice_vivo,
)


if TYPE_CHECKING:
    from pathlib import Path


# ── helpers ───────────────────────────────────────────────────────


def _copia_arbol(tmp_path: Path) -> Path:
    """Copia el canon vivo de skills/ a un tmp (para mutar sin tocar el árbol)."""
    from club_mcp.gobierno.skills import NOMBRE_INDICE, RUTA_SKILLS

    destino = tmp_path / "skills"
    destino.mkdir()
    for p in sorted(RUTA_SKILLS.glob("*")):
        (destino / p.name).write_text(p.read_text(encoding="utf-8"), encoding="utf-8")
    assert (destino / NOMBRE_INDICE).exists()
    return destino


# ── 1 · el índice es la ley ───────────────────────────────────────


class TestIndiceEsLaLey:
    def test_verde_con_el_arbol_vivo(self):
        """El canon del árbol verifica: 6 skills, índice calza byte a byte."""
        v = verificar_skills()
        assert isinstance(v, VeredictoSkills)
        assert v.permitido, v.resumen()
        assert v.skills_verificadas == 6
        assert v.skills_version == SKILLS_VERSION == 1

    def test_las_seis_operativas_criticas_existen(self):
        """Las 6 skills del launch de Q-SK-01 (ADR-0023 §decisión)."""
        indice = cargar_indice_vivo()
        esperadas = {
            "aplicar-parche.md",
            "responder-hit-red-team.md",
            "rotar-pin-modelo.md",
            "renovar-presupuesto.md",
            "exportar-bundle-evidencia.md",
            "atender-solicitud-tercero.md",
        }
        assert set(indice["skills"]) == esperadas  # type: ignore[arg-type]

    def test_determinismo_del_indice_sha(self):
        """Misma verificación → mismo indice_sha256 (canon determinista)."""
        v1 = verificar_skills()
        v2 = verificar_skills()
        assert v1.indice_sha256 == v2.indice_sha256

    def test_cada_skill_tiene_frontmatter_y_pasos(self):
        """Estructura mínima de skill: front-matter + procedimiento +
        criterios de salida."""
        from club_mcp.gobierno.skills import RUTA_SKILLS

        for p in sorted(RUTA_SKILLS.glob("*.md")):
            t = p.read_text(encoding="utf-8")
            assert t.startswith("---"), f"{p.name} sin front-matter"
            assert "id: " in t.split("---")[1], f"{p.name} sin id"
            # procedimiento: 'Pasos' o 'Triage' (la skill de red-team
            # triaga PRIMERO — su procedimiento empieza por ahí)
            assert "## Pasos" in t or "## Triage" in t, f"{p.name} sin procedimiento"
            assert "proposito:" in t, f"{p.name} sin propósito"


# ── 2 · línea de falla individual (default-DENY) ─────────────────


class TestLineaDeFalla:
    def test_skill_mutada_sin_bump_es_deny(self, tmp_path):
        """El ataque silencioso: editar una skill y no tocar el índice."""
        base = _copia_arbol(tmp_path)
        p = base / "aplicar-parche.md"
        p.write_text(
            p.read_text(encoding="utf-8") + "\n<!-- mutado a escondidas -->\n",
            encoding="utf-8",
        )
        v = verificar_skills(base)
        assert not v.permitido
        assert v.fallos[0].skill == "aplicar-parche.md"
        assert v.fallos[0].campo == "sha256"

    def test_skill_ausente_es_deny(self, tmp_path):
        base = _copia_arbol(tmp_path)
        (base / "rotar-pin-modelo.md").unlink()
        v = verificar_skills(base)
        assert not v.permitido
        assert v.fallos[0].campo == "archivo"
        assert "ausente" in v.fallos[0].detalle

    def test_skill_huerfana_es_deny(self, tmp_path):
        """Skill nueva en el árbol sin declarar en el índice — no entra
        por la ventana: el índice es la ley completa."""
        base = _copia_arbol(tmp_path)
        (base / "skill-pirata.md").write_text("---\nid: pirata\n---\n# hola\n", encoding="utf-8")
        v = verificar_skills(base)
        assert not v.permitido
        assert v.fallos[0].skill == "skill-pirata.md"
        assert "NO declarada" in v.fallos[0].detalle

    def test_indice_ilegible_es_error_nombrado(self, tmp_path):
        from club_mcp.gobierno.skills import NOMBRE_INDICE, SkillsError

        base = _copia_arbol(tmp_path)
        (base / NOMBRE_INDICE).write_text("{no-es-json", encoding="utf-8")
        with pytest.raises(SkillsError, match="ilegible"):
            verificar_skills(base)

    def test_el_primer_fallo_es_legible(self, tmp_path):
        """El resumen del deny nombra skill+campo — para actuar ya."""
        base = _copia_arbol(tmp_path)
        p = base / "renovar-presupuesto.md"
        p.write_text("mutado", encoding="utf-8")
        v = verificar_skills(base)
        assert "renovar-presupuesto.md" in v.resumen()
        assert "sha256" in v.resumen()


# ── 3 · atestación en el arranque (la secuencia 6.5 → 6.6) ───────


class TestAtestacionArranque:
    def test_guardian_skills_verde_en_el_acta(self):
        """El guardian que nació 'ausente' (0091) ahora es VERDE con el
        sha del índice — las skills viajan en el acta de arranque."""
        from club_mcp.gobierno.arranque import medir_arranque

        acta = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        g = next(g for g in acta.guardianes if g.guardian == "skills")
        assert g.estado == "verde"
        assert g.sha is not None and len(g.sha) == 64
        assert g.version == SKILLS_VERSION

    def test_el_sha_del_guardian_es_el_del_veredicto(self):
        """El sha sellado al acta == indice_sha256 del verificador —
        una sola fuente de verdad, dos puertas."""
        from club_mcp.gobierno.arranque import medir_arranque

        v = verificar_skills()
        acta = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        g = next(g for g in acta.guardianes if g.guardian == "skills")
        assert g.sha == v.indice_sha256

    def test_arranque_completo_verde_con_skills(self):
        """Los SEIS guardianes en verde — el estado de launch de 6.6."""
        from club_mcp.gobierno.arranque import medir_arranque

        acta = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        assert acta.permitido
        assert all(g.estado == "verde" for g in acta.guardianes)

    def test_acta_con_skills_verifica_roundtrip(self):
        """El acta con el guardian verde sella Y reconstruye íntegra."""
        from club_mcp.gobierno.arranque import acta_de_evento, sellar_arranque
        from club_mcp.gobierno.ledger import LedgerGobierno

        led = LedgerGobierno(ts=lambda: "2026-12-01T12:00:00Z")
        acta, evento = sellar_arranque(led, ts=lambda: "2026-12-01T12:00:00Z")
        assert acta.permitido
        reconstruida = acta_de_evento(evento)
        assert reconstruida.canon_acta() == acta.canon_acta()


# ── 4 · golden del índice (drift del árbol blindado en CI) ───────


class TestGoldenIndice:
    def test_el_indice_no_cambia_sin_bump(self):
        """Golden: el sha del índice ES el estado de launch de 6.6.
        Si una skill cambia legítimamente: regenerar el índice en el
        MISMO parche (el sha nuevo viaja con el cambio) — y este test
        se actualiza CON el parche (la ley del corpus)."""
        v = verificar_skills()
        # sha del índice con las 6 skills de launch — pineado
        assert v.indice_sha256.startswith("00e42de4fe1929c5"), (
            "el índice de skills mutó — regenerar INDICE.json en el "
            "mismo parche del cambio y actualizar este golden (con "
            "bump de skill version si el cambio es de contenido)"
        )

    def test_canon_del_indice_estable(self):
        """El índice serializa determinista — mismo bytes cada load."""
        from club_mcp.gobierno.skills import canon, cargar_indice

        i1 = cargar_indice()
        assert json.loads(canon(i1)) == i1
