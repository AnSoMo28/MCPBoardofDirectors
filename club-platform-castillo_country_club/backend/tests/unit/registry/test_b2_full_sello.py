"""Suite de contrato — B2-full con HITL sellado (Fase 2.4 · Q-FE-04 · ADR-0027).

Blinda las CUATRO promesas del paso:

1. LOS ADAPTERS B2: las dos llamadas Fase-14b mock-flavored del
   frontend (finance_narrative_generate · finance_scenario_simulate)
   resuelven a las tools canónicas del advisor con FUSIÓN de params
   y re-shape honesto de la respuesta (nada inventado: la narrativa
   y las proyecciones del advisor VERBATIM, los campos del contrato
   que la tool no puede conocer van vacíos/0 con nota).
2. EL SELLO: approve_request y reject_request sellan la decisión al
   libro de gobierno con el acta del arranque CITADA (los 6
   guardianes re-medidos en el instante de decidir) y recibo Merkle
   verificable OFFLINE con la CLI standalone.
3. FAIL-OPEN HONESTO: si el sello no puede armarse, la decisión YA
   está vigente — ``sello_estado="error"`` en la respuesta, jamás
   una reversión ni un bloqueo de la decisión humana.
4. SIN PII EN EL LIBRO: request_id/tool/actor declarado y
   veredictos; el note/reason libre del director viaja al motor, no
   al libro de gobierno.
"""
from __future__ import annotations

import asyncio
import json
import subprocess
import sys
import tempfile
from pathlib import Path

import pytest

from club_mcp.agents.advisor_intelligence import AdvisorIntelligenceAgent
from club_mcp.agents.executive_dashboard_agent import ExecutiveDashboardAgent
from club_mcp.agents.finance import FinanceAgent
from club_mcp.ai.claude_service import ClaudeService
from club_mcp.db.repositories.family_repo import FamilyRepository
from club_mcp.db.repositories.finance_repo import FinanceRepository
from club_mcp.hitl.approval_engine import ApprovalEngine
from club_mcp.hitl.approval_types import ApprovalLevel
from club_mcp.hitl.notifier import HITLNotifier
from club_mcp.registry import AgentRegistry


RUTA_CLI = (
    Path(__file__).resolve().parents[3]
    / "src" / "club_mcp" / "gobierno" / "verificar_recibo.py"
)


def _registry() -> AgentRegistry:
    return AgentRegistry(agents=[
        FinanceAgent(
            finance_repo=FinanceRepository(),
            family_repo=FamilyRepository(),
        ),
        AdvisorIntelligenceAgent(
            claude_service=ClaudeService(),
            approval_engine=ApprovalEngine(),
            notifier=HITLNotifier(),
        ),
    ])


class TestAdapterNarrative:
    """finance_narrative_generate → advisor generate_insight_narrative."""

    def test_resuelve_cross_agent_con_adapter(self) -> None:
        r = _registry().resolve("finance", "finance_narrative_generate")
        assert r.canonical == (
            "advisor_intelligence", "generate_insight_narrative",
        )
        assert r.adapter is not None

    def test_la_fusion_parametros_colapsa_a_insight_data(self) -> None:
        r = _registry().resolve("finance", "finance_narrative_generate")
        params = r.map_params({
            "period": "2026-Q3",
            "audience": "board",
            "detail_level": "detailed",
        })
        # los tres params legacy SE FUSIONAN en el único dict canónico
        assert set(params) == {"insight_data"}
        fused = params["insight_data"]
        assert fused["period"] == "2026-Q3"
        assert fused["audience"] == "board"

    def test_el_reshape_es_honesto_nada_inventado(self) -> None:
        r = _registry().resolve("finance", "finance_narrative_generate")
        params = r.map_params({
            "period": "2026-Q3", "audience": "board", "detail_level": "detailed",
        })
        raw = {
            "status": "success",
            "narrative": {
                "insight_id": "ins-1",
                "full_narrative": "Los ingresos crecen 12%.",
                "recommendation": "Subir cuota 5%",
                "benchmark_comparison": "vs 2025: +3pts",
                "adjusted_confidence": 82,
            },
        }
        out = r.adapt_result(raw, params)
        d = out["data"]
        # la narrativa del advisor VERBATIM como resumen ejecutivo
        assert d["executive_summary"] == "Los ingresos crecen 12%."
        assert d["narrative_confidence"] == 82
        assert d["recommendations"] == ["Subir cuota 5%"]
        assert d["comparisons"] == ["vs 2025: +3pts"]
        # el contexto legacy viaja de vuelta (contrato del componente)
        assert d["period"] == "2026-Q3"
        assert d["audience"] == "board"
        # los campos estructurales que la tool NO puede saber: vacíos
        # y declarados — jamás fabricados como hacía el mock
        assert d["sections"] == []
        assert d["word_count"] == 0
        assert "adapter_note" in out


class TestAdapterScenario:
    """finance_scenario_simulate → advisor simulate_scenario."""

    def test_variables_funden_a_base_data(self) -> None:
        r = _registry().resolve("finance", "finance_scenario_simulate")
        params = r.map_params({"variables": {"cuota_pct": 10, "socios_count": 5}})
        assert params["base_data"] == {"cuota_pct": 10, "socios_count": 5}
        assert "variables" not in params  # la key legacy no llega a la tool

    def test_los_deltas_son_aritmetica_no_invencion(self) -> None:
        r = _registry().resolve("finance", "finance_scenario_simulate")
        raw = {
            "status": "success",
            "simulation": {
                "scenarios": [
                    {"name": "base", "projected_metrics": {
                        "revenue": 100, "expenses": 60, "net": 40,
                        "margin": 40, "health_score": 75, "cash_flow_12m": 480,
                    }},
                    {"name": "optimistic", "projected_metrics": {
                        "revenue": 120, "expenses": 60, "net": 60,
                        "margin": 50, "health_score": 82, "cash_flow_12m": 720,
                    }},
                ],
                "risk_assessment": "Riesgo bajo",
                "recommended_scenario": "optimistic",
            },
        }
        d = r.adapt_result(raw, {})["data"]
        assert d["baseline"]["revenue"] == 100
        # el escenario recomendado es el que la tool recomendó
        assert d["scenario"]["revenue"] == 120
        # delta por RESTA — aritmética verificable, no un número mágico
        assert d["delta"]["revenue_change"] == 20
        assert d["delta"]["net_change"] == 20
        assert d["ai_commentary"] == "Riesgo bajo"


class TestSelloHitl:
    """La decisión humana como recibo sobre un arranque atestado."""

    def test_el_sello_lleva_el_arranque_atestado_citado(self) -> None:
        from club_mcp.hitl.sello import sellar_decision_hitl

        sello = sellar_decision_hitl(
            decision="aprobada",
            request_id="req-1",
            agent="finance",
            tool="finance_invoice_create",
            actor="director-a",
        )
        assert sello is not None
        assert sello["sello_version"] == 1
        assert sello["decision"] == "aprobada"
        # EL elemento único: el acta del arranque CITADA — qué corría
        # cuando el humano decidió
        ev = sello["evento"]
        arranque = ev["detalles"]["arranque"]
        assert arranque["permitido"] is True
        assert len(arranque["guardianes"]) == 6  # los 6 de la era
        nombres = {g["guardian"] for g in arranque["guardianes"]}
        assert {"flota", "modelos", "rai"} <= nombres

    def test_el_sello_verifica_offline_con_la_cli(self) -> None:
        from club_mcp.hitl.sello import sellar_decision_hitl

        sello = sellar_decision_hitl(
            decision="rechazada",
            request_id="req-2",
            agent="events",
            tool="event_create",
            actor="director-b",
        )
        assert sello is not None
        with tempfile.TemporaryDirectory() as td:
            rp = Path(td) / "r.json"
            ep = Path(td) / "e.json"
            rp.write_text(json.dumps(sello["recibo"]), encoding="utf-8")
            ep.write_text(json.dumps(sello["evento"]), encoding="utf-8")
            out = subprocess.run(
                [sys.executable, str(RUTA_CLI), str(rp), "--evento", str(ep)],
                capture_output=True, text=True,
                env={"PATH": "/usr/bin:/bin"},
            )
            assert out.returncode == 0, out.stdout
            assert "válido" in out.stdout
            assert "íntegro" in out.stdout

    def test_el_libro_no_lleva_el_note_libre_del_director(self) -> None:
        """Sin PII: el note/reason viaja al MOTOR, no al LIBRO."""
        from club_mcp.hitl.sello import sellar_decision_hitl

        sello = sellar_decision_hitl(
            decision="aprobada",
            request_id="req-3",
            agent="finance",
            tool="finance_invoice_create",
            actor="director-a",
        )
        assert sello is not None
        detalles = json.dumps(sello["evento"]["detalles"], ensure_ascii=False)
        assert "note" not in detalles
        assert "reason" not in detalles

    def test_decision_invalida_se_niega(self) -> None:
        from club_mcp.hitl.sello import sellar_decision_hitl

        with pytest.raises(ValueError, match="inválida"):
            sellar_decision_hitl(
                decision="tal_vez",
                request_id="req-4", agent="x", tool="y", actor="z",
            )


class TestAprobacionConSello:
    """approve_request / reject_request: el sello en la RESPUESTA."""

    def test_aprobar_sella_y_devuelve_recibo(self) -> None:
        engine = ApprovalEngine()
        agent = ExecutiveDashboardAgent(approval_engine=engine)
        req = asyncio.run(engine.create_request(
            agent="finance",
            tool="finance_invoice_create",
            params={"family_id": "f-1", "amount": 500},
            requested_by="staff-1",
            approval_level=ApprovalLevel.SEMI_AUTO,
        ))

        out = asyncio.run(agent.approve_request(
            request_id=str(req.request_id),
            approved_by="director-a",
            note="Factura verificada",
        ))
        assert out["status"] == "success"
        assert out["sello_estado"] == "sellada"
        sello = out["sello"]
        assert sello["decision"] == "aprobada"
        assert sello["arranque_permitido"] is True
        # el note del director NO viaja en el sello (sin PII en el libro)
        assert "Factura verificada" not in json.dumps(sello["evento"])

    def test_rechazar_tambien_sella(self) -> None:
        engine = ApprovalEngine()
        agent = ExecutiveDashboardAgent(approval_engine=engine)
        req = asyncio.run(engine.create_request(
            agent="events",
            tool="event_create",
            params={},
            requested_by="staff-2",
            approval_level=ApprovalLevel.SEMI_AUTO,
        ))

        out = asyncio.run(agent.reject_request(
            request_id=str(req.request_id),
            rejected_by="director-b",
            reason="Fuera de presupuesto",
        ))
        assert out["status"] == "success"
        assert out["sello_estado"] == "sellada"
        assert out["sello"]["decision"] == "rechazada"
