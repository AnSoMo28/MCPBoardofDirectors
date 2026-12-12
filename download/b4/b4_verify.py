"""b4_verify — verificación funcional E2E de B4 (event reads + aliases + VI-parity).

Correr desde backend/:
    uv run python ../../download/b4/b4_verify.py
"""
from __future__ import annotations

import asyncio
import sys

PASS = 0
FAIL = 0


def check(label: str, cond: bool) -> None:
    global PASS, FAIL
    print(f"  [{'PASS' if cond else 'FAIL'}] {label}")
    PASS, FAIL = PASS + (1 if cond else 0), FAIL + (0 if cond else 1)


async def main() -> None:
    from club_mcp.bootstrap import get_runtime
    from club_mcp.db.repositories.event_repo import EventRepository
    from club_mcp.models.event import EventCreate

    rt = get_runtime()
    reg = rt.registry

    # ── Registry: total ──
    check("207 tools en registro", reg.total_tools == 207)

    # ── Aliases B4 (incluye agent-level events) ──
    for legacy, tool, target in (
        ("events", "get_event", "event_orchestrator.get_event"),
        ("events", "list_events", "event_orchestrator.list_events"),
        ("finance", "decision_simulate", "advisor_intelligence.simulate_scenario"),
        ("age_group", "get_activity_health_score", "age_group.get_age_group_health_score"),
        ("guest_management", "guest_management_insights", "guest_management.get_guest_analytics_enhanced"),
    ):
        r = reg.resolve(legacy, tool)
        check(f"resolve {legacy}.{tool} → {target}",
              f"{r.spec.agent}.{r.spec.name}" == target and r.via_compat)

    # ── get_event / list_events funcionales ──
    agent = next(a for a in rt.agents if a.agent_name == "event_orchestrator")
    seed = {
        "title": "Fiesta B4", "description": "x", "category": "festive",
        "event_type": "open", "date_start": "2025-12-31T18:00:00",
        "date_end": "2026-01-01T02:00:00", "location": "Jardín",
        "max_capacity": 500, "pricing_model": "paid", "price_per_person": 25000.0,
        "is_members_only": True, "allow_guests": True, "max_guests_per_family": 4,
        "requires_rsvp": True, "tags": ["b4"], "created_by": "admin_001",
    }
    ev = agent.event_repo.create_event(EventCreate(**seed))
    agent.event_repo.create_event(EventCreate(**{**seed, "title": "Tenis B4", "category": "sports"}))

    r = await agent.get_event(ev.id)
    check("get_event: success + event completo", r["status"] == "success" and r["event"]["id"] == ev.id)
    nf = await agent.get_event("no-existe")
    check("get_event: not_found", nf["status"] == "not_found")
    lst = await agent.list_events()
    check("list_events: 2 seeded", lst["status"] == "success" and lst["total"] == 2)
    cat = await agent.list_events(category="sports")
    check("list_events: filtro category", cat["total"] == 1 and cat["events"][0]["title"] == "Tenis B4")
    inv = await agent.list_events(page=0)
    check("list_events: page inválida → error", inv["status"] == "error")

    # ── HTTP: events legacy key via dispatch ──
    from fastapi.testclient import TestClient
    from club_mcp.api.app import app
    from club_mcp.auth.jwt_service import create_token_pair

    client = TestClient(app)
    pair = create_token_pair(user_id="admin", role="admin", name="Auditor B4")
    headers = {"Authorization": f"Bearer {pair.access_token}"}

    resp = client.post("/api/agents/events/get_event",
                       json={"params": {"event_id": ev.id}}, headers=headers)
    check("HTTP events.get_event 200 (agent-alias dispatch)",
          resp.status_code == 200 and resp.json().get("event", {}).get("id") == ev.id)
    resp = client.post("/api/agents/events/list_events",
                       json={"params": {}}, headers=headers)
    check("HTTP events.list_events 200 + shape",
          resp.status_code == 200 and "events" in resp.json())
    resp = client.post("/api/agents/hitl/get_pending_approvals",
                       json={"params": {}}, headers=headers)
    check("HTTP hitl.get_pending_approvals 200 (agent-alias)",
          resp.status_code == 200 and "items" in resp.json())

    print()
    if FAIL:
        print(f"✗ B4 VERIFY: {FAIL} fallo(s), {PASS} pass")
        sys.exit(1)
    print(f"✓ B4 VERIFY VERDE: events reads + aliases B4 + HTTP legacy dispatch ({PASS} checks)")


if __name__ == "__main__":
    asyncio.run(main())
