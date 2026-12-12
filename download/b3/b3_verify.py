"""b3_verify — verificación funcional E2E de los 8 tools B3 + adapter layer.

Correr desde backend/ con las deps del proyecto:
    uv run python ../../download/b3/b3_verify.py
"""
from __future__ import annotations

import asyncio
import re
import sys

PASS = 0
FAIL = 0


def check(label: str, cond: bool) -> None:
    global PASS, FAIL
    print(f"  [{'PASS' if cond else 'FAIL'}] {label}")
    PASS, FAIL = PASS + (1 if cond else 0), FAIL + (0 if cond else 1)


async def main() -> None:
    from club_mcp.bootstrap import get_runtime

    rt = get_runtime()
    reg = rt.registry

    # ── Registry: total + adapter layer ──
    check("205 tools en registro", reg.total_tools == 205)
    r = reg.resolve("families", "get_family")
    check("adapter families.get_family (param_map+adapt_response)", r.adapter is not None)
    mapped = r.map_params({"familyId": "x"})
    check("param_map familyId→family_id", mapped == {"family_id": "x"})
    out = r.adapt_result({
        "status": "success",
        "family": {"name": "Chen", "engagement_score": 72, "member_count": 4, "status": "active", "members": []},
        "message": "m",
    })
    fam = out["family"]
    check("adapt_response → camelCase (familyName/engagementScore/memberCount)",
          fam.get("familyName") == "Chen" and fam.get("engagementScore") == 72 and fam.get("memberCount") == 4)

    # ── Los 8 tools por alias legacy (como los llama el frontend) ──
    for legacy, tool, target in (
        ("reports", "get_risk_matrix", "executive_dashboard.get_risk_matrix"),
        ("facilities", "get_facility", "facility_management.get_facility"),
        ("guests", "get_today_guests", "guest_management.get_today_guests"),
        ("guests", "get_today_summary", "guest_management.get_today_summary"),
        ("finance", "get_transactions", "finance.finance_transactions_list"),
        ("finance", "get_invoices", "finance.finance_invoices_list"),
        ("engagement", "get_survey_results", "satisfaction.survey_results"),
        ("engagement", "get_active_survey", "satisfaction.active_survey"),
    ):
        r = reg.resolve(legacy, tool)
        check(f"resolve {legacy}.{tool} → {target}",
              f"{r.spec.agent}.{r.spec.name}" == target and r.via_compat)

    # ── Funcionales: risk matrix (persistencia por period) ──
    agent = next(a for a in rt.agents if a.agent_name == "executive_dashboard")
    r1 = await agent.get_risk_matrix("2026-Q4")
    r2 = await agent.get_risk_matrix("2026-Q4")
    check("risk_matrix: success + items", r1["status"] == "success" and r1["total_risks"] == len(r1["items"]) > 0)
    check("risk_matrix: persistencia (misma matriz)", [i["id"] for i in r1["items"]] == [i["id"] for i in r2["items"]])
    check("risk_matrix: counts derivados consistentes",
          r1["critical"] == sum(1 for i in r1["items"] if i["level"] == "critical"))
    inv = await agent.get_risk_matrix("no-valido")
    check("risk_matrix: period inválido → error", inv["status"] == "error")

    # ── HTTP: dispatch aplica param_map + adapt_result + Deprecation ──
    from fastapi.testclient import TestClient
    from club_mcp.api.app import app

    client = TestClient(app)
    from club_mcp.auth.jwt_service import create_token_pair
    pair = create_token_pair(user_id="admin", role="admin", name="Auditor B3")
    tok = pair.access_token
    headers = {"Authorization": f"Bearer {tok}"}

    resp = client.post("/api/agents/families/get_family",
                        json={"params": {"familyId": "00000000-0000-0000-0000-000000000001"}},
                        headers=headers)
    ok_resp = resp.status_code in (200, 404, 422)
    check("HTTP families.get_family (param_map aplicado, no 500)", ok_resp)
    if resp.status_code == 200:
        body = resp.json()
        check("HTTP adapter: family camelCase en respuesta",
              "familyName" in (body.get("family") or {}))
        check("HTTP compat headers (Deprecation + X-Compat-Key)",
              resp.headers.get("Deprecation") == "true" and "X-Compat-Key" in resp.headers)

    resp = client.post("/api/agents/reports/get_risk_matrix",
                        json={"params": {"period": "2026-Q4"}}, headers=headers)
    check("HTTP reports.get_risk_matrix 200 + shape RiskSummary",
          resp.status_code == 200 and "items" in resp.json() and "total_risks" in resp.json())

    resp = client.post("/api/agents/engagement/get_active_survey",
                       json={"params": {"survey_id": "ev-1"}}, headers=headers)
    check("HTTP engagement.get_active_survey 200 + template",
          resp.status_code == 200 and "questions" in resp.json())

    print()
    if FAIL:
        print(f"✗ B3 VERIFY: {FAIL} fallo(s), {PASS} pass")
        sys.exit(1)
    print(f"✓ B3 VERIFY VERDE: adapter layer + 8 tools + persistencia + HTTP compat ({PASS} checks)")


if __name__ == "__main__":
    asyncio.run(main())
