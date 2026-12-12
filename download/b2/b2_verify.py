"""B2 sandbox verification — reports.get_board_report functional test.

Run: cd backend && PYTHONPATH=src .venv-b2/bin/python ../../scripts/b2_verify.py
"""
from __future__ import annotations

import asyncio
import sys

FAILURES: list[str] = []


def check(label: str, cond: bool, extra: str = "") -> None:
    status = "PASS" if cond else "FAIL"
    suffix = f" — {extra}" if (extra and not cond) else ""
    print(f"  [{status}] {label}{suffix}")
    if not cond:
        FAILURES.append(label)


async def main() -> None:
    from club_mcp.bootstrap import get_runtime

    rt = get_runtime()

    # 1) resolve por compat
    r = rt.registry.resolve("reports", "get_board_report")
    check("resolve reports.get_board_report", r.spec.name == "get_board_report" and r.via_compat)

    agent = next(a for a in rt.agents if a.agent_name == "executive_dashboard")

    # 2) ejecución create-on-demand (period válido, no existente)
    out = await agent.get_board_report(period="2026-Q3")
    check("create-on-demand status success", out.get("status") == "success", str(out)[:200])
    report = out.get("report", {})
    check("report id presente", bool(report.get("id")))
    check("report year/quarter", report.get("year") == 2026 and report.get("quarter") == "Q3")
    check("report shape BoardReportData", all(
        k in report for k in (
            "executive_summary", "membership_analysis", "financial_performance",
            "operational_excellence", "member_satisfaction",
            "strategic_recommendations", "risk_assessment", "outlook", "status",
        )
    ))

    # 3) segunda llamada = read (mismo id → persistido)
    out2 = await agent.get_board_report(period="2026-Q3")
    report2 = out2.get("report", {})
    check("read posterior devuelve mismo id", report2.get("id") == report.get("id"))

    # 4) periodo inválido
    out3 = await agent.get_board_report(period="nonsense")
    check("period inválido → error", out3.get("status") == "error" and "YYYY-Qn" in out3.get("message", ""))

    # 5) HTTP smoke directo del endpoint del agente via runtime registry spec
    check("AUTO (sin HITL)", r.spec.approval == "auto", str(r.spec.approval))

    # 6) HTTP end-to-end: token admin → POST /api/agents/reports/get_board_report (compat)
    from club_mcp.auth.jwt_service import create_token_pair
    from fastapi.testclient import TestClient

    from club_mcp.api.app import app

    client = TestClient(app)
    admin_pair = create_token_pair("usr-admin-1", "admin", "Admin Smoke")
    admin_tok = admin_pair.access_token
    resp = client.post(
        "/api/agents/reports/get_board_report",
        json={"params": {"period": "2026-Q4"}},
        headers={"Authorization": f"Bearer {admin_tok}"},
    )
    body = resp.json()
    check("HTTP POST compat 200", resp.status_code == 200, f"{resp.status_code} {str(body)[:180]}")
    check("HTTP report Q4 created-on-demand", body.get("status") == "success"
          and body.get("report", {}).get("quarter") == "Q4")
    check("HTTP Deprecation header (compat)", resp.headers.get("deprecation") == "true")

    # 7) HTTP segunda llamada = read del mismo id (persistido)
    resp2 = client.post(
        "/api/agents/reports/get_board_report",
        json={"params": {"period": "2026-Q4"}},
        headers={"Authorization": f"Bearer {admin_tok}"},
    )
    body2 = resp2.json()
    check("HTTP read posterior mismo id", body2.get("report", {}).get("id")
          == body.get("report", {}).get("id"))

    # 8) HTTP params inválidos
    resp3 = client.post(
        "/api/agents/reports/get_board_report",
        json={"params": {"period": "2024"}},
        headers={"Authorization": f"Bearer {admin_tok}"},
    )
    check("HTTP period inválido → status error en body", resp3.status_code == 200
          and resp3.json().get("status") == "error")

    # 9) RBAC: VIEW_DASHBOARD es de admin/staff — socio → 403 (informe de junta
    #    directiva es lectura de directiva, no de socio)
    socio_tok = create_token_pair("usr-socio-1", "socio", "Socio Smoke").access_token
    resp4 = client.post(
        "/api/agents/reports/get_board_report",
        json={"params": {"period": "2026-Q4"}},
        headers={"Authorization": f"Bearer {socio_tok}"},
    )
    check("HTTP socio → 403 (VIEW_DASHBOARD es de directiva)", resp4.status_code == 403, str(resp4.status_code))

    print()
    if FAILURES:
        print(f"✗ B2 VERIFY: {len(FAILURES)} fallo(s): {FAILURES}")
        sys.exit(1)
    print("✓ B2 VERIFY VERDE: resolve + create-on-demand + read + invalid + AUTO + HTTP compat + RBAC (admin 200, socio 403)")


if __name__ == "__main__":
    asyncio.run(main())
