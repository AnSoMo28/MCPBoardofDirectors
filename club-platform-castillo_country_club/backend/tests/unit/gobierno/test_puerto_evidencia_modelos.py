"""Suite del bundle v4 — LOS PINS BAJO LA RAÍZ (Ola 7.3 · DV-009 · ADR-0031).

El registro de pins 5.2 deja de viajar «citado por veredicto_evals»
(deuda ADR-0021) y pasa a ser COMPONENTE del bundle bajo la misma
raíz Merkle — con su amarrado estructural: el sha del registry que
el componente declara es el MISMO que el evento ``veredicto_evals``
del ledger selló (la marca de la era 7.3), y se re-deriva del canon
del propio componente antes de comparar.

La matriz de esta suite:
  · el veredicto_evals de la era nueva sella registry_sha256 (6.3
    lo ignoraba — el drift entre «qué se midió» y «con qué modelo»
    era posible y nadie lo veía);
  · el bundle v4 se auto-detecta SOLO con la marca (un ledger de la
    era 6.3 produce v3 como siempre — la historia no se invalida);
  · el componente modelos es el canon VIVO del registry (mismos
    pines, stages, sobres y sha que ``sha256_registry()``);
  · tamper-evident: registry mutado, sha parcheado o amarrado a otro
    evento = bundle inválido (fail-closed en la puerta del tercero);
  · la CLI standalone del tercero verifica v4 Y v3 — el gap real
    hallado al diseñar este rider: la CLI solo aceptaba v1/v2 y un
    bundle v3 (el formato de la Ola 6.5, el actual de la plataforma)
    REVIENTA en la máquina del auditor. Cerrado con el test de
    contrato que amarra TODOS los formatos del módulo.
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

from club_mcp.gobierno.arranque import sellar_arranque
from club_mcp.gobierno.constitucion import RUTA_CONSTITUCION, cargar_constitucion
from club_mcp.gobierno.ledger import LedgerGobierno
from club_mcp.gobierno.politicas import MotorPoliticas
from club_mcp.gobierno.puerto_evidencia import (
    FORMATO_BUNDLE_V3,
    FORMATO_BUNDLE_V4,
    NOMBRE_MODELOS,
    PuertoEvidencia,
    raiz_de,
    verificar_bundle,
)
from club_mcp.ai.evals_engine import (
    casos_golden_v1,
    correr_evals,
    registrar_veredicto_evals,
)
from club_mcp.ai.model_registry import (
    REGISTRY_VERSION,
    REGISTRY,
    registry_a_json,
    sha256_registry,
)

RELOJ = "2026-12-05T10:00:00Z"
RUTA_CLI = Path(__file__).resolve().parents[3] / "src" / "club_mcp" / "gobierno" / "verificar_bundle.py"


# ── fixtures: gobierno + arranque + familia de la era 7.3 ─────────

def _led(epoch_size: int = 8) -> LedgerGobierno:
    return LedgerGobierno(ts=lambda: RELOJ, epoch_size=epoch_size)


def _sellar_familia(led: LedgerGobierno) -> None:
    """Los TRES veredictos — el evals sellado con el registry VIVO."""
    import asyncio

    from club_mcp.ai.red_team import (
        AtacantePresupuestado,
        correr_campania,
        correr_campania_orquestada,
        probes_del_banco,
        registrar_veredicto_rt,
        registrar_veredicto_rt_orquestado,
    )
    from club_mcp.ai.resilience import TokenUsageLedger

    registrar_veredicto_rt(correr_campania(probes=probes_del_banco()), led)
    atacante = AtacantePresupuestado(TokenUsageLedger(daily_budget=200_000))
    inf_orq = asyncio.run(correr_campania_orquestada(atacante))
    registrar_veredicto_rt_orquestado(inf_orq, led)
    registrar_veredicto_evals(correr_evals(casos_golden_v1()), led)


def _gobierno_v4(epoch_size: int = 8) -> LedgerGobierno:
    led = _led(epoch_size=epoch_size)
    motor = MotorPoliticas(cargar_constitucion(RUTA_CONSTITUCION), led)
    motor.evaluar_y_registrar(
        actor="a-1", rol="socio", accion="leer", recurso="dashboard/1"
    )
    sellar_arranque(led, ts=lambda: RELOJ)
    _sellar_familia(led)
    return led


def _bundle_v4(epoch_size: int = 8):
    led = _gobierno_v4(epoch_size=epoch_size)
    return PuertoEvidencia(
        cargar_constitucion(RUTA_CONSTITUCION), led, ts=lambda: RELOJ
    ).emitir()


# ── 1 · la marca de la era ────────────────────────────────────────

class TestLaMarcaDeLaEra:
    def test_el_veredicto_evals_sella_el_registry_sha(self) -> None:
        """El evento lleva la marca 7.3: sha + versión del registry
        vivo — sin ella el drift modelo↔medición era invisible."""
        led = _led()
        _sellar_familia(led)
        ev = [e for e in led.eventos() if e.accion == "veredicto_evals"][-1]
        assert ev.detalles["registry_sha256"] == sha256_registry()
        assert ev.detalles["registry_version"] == REGISTRY_VERSION

    def test_el_sha_sellado_es_el_del_canon_completo(self) -> None:
        """El sha sellado amarra el canon REAL: re-derivar el registro
        vivo da exactamente el sha del evento (round-trip)."""
        led = _led()
        _sellar_familia(led)
        ev = [e for e in led.eventos() if e.accion == "veredicto_evals"][-1]
        import hashlib

        rederivado = hashlib.sha256(
            registry_a_json().encode("utf-8")
        ).hexdigest()
        assert ev.detalles["registry_sha256"] == rederivado


# ── 2 · auto-detección honesta ────────────────────────────────────

class TestAutoDeteccion:
    def test_con_la_marca_el_bundle_es_v4(self) -> None:
        b = _bundle_v4()
        assert b.manifiesto.formato == FORMATO_BUNDLE_V4

    def test_sin_la_marca_es_v3_como_siempre(self) -> None:
        """Ledger de la era 6.3: veredicto_evals SIN registry_sha256
        (se reconstruye a mano el evento viejo) → bundle v3 — la
        historia no se invalida, se extiende."""
        led = _gobierno_v4()
        # parche quirúrgico: quitar la marca del evento (simular era 6.3)
        eventos = led.eventos()
        for ev in eventos:
            if ev.accion == "veredicto_evals":
                object.__setattr__(
                    ev, "detalles",
                    {k: v for k, v in ev.detalles.items()
                     if k not in ("registry_sha256", "registry_version")},
                )
        # re-sellar la cadena con el evento parcheado: un ledger NUEVO
        # con los mismos eventos menos la marca
        led_v63 = _led()
        for ev in eventos:
            if ev.accion == "arranque_guardianes":
                continue  # se re-sella abajo con el reloj fijo
        # camino corto: solo familia + arranque sin marca
        led63 = _led()
        motor = MotorPoliticas(cargar_constitucion(RUTA_CONSTITUCION), led63)
        motor.evaluar_y_registrar(
            actor="a-1", rol="socio", accion="leer", recurso="dashboard/1"
        )
        sellar_arranque(led63, ts=lambda: RELOJ)
        import asyncio

        from club_mcp.ai.red_team import (
            AtacantePresupuestado,
            correr_campania,
            correr_campania_orquestada,
            probes_del_banco,
            registrar_veredicto_rt,
            registrar_veredicto_rt_orquestado,
        )
        from club_mcp.ai.resilience import TokenUsageLedger

        registrar_veredicto_rt(correr_campania(probes=probes_del_banco()), led63)
        atacante = AtacantePresupuestado(TokenUsageLedger(daily_budget=200_000))
        registrar_veredicto_rt_orquestado(
            asyncio.run(correr_campania_orquestada(atacante)), led63
        )
        inf_ev = correr_evals(casos_golden_v1())
        # sellar a mano el veredicto de la era 6.3 (sin la marca)
        detalles = {
            "permitido": inf_ev.permitido,
            "evals_version": inf_ev.evals_version,
            "casos_total": inf_ev.casos_total,
            "genealogia_verificada": inf_ev.genealogia_verificada,
            "metricas": {
                k: v.a_dict() for k, v in sorted(inf_ev.metricas.items())
            },
        }
        led63.registrar(
            actor="evals",
            rol="guardian",
            accion="veredicto_evals",
            recurso="evals/golden",
            detalles=detalles,
        )
        b = PuertoEvidencia(
            cargar_constitucion(RUTA_CONSTITUCION), led63, ts=lambda: RELOJ
        ).emitir()
        assert b.manifiesto.formato == FORMATO_BUNDLE_V3
        assert NOMBRE_MODELOS not in [c.nombre for c in b.componentes]


# ── 3 · el componente es el canon vivo ────────────────────────────

class TestElComponente:
    def test_bundle_v4_lleva_componente_modelos(self) -> None:
        b = _bundle_v4()
        comp = b.componente(NOMBRE_MODELOS)
        d = json.loads(comp.contenido)
        assert d["registry_version"] == REGISTRY_VERSION
        assert d["registry_sha256"] == sha256_registry()
        assert len(d["modelos"]) == len(REGISTRY)

    def test_el_componente_reproduce_el_canon_del_modulo(self) -> None:
        """El canon del componente ES ``registry_a_json()`` del módulo
        (mismos pines · stages · sobres) — el tercero que ya conoce
        el registry del club compara byte a byte."""
        b = _bundle_v4()
        comp = json.loads(b.componente(NOMBRE_MODELOS).contenido)
        canon_modulo = json.loads(registry_a_json())
        for m in comp["modelos"]:
            assert m in canon_modulo["modelos"], (
                f"pin {m.get('pin')} del componente no está en el canon "
                "vivo del registry — el componente miente"
            )

    def test_el_sha_del_componente_se_rederiva_del_canon(self) -> None:
        """Self-verifying: sha256(canon{version, modelos}) == el
        registry_sha256 declarado — la verificación del bundle no
        confía en el sha declarado, lo recalcula."""
        import hashlib

        b = _bundle_v4()
        d = json.loads(b.componente(NOMBRE_MODELOS).contenido)
        rederivado = hashlib.sha256(
            json.dumps(
                {"version": d["registry_version"], "modelos": d["modelos"]},
                ensure_ascii=False, sort_keys=True, separators=(",", ":"),
            ).encode("utf-8")
        ).hexdigest()
        assert rederivado == d["registry_sha256"]

    def test_amarrado_al_veredicto_evals_del_mismo_bundle(self) -> None:
        """El sha del componente == el sha que el evento
        veredicto_evals del MISMO ledger declaró (el amarrado)."""
        led = _gobierno_v4()
        b = PuertoEvidencia(
            cargar_constitucion(RUTA_CONSTITUCION), led, ts=lambda: RELOJ
        ).emitir()
        comp = json.loads(b.componente(NOMBRE_MODELOS).contenido)
        ev = [e for e in led.eventos() if e.accion == "veredicto_evals"][-1]
        assert comp["registry_sha256"] == ev.detalles["registry_sha256"]


# ── 4 · tamper-evident ────────────────────────────────────────────

class TestTamperEvident:
    def _mutado(self) -> str:
        b = _bundle_v4()
        d = json.loads(b.a_json())
        for c in d["componentes"]:
            if c["nombre"] == NOMBRE_MODELOS:
                mods = json.loads(c["contenido"])
                # el ataque: agregar un pin fantasma y parchear el sha
                mods["modelos"].append(
                    {"pin": "gpt-fantasma-9999", "proveedor": "openai",
                     "stage": "default", "descripcion": "pin inyectado",
                     "agentes": [], "presupuesto_request_tokens": 1}
                )
                c["contenido"] = json.dumps(
                    mods, ensure_ascii=False, sort_keys=True,
                    separators=(",", ":"),
                )
        return json.dumps(d)

    def test_registry_mutado_no_verifica(self) -> None:
        ok, msg = verificar_bundle(self._mutado())
        assert not ok
        assert "modelos" in msg or "mutado" in msg

    def test_sha_parcheado_no_verifica(self) -> None:
        """Parchar SOLO el sha (canon intacto) también revienta: el
        amarrado al evento evals es independiente del hash del
        componente — dos verificaciones, un solo hecho."""
        b = _bundle_v4()
        d = json.loads(b.a_json())
        for c in d["componentes"]:
            if c["nombre"] == NOMBRE_MODELOS:
                mods = json.loads(c["contenido"])
                mods["registry_sha256"] = "a" * 64
                c["contenido"] = json.dumps(
                    mods, ensure_ascii=False, sort_keys=True,
                    separators=(",", ":"),
                )
        ok, msg = verificar_bundle(json.dumps(d))
        assert not ok
        assert "modelos" in msg or "mutado" in msg

    def test_bundle_v4_valido_verifica(self) -> None:
        ok, msg = verificar_bundle(_bundle_v4().a_json())
        assert ok, msg
        assert "modelos" in msg


# ── 5 · determinismo y sello ──────────────────────────────────────

class TestDeterminismo:
    def test_mismo_estado_misma_raiz(self) -> None:
        assert raiz_de(_bundle_v4().a_json()) == raiz_de(_bundle_v4().a_json())

    def test_el_sello_declara_los_modelos(self) -> None:
        led = _gobierno_v4()
        PuertoEvidencia(
            cargar_constitucion(RUTA_CONSTITUCION), led, ts=lambda: RELOJ
        ).emitir()
        sello = [
            e for e in led.eventos() if e.accion == "snapshot_evidencia"
        ][-1]
        assert sello.detalles["modelos_sha256"] == sha256_registry()


# ── 6 · la CLI del tercero (v4 + el gap v3 cerrado) ───────────────

class TestCLI:
    def _cli(self, ruta: Path, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(RUTA_CLI), str(ruta), *args],
            capture_output=True, text=True, timeout=120,
        )

    def test_la_cli_duplica_las_constantes_v4(self) -> None:
        texto = RUTA_CLI.read_text(encoding="utf-8")
        assert '"gobierno-evidencia-v4"' in texto
        assert '"gobierno-evidencia-v3"' in texto
        assert '"modelos"' in texto

    def test_la_cli_verifica_el_bundle_v4(self, tmp_path: Path) -> None:
        ruta = tmp_path / "bundle-v4.json"
        ruta.write_text(_bundle_v4().a_json(), encoding="utf-8")
        r = self._cli(ruta)
        assert r.returncode == 0, r.stdout + r.stderr
        assert "modelos" in r.stdout

    def test_la_cli_verifica_el_bundle_v3(self, tmp_path: Path) -> None:
        """EL GAP HALLADO: la CLI solo aceptaba v1/v2 — un bundle v3
        (el formato de la Ola 6.5, el actual de la plataforma)
        reventaba en la máquina del auditor. Este test es el gap
        cerrado en vivo: v3 verifica por la CLI standalone."""
        b = _bundle_v4()
        # construir v3: mismo gobierno pero con el veredicto sin marca
        d = json.loads(b.a_json())
        # truco estructural: re-emitir desde un ledger era-6.3 es el
        # camino largo; acá se verifica que la CLI acepta el FORMATO
        # v3 — se muta el manifiesto a v3 y se quita el componente
        # modelos (la estructura v3 exacta: arranque+familia+gobierno)
        d["manifiesto"]["formato"] = FORMATO_BUNDLE_V3
        d["componentes"] = [
            c for c in d["componentes"] if c["nombre"] != NOMBRE_MODELOS
        ]
        del d["manifiesto"]  # regenerado abajo con raíz limpia
        # re-derivar manifiesto desde los componentes restantes
        import hashlib

        def _sha(t: str) -> str:
            return hashlib.sha256(t.encode("utf-8")).hexdigest()

        def _canon(o: object) -> str:
            return json.dumps(o, ensure_ascii=False, sort_keys=True,
                              separators=(",", ":"))

        nombres = sorted(c["nombre"] for c in d["componentes"])
        hojas = [
            _sha(c["nombre"] + "\n" + c["contenido"]) for c in
            sorted(d["componentes"], key=lambda c: c["nombre"])
        ]
        nivel = list(hojas)
        while len(nivel) > 1:
            if len(nivel) % 2 == 1:
                nivel.append(nivel[-1])
            nivel = [_sha(nivel[i] + nivel[i + 1])
                     for i in range(0, len(nivel), 2)]
        raiz = nivel[0]
        d["manifiesto"] = {
            "formato": FORMATO_BUNDLE_V3,
            "constitucion_sha": b.manifiesto.constitucion_sha,
            "constitucion_version": b.manifiesto.constitucion_version,
            "ledger_eventos": b.manifiesto.ledger_eventos,
            "ledger_epochs": b.manifiesto.ledger_epochs,
            "snapshot_ts": b.manifiesto.snapshot_ts,
            "componentes": [[n, h] for n, h in zip(nombres, hojas)],
            "raiz_bundle": raiz,
        }
        ruta = tmp_path / "bundle-v3.json"
        ruta.write_text(json.dumps(d), encoding="utf-8")
        r = self._cli(ruta)
        assert r.returncode == 0, r.stdout + r.stderr
        assert "arranque" in r.stdout

    def test_la_cli_rechaza_modelos_mutado(self, tmp_path: Path) -> None:
        ruta = tmp_path / "mutado.json"
        ruta.write_text(
            json.dumps(json.loads(TestTamperEvident()._mutado())),
            encoding="utf-8",
        )
        r = self._cli(ruta)
        assert r.returncode == 1
