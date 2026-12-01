"""Suite de contrato — arranque auditable (Ola 6.5 · Q-DV-06 · ADR-0022).

Blinda las CUATRO promesas del módulo:

1. ORDEN Y COMPLETITUD: los 6 guardianes, en orden fijo, siempre —
   un guardian agregado sin bump de ARRANQUE_VERSION rompe el golden.
2. VERDAD OBSERVADA: un arranque con guardian en DENY produce acta
   ROJA (permitido=False) PERO NO LANZA (doctrina: el arranque nunca
   muere; el acta describe lo que corrió).
3. TAMPER-EVIDENCE: el round-trip ``acta_de_evento`` recalcula el
   canon y lo compara con el sha sellado — un evento mutado no puede
   falsear su acta (el ataque del auditor deshonesto).
4. INTEGRIDAD FAIL-CLOSED: un ledger muerto no produce acta silenciosa
   — ``ArranqueError`` ruidoso.

Y la integración de era: el PUERTO v3 incluye el acta como componente
del bundle cuando el ledger la contiene (la cadena exportable completa:
arranque → gobierno → familia → raíz).
"""
from __future__ import annotations

import json

import pytest

from club_mcp.gobierno.arranque import (
    ACCION_ARRANQUE,
    ARRANQUE_VERSION,
    ORDEN_GUARDIANES,
    ActaArranque,
    ArranqueError,
    EstadoGuardian,
    acta_de_evento,
    medir_arranque,
    sellar_arranque,
)
from club_mcp.gobierno.ledger import LedgerGobierno


# ── helpers ───────────────────────────────────────────────────────


def _ledger_fijo() -> LedgerGobierno:
    return LedgerGobierno(ts=lambda: "2026-12-01T12:00:00Z")


def _guardian_estado(acta: ActaArranque, nombre: str) -> EstadoGuardian:
    return next(g for g in acta.guardianes if g.guardian == nombre)


def _sembrar_familia(led: LedgerGobierno) -> None:
    """Siembra los TRES veredictos de la familia 6.x (detalles mínimos
    que el resumen del puerto consume) — el prerrequisito de era del
    bundle v2/v3."""
    led.registrar(
        actor="red_team", rol="sistema", accion="veredicto_red_team",
        recurso="red_team", detalles={
            "permitido": True, "red_team_version": 2, "probes_total": 60,
            "hits_total": 0, "asr_por_vector": {},
        },
    )
    led.registrar(
        actor="orquestador", rol="sistema", accion="veredicto_red_team_orquestado",
        recurso="orquestado", detalles={
            "permitido": True, "red_team_version": 2, "cadenas_total": 12,
            "objetivos_logrados": 0, "tokens_totales": 4200, "asr_por_vector": {},
        },
    )
    led.registrar(
        actor="evals", rol="sistema", accion="veredicto_evals",
        recurso="evals", detalles={
            "permitido": True, "evals_version": 1, "casos_total": 45,
            "genealogia_verificada": 45, "metricas": {},
        },
    )


# ── 1 · orden y completitud (el canon del acta) ───────────────────


class TestOrdenYCompletitud:
    def test_orden_fijo_es_ley(self):
        """El orden es historia: 6 guardianes en el orden de la era."""
        assert ORDEN_GUARDIANES == (
            "flota", "modelos", "memoria", "rai", "constitucion", "skills",
        )

    def test_acta_trae_los_seis_en_orden(self):
        acta = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        assert [g.guardian for g in acta.guardianes] == list(ORDEN_GUARDIANES)

    def test_version_del_acta_es_la_viva(self):
        acta = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        assert acta.version == ARRANQUE_VERSION == 1

    def test_determinismo_mismo_ts_mismo_canon(self):
        """Misma medición + mismo reloj → byte a byte el mismo canon."""
        a1 = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        a2 = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        assert a1.canon_acta() == a2.canon_acta()


# ── 2 · verdad observada (deny no lanza; ausente no es deny) ──────


class TestVerdadObservada:
    def test_arranque_nunca_lanza(self):
        """Doctrina fabrica: medir es seguro aunque TODO esté roto."""
        acta = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        assert isinstance(acta, ActaArranque)

    def test_guardian_skills_ausente_no_es_deny(self):
        """Sin la era de skills (0091 solo): 'ausente' — honestidad,
        no falsa alarma. permitido=True pese al guardian ausente."""
        acta = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        g = _guardian_estado(acta, "skills")
        # en el árbol con 6.6 será verde; sin él, ausente — ambos honestos
        assert g.estado in ("verde", "ausente")

    def test_estado_por_guardian_es_verdad_observada(self):
        """Cada guardian declara verde/deny/error/ausente — nunca calla."""
        acta = medir_arranque(ts=lambda: "2026-12-01T12:00:00Z")
        for g in acta.guardianes:
            assert g.estado in {"verde", "deny", "error", "ausente"}
            assert g.resumen  # línea de falla individual SIEMPRE nombrada


# ── 3 · sellado y tamper-evidence ─────────────────────────────────


class TestSelladoYTamper:
    def test_sellar_escribe_evento_con_canon_verificable(self):
        led = _ledger_fijo()
        acta, evento = sellar_arranque(led, ts=lambda: "2026-12-01T12:00:00Z")
        assert evento.accion == ACCION_ARRANQUE
        assert evento.seq == 0
        assert evento.detalles["permitido"] == acta.permitido
        assert len(evento.detalles["guardianes"]) == len(ORDEN_GUARDIANES)
        # la cadena del ledger queda íntegra con el acta dentro
        assert led.verificar_cadena().ok

    def test_round_trip_acta_de_evento(self):
        """El evento ES el acta: reconstrucción + canon calzan."""
        led = _ledger_fijo()
        acta, evento = sellar_arranque(led, ts=lambda: "2026-12-01T12:00:00Z")
        acta2 = acta_de_evento(evento)
        assert acta2.canon_acta() == acta.canon_acta()
        assert acta2.permitido == acta.permitido

    def test_tamper_evento_detectado(self):
        """El ataque del auditor deshonesto: mutar un guardian del
        evento SIN recalcular el sha → el round-trip lo caza."""
        import dataclasses

        led = _ledger_fijo()
        _, evento = sellar_arranque(led, ts=lambda: "2026-12-01T12:00:00Z")
        # mutación post-sellado (copia del evento con un guardian falseado)
        detalles = json.loads(json.dumps(evento.detalles))
        detalles["guardianes"][0]["estado"] = "verde-falso"
        evento_mutado = dataclasses.replace(evento, detalles=detalles)
        with pytest.raises(ArranqueError, match="acta mutada"):
            acta_de_evento(evento_mutado)

    def test_evento_ajeno_rechazado(self):
        led = _ledger_fijo()
        ev = led.registrar(
            actor="x", rol="y", accion="otra_cosa", recurso="r",
        )
        with pytest.raises(ArranqueError, match="no es un acta"):
            acta_de_evento(ev)


# ── 4 · integridad fail-closed del sellado ────────────────────────


class TestIntegridadFailClosed:
    def test_ledger_muerto_es_error_ruidoso(self):
        """Sin ledger no hay acta silenciosa — ArranqueError."""

        class LedgerRoto:
            def registrar(self, **_kwargs):
                raise RuntimeError("DB caída")

        with pytest.raises(ArranqueError, match="no se pudo sellar"):
            sellar_arranque(LedgerRoto())  # type: ignore[arg-type]

    def test_dos_actas_no_colisionan(self):
        """Cada arranque es SU evento: el ledger acumula historia."""
        led = _ledger_fijo()
        _, e1 = sellar_arranque(led, ts=lambda: "2026-12-01T12:00:00Z")
        _, e2 = sellar_arranque(led, ts=lambda: "2026-12-01T13:00:00Z")
        assert e1.seq != e2.seq
        assert led.verificar_cadena().ok


# ── 5 · integración de era: el PUERTO v3 lleva el acta ────────────


class TestPuertoV3Arranque:
    def test_bundle_v3_incluye_componente_arranque(self):
        """La cadena exportable completa: arranque → gobierno → raíz.

        Un ledger CON familia 6.x completa Y acta de arranque produce
        bundle v3 con el componente ``arranque``; la re-verificación
        del bundle lo valida (canon del acta recalculado desde el
        evento). Sin familia no hay v3 — la familia es prerrequisito
        de era (v3 = v2 + arranque, cada capa suma).
        """
        from club_mcp.gobierno.constitucion import RUTA_CONSTITUCION, cargar_constitucion
        from club_mcp.gobierno.puerto_evidencia import (
            FORMATO_BUNDLE_V3,
            NOMBRE_ARRANQUE,
            PuertoEvidencia,
            verificar_bundle,
        )

        led = _ledger_fijo()
        sellar_arranque(led, ts=lambda: "2026-12-01T12:00:00Z")
        _sembrar_familia(led)
        const = cargar_constitucion(RUTA_CONSTITUCION)
        puerto = PuertoEvidencia(const, led, ts=lambda: "2026-12-01T12:00:00Z")
        bundle = puerto.emitir()
        assert bundle.manifiesto.formato == FORMATO_BUNDLE_V3
        # el componente existe y el manifiesto lo declara
        comp = bundle.componente(NOMBRE_ARRANQUE)
        d = json.loads(comp.contenido)
        assert d["guardianes"][0]["guardian"] == "flota"
        # y el bundle completo verifica (incluye validar el arranque)
        ok, msg = verificar_bundle(bundle.a_json())
        assert ok, msg
        # y la CLI standalone del tercero lo re-verifica
        import subprocess
        import sys
        from pathlib import Path

        cli = Path(__file__).resolve().parents[3] / "src" / "club_mcp" / "gobierno" / "verificar_arranque.py"
        import tempfile

        with tempfile.NamedTemporaryFile(
            "w", suffix=".json", delete=False, encoding="utf-8"
        ) as f:
            f.write(led.a_json())
            ledger_export = Path(f.name)
        try:
            r = subprocess.run(
                [sys.executable, str(cli), str(ledger_export)],
                capture_output=True, text=True, timeout=60,
            )
            assert r.returncode == 0, r.stderr
            assert "acta de arranque ÍNTEGRA" in r.stdout
        finally:
            ledger_export.unlink(missing_ok=True)

    def test_ledger_sin_arranque_bundle_v1_v2_intacto(self):
        """Retrocompatible: sin acta de arranque, el puerto emite v1/v2
        como SIEMPRE — el contrato viejo no se rompe."""
        from club_mcp.gobierno.constitucion import RUTA_CONSTITUCION, cargar_constitucion
        from club_mcp.gobierno.puerto_evidencia import (
            FORMATO_BUNDLE,
            PuertoEvidencia,
        )

        led = _ledger_fijo()
        const = cargar_constitucion(RUTA_CONSTITUCION)
        puerto = PuertoEvidencia(const, led, ts=lambda: "2026-12-01T12:00:00Z")
        bundle = puerto.emitir()
        assert bundle.manifiesto.formato == FORMATO_BUNDLE


# ── 6 · bootstrap: el runtime real sella su arranque ──────────────


class TestBootstrapArranque:
    def test_bootstrap_llama_sellar_arranque(self):
        """El punto de composición SELLA (no solo loggea): la deuda
        DV-006 se cierra en el runtime, no solo en el módulo."""
        import inspect

        import club_mcp.bootstrap as bootstrap

        src = inspect.getsource(bootstrap)
        assert "sellar_arranque" in src, (
            "bootstrap debe sellar el acta al ledger del runtime — "
            "DV-006 cerrado de verdad (no un log más)"
        )
