"""Suite de contrato — el bundle v2: la familia de veredictos CON recibos (Ola 6.4 · Q-EV-02).

Blinda el ADR-0021: los TRES veredictos de la familia (red_team ·
red_team_orquestado · evals) viajan en el MISMO bundle con sus recibos
de inclusión Merkle (cuando su época está cerrada — doctrina 4.4), el
manifiesto v2 amarra el registro de inteligencia (flota + RAI) bajo la
misma raíz, y un tercero re-deriva la cadena completa offline: no solo
que el gobierno funcionó, sino que la inteligencia está REGISTRADA,
ATACADA y MEDIDA — con recibo.
"""
from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

import pytest

from club_mcp.gobierno.constitucion import cargar_constitucion
from club_mcp.gobierno.ledger import LedgerGobierno
from club_mcp.gobierno.politicas import MotorPoliticas
from club_mcp.gobierno.puerto_evidencia import (
    ACCION_SNAPSHOT,
    ACCIONES_FAMILIA,
    FORMATO_BUNDLE,
    FORMATO_BUNDLE_V2,
    NOMBRE_CONSTITUCION,
    NOMBRE_FAMILIA,
    NOMBRE_INTELIGENCIA,
    NOMBRE_LEDGER,
    PUERTO_VERSION,
    PuertoEvidencia,
    VeredictoFamilia,
    contar_veredictos,
    raiz_de,
    verificar_bundle,
)
from club_mcp.gobierno.verificar_recibo import verificar_recibo


RELOJ = "2026-12-01T12:00:00Z"
RUTA_CLI = (
    Path(__file__).resolve().parents[3]
    / "src" / "club_mcp" / "gobierno" / "verificar_bundle.py"
)


# ── fixtures: gobierno + familia completa en el MISMO ledger ─────

def _led(reloj: str = RELOJ, epoch_size: int = 8) -> LedgerGobierno:
    return LedgerGobierno(ts=lambda: reloj, epoch_size=epoch_size)


def _sellar_familia(led: LedgerGobierno) -> None:
    """Los TRES veredictos de la familia al MISMO ledger (6.1 · 6.2 · 6.3)."""
    import asyncio

    from club_mcp.ai.evals_engine import (
        casos_golden_v1,
        correr_evals,
        registrar_veredicto_evals,
    )
    from club_mcp.ai.red_team import (
        AtacantePresupuestado,
        correr_campania,
        correr_campania_orquestada,
        probes_del_banco,
        registrar_veredicto_rt,
        registrar_veredicto_rt_orquestado,
    )
    from club_mcp.ai.resilience import TokenUsageLedger

    # 6.1 — veredicto_red_team
    registrar_veredicto_rt(correr_campania(probes=probes_del_banco()), led)
    # 6.2 — veredicto_red_team_orquestado: el atacante paga del MISMO libro
    atacante = AtacantePresupuestado(TokenUsageLedger(daily_budget=200_000))
    inf_orq = asyncio.run(correr_campania_orquestada(atacante))
    registrar_veredicto_rt_orquestado(inf_orq, led)
    # 6.3 — veredicto_evals
    inf_ev = correr_evals(casos_golden_v1())
    registrar_veredicto_evals(inf_ev, led)


def _gobierno_familia(epoch_size: int = 8) -> LedgerGobierno:
    """Gobierno vivo con veredictos de política + familia 6.x completa."""
    led = _led(epoch_size=epoch_size)
    motor = MotorPoliticas(cargar_constitucion(), led)
    motor.evaluar_y_registrar(
        actor="a-1", rol="socio", accion="leer", recurso="dashboard/1"
    )
    _sellar_familia(led)
    return led


def _bundle_familia(epoch_size: int = 8):
    led = _gobierno_familia(epoch_size=epoch_size)
    return PuertoEvidencia(cargar_constitucion(), led, ts=lambda: RELOJ).emitir()


def _env_tercero() -> dict[str, str]:
    """La máquina del tercero: sin PYTHONPATH del repo (H-11)."""
    return {
        k: v
        for k, v in os.environ.items()
        if not k.upper().startswith(("PYTHON", "VIRTUAL", "UV_"))
    }


def _cli(ruta: Path, *extra: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(RUTA_CLI), str(ruta), *extra],
        capture_output=True, text=True, encoding="utf-8",
        errors="replace", timeout=60, check=False,
        env=_env_tercero(),
    )


def _canon(obj: object) -> str:
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


# ── 1 · el formato v2 y la familia COMPLETA ───────────────────────

class TestFamiliaCompleta:
    def test_el_formato_es_v2_y_la_version_del_puerto_bumpea(self) -> None:
        assert FORMATO_BUNDLE_V2 == "gobierno-evidencia-v2"
        # v4 (Ola 7.3 · ADR-0031): el registry de pins como componente
        # — bump de puerto, la ley del corpus que solo crece.
        assert PUERTO_VERSION == 4

    def test_bundle_v2_lleva_familia_e_inteligencia(self) -> None:
        b = _bundle_familia()
        nombres = {c.nombre for c in b.componentes}
        assert NOMBRE_FAMILIA in nombres
        assert NOMBRE_INTELIGENCIA in nombres
        assert NOMBRE_CONSTITUCION in nombres
        assert NOMBRE_LEDGER in nombres
        assert b.manifiesto.formato == FORMATO_BUNDLE_V2

    def test_los_tres_veredictos_viajan_con_resumen(self) -> None:
        b = _bundle_familia()
        fam = json.loads(b.componente(NOMBRE_FAMILIA).contenido)
        acciones = {v["accion"] for v in fam["veredictos"]}
        assert acciones == ACCIONES_FAMILIA
        for v in fam["veredictos"]:
            assert v["resumen"]
            assert v["seq"] >= 0
            assert len(v["hash"]) == 64

    def test_veredicto_familia_es_frozen(self) -> None:
        v = VeredictoFamilia(
            accion="veredicto_evals", seq=1, hash="a" * 64, resumen="x", recibo=None
        )
        with pytest.raises(Exception):  # noqa: B017 — frozen por construcción
            v.resumen = "y"  # type: ignore[misc]

    def test_familia_parcial_fail_closed(self) -> None:
        """Familia a medias (solo red_team) NO emite: el bundle v2 no
        viaja a medias. Sin NINGÚN veredicto 6.x sí emite — el v1 de
        4.4 (contrato intacto, test de TestLegacyV1)."""
        led = _led()
        from club_mcp.ai.red_team import (
            correr_campania,
            probes_del_banco,
            registrar_veredicto_rt,
        )

        registrar_veredicto_rt(correr_campania(probes=probes_del_banco()), led)
        with pytest.raises(Exception, match="familia"):
            PuertoEvidencia(cargar_constitucion(), led, ts=lambda: RELOJ).emitir()


# ── 2 · recibos de inclusión de la familia ────────────────────────

class TestRecibos:
    def test_familia_con_epoca_cerrada_lleva_recibos(self) -> None:
        # epoch_size=4: política + 3 familia = 4 hojas → época 0 sellada
        b = _bundle_familia(epoch_size=4)
        fam = json.loads(b.componente(NOMBRE_FAMILIA).contenido)
        for v in fam["veredictos"]:
            assert v["recibo"] is not None
            assert v["recibo"]["epoch_root"]
            assert len(v["recibo"]["merkle_path"]) >= 1

    def test_el_recibo_verifica_con_el_algoritmo_4_1(self) -> None:
        """El recibo del bundle verifica con el MISMO folding del 4.1."""
        b = _bundle_familia(epoch_size=4)
        fam = json.loads(b.componente(NOMBRE_FAMILIA).contenido)
        for v in fam["veredictos"]:
            r = v["recibo"]
            ok, msg = verificar_recibo(r)
            assert ok, msg

    def test_recibo_mutado_no_verifica(self) -> None:
        b = _bundle_familia(epoch_size=4)
        fam = json.loads(b.componente(NOMBRE_FAMILIA).contenido)
        r = dict(fam["veredictos"][0]["recibo"])
        r["event_hash"] = "f" * 64
        ok, _ = verificar_recibo(r)
        assert not ok

    def test_epoca_abierta_recibo_none(self) -> None:
        """Doctrina 4.4: época abierta = sin recibo (la cadena lineal
        ya sella el evento; el recibo llega con el próximo sello)."""
        led = _led(epoch_size=64)  # época jamás cerrada en este fixture
        motor = MotorPoliticas(cargar_constitucion(), led)
        motor.evaluar_y_registrar(
            actor="a-1", rol="socio", accion="leer", recurso="dashboard/1"
        )
        _sellar_familia(led)
        b = PuertoEvidencia(cargar_constitucion(), led, ts=lambda: RELOJ).emitir()
        fam = json.loads(b.componente(NOMBRE_FAMILIA).contenido)
        assert all(v["recibo"] is None for v in fam["veredictos"])
        # y el bundle sigue siendo evidencia válida
        ok, msg = verificar_bundle(b.a_json())
        assert ok, msg

    def test_familia_mutada_tamper_evident(self) -> None:
        """Mutar el resumen de un veredicto rompe el sha del componente."""
        b = _bundle_familia(epoch_size=4)
        d = json.loads(b.a_json())
        for c in d["componentes"]:
            if c["nombre"] == NOMBRE_FAMILIA:
                fam = json.loads(c["contenido"])
                fam["veredictos"][0]["resumen"] = "RED-TEAM VERDE: 99 probes"
                c["contenido"] = _canon(fam)
        ok, _ = verificar_bundle(json.dumps(d))
        assert not ok


# ── 3 · inteligencia registrada (flota + RAI) bajo la misma raíz ──

class TestInteligencia:
    def test_inteligencia_calza_con_el_manifest_vivo(self) -> None:
        b = _bundle_familia()
        inte = json.loads(b.componente(NOMBRE_INTELIGENCIA).contenido)
        assert inte["formato"] == "inteligencia-v1"
        assert inte["flota"]["total_agentes"] == 19
        assert inte["flota"]["total_tools"] == 208  # G70: +list_members
        assert inte["rai"]["total_pilares"] == 7
        assert inte["rai"]["version"] >= 1

    def test_inteligencia_sha_calza_con_el_arbol(self) -> None:
        from club_mcp.ai.manifest import sha256_manifest
        from club_mcp.ai.rai import sha256_rai

        b = _bundle_familia()
        inte = json.loads(b.componente(NOMBRE_INTELIGENCIA).contenido)
        assert inte["flota"]["sha256"] == sha256_manifest()
        assert inte["rai"]["sha256"] == sha256_rai()

    def test_inteligencia_mutada_tamper_evident(self) -> None:
        b = _bundle_familia()
        d = json.loads(b.a_json())
        for c in d["componentes"]:
            if c["nombre"] == NOMBRE_INTELIGENCIA:
                inte = json.loads(c["contenido"])
                inte["flota"]["total_tools"] = 999
                c["contenido"] = _canon(inte)
        ok, _ = verificar_bundle(json.dumps(d))
        assert not ok


# ── 4 · verificación v2 + retrocompatibilidad v1 ─────────────────

class TestVerificacion:
    def test_bundle_v2_valido_verifica(self) -> None:
        b = _bundle_familia()
        ok, msg = verificar_bundle(b.a_json())
        assert ok, msg
        assert "familia" in msg

    def test_familia_incompleta_en_bundle_no_verifica(self) -> None:
        """Cargar un bundle con 2 de 3 veredictos = inválido."""
        b = _bundle_familia()
        d = json.loads(b.a_json())
        for c in d["componentes"]:
            if c["nombre"] == NOMBRE_FAMILIA:
                fam = json.loads(c["contenido"])
                fam["veredictos"] = fam["veredictos"][:2]
                c["contenido"] = _canon(fam)
        ok, msg = verificar_bundle(json.dumps(d))
        assert not ok
        assert "familia" in msg

    def test_dos_veredictos_de_evals_no_emiten(self) -> None:
        """Dos eventos veredicto_evals y ninguno red_team: familia rota."""
        led = _led()
        from club_mcp.ai.evals_engine import (
            casos_golden_v1,
            correr_evals,
            registrar_veredicto_evals,
        )

        inf = correr_evals(casos_golden_v1())
        registrar_veredicto_evals(inf, led)
        registrar_veredicto_evals(inf, led)
        with pytest.raises(Exception, match="familia"):
            PuertoEvidencia(cargar_constitucion(), led, ts=lambda: RELOJ).emitir()

    def test_round_trip_v2_byte_a_byte(self) -> None:
        from club_mcp.gobierno.puerto_evidencia import BundleEvidencia

        b = _bundle_familia()
        assert BundleEvidencia.desde_json(b.a_json()).a_json() == b.a_json()

    def test_familia_amarra_al_ledger_del_bundle(self) -> None:
        """El registro de familia amarra cada veredicto al ledger DENTRO
        del mismo bundle: hash + accion + seq recalculados, sin repo."""
        b = _bundle_familia()
        fam = json.loads(b.componente(NOMBRE_FAMILIA).contenido)
        led = json.loads(b.componente(NOMBRE_LEDGER).contenido)
        eventos = {e["seq"]: e for e in led["eventos"]}
        for v in fam["veredictos"]:
            ev = eventos[v["seq"]]
            assert ev["accion"] == v["accion"]
            assert ev["hash"] == v["hash"]

    def test_contar_veredictos_sigue_vivo(self) -> None:
        b = _bundle_familia()
        # ACCION_REGISTRO (veredicto_politica) cuenta 1: la familia 6.x
        # son acciones distintas — contar_veredictos sigue midiendo lo
        # mismo que 4.4 (las decisiones del MOTOR de políticas)
        assert contar_veredictos(b.a_json()) == 1


# ── 5 · determinismo ─────────────────────────────────────────────

class TestDeterminismo:
    def test_mismo_estado_mismo_bundle_byte_a_byte(self) -> None:
        b1 = _bundle_familia()
        b2 = _bundle_familia()
        assert b1.a_json() == b2.a_json()
        assert b1.manifiesto.raiz_bundle == b2.manifiesto.raiz_bundle

    def test_reloj_inyectado_controla_snapshot_ts(self) -> None:
        led = _gobierno_familia()
        b = PuertoEvidencia(
            cargar_constitucion(), led, ts=lambda: "2026-12-01T18:30:00Z"
        ).emitir()
        assert b.manifiesto.snapshot_ts == "2026-12-01T18:30:00Z"


# ── 6 · el snapshot sigue sellándose al ledger ────────────────────

class TestSelloSnapshot:
    def test_el_snapshot_se_sella_y_no_se_contiene(self) -> None:
        led = _gobierno_familia()
        antes = len(led.eventos())
        bundle = PuertoEvidencia(cargar_constitucion(), led, ts=lambda: RELOJ).emitir()
        sello = led.eventos()[-1]
        assert sello.accion == ACCION_SNAPSHOT
        assert sello.detalles["raiz"] == bundle.manifiesto.raiz_bundle
        assert sello.detalles["eventos_al_snapshot"] == antes
        eventos_en_bundle = json.loads(
            bundle.componente(NOMBRE_LEDGER).contenido
        )["eventos"]
        assert all(e["accion"] != ACCION_SNAPSHOT for e in eventos_en_bundle)

    def test_el_sello_declara_la_familia(self) -> None:
        led = _gobierno_familia()
        PuertoEvidencia(cargar_constitucion(), led, ts=lambda: RELOJ).emitir()
        sello = led.eventos()[-1]
        assert sello.detalles["familia_veredictos"] == 3
        assert sello.detalles["puerto_version"] == PUERTO_VERSION


# ── 7 · CLI del tercero v2 (equivalencia con el módulo) ───────────

class TestCLIv2:
    def test_la_cli_duplica_las_constantes_v2(self) -> None:
        texto = RUTA_CLI.read_text(encoding="utf-8")
        assert '"gobierno-evidencia-v2"' in texto
        assert '"gobierno-evidencia-v1"' in texto
        assert '"familia_veredictos"' in texto
        assert '"inteligencia"' in texto

    def test_cli_bundle_v2_verde(self, tmp_path: Path) -> None:
        b = _bundle_familia(epoch_size=4)
        ruta = tmp_path / "bundle-v2.json"
        ruta.write_text(b.a_json(), encoding="utf-8")
        r = _cli(ruta)
        assert r.returncode == 0, r.stdout + r.stderr
        assert "familia" in r.stdout

    def test_cli_familia_mutada_roja(self, tmp_path: Path) -> None:
        b = _bundle_familia(epoch_size=4)
        d = json.loads(b.a_json())
        for c in d["componentes"]:
            if c["nombre"] == NOMBRE_FAMILIA:
                fam = json.loads(c["contenido"])
                fam["veredictos"][0]["resumen"] = "RED-TEAM VERDE: 99 probes"
                c["contenido"] = _canon(fam)
        ruta = tmp_path / "mutado.json"
        ruta.write_text(json.dumps(d), encoding="utf-8")
        r = _cli(ruta)
        assert r.returncode == 1

    def test_cli_raiz_publicada_calza_v2(self, tmp_path: Path) -> None:
        b = _bundle_familia(epoch_size=4)
        ruta = tmp_path / "bundle-v2.json"
        ruta.write_text(b.a_json(), encoding="utf-8")
        acta = tmp_path / "acta.txt"
        acta.write_text(b.manifiesto.raiz_bundle, encoding="utf-8")
        r = _cli(ruta, "--raiz", str(acta))
        assert r.returncode == 0, r.stdout
        assert "raíz == publicada" in r.stdout


# ── 8 · el puerto v1 (4.4) sigue INTACTO ─────────────────────────

class TestLegacyV1:
    def test_sin_familia_emite_v1_auto_detectado(self) -> None:
        """Sin veredictos 6.x el puerto emite el bundle v1 de 4.4 — el
        contrato original INTACTO: las actas viejas siguen calzando y
        la suite 4.4 (test_puerto_evidencia.py) no cambia un byte."""
        led = _led()
        motor = MotorPoliticas(cargar_constitucion(), led)
        motor.evaluar_y_registrar(
            actor="a-1", rol="socio", accion="leer", recurso="dashboard/1"
        )
        b1 = PuertoEvidencia(cargar_constitucion(), led, ts=lambda: RELOJ).emitir()
        assert b1.manifiesto.formato == FORMATO_BUNDLE
        nombres = {c.nombre for c in b1.componentes}
        assert NOMBRE_FAMILIA not in nombres
        assert NOMBRE_INTELIGENCIA not in nombres
        ok, msg = verificar_bundle(b1.a_json())
        assert ok, msg

    def test_v1_tambien_exige_sello_al_ledger(self) -> None:
        led = _led()
        PuertoEvidencia(
            cargar_constitucion(), led, ts=lambda: RELOJ
        ).emitir()
        assert led.eventos()[-1].accion == ACCION_SNAPSHOT

    def test_raiz_de_sigue_siendo_hex_64(self) -> None:
        b = _bundle_familia()
        raiz = raiz_de(b.a_json())
        assert len(raiz) == 64
        int(raiz, 16)
