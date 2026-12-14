"""Manifiesto de la flota de agentes — Ola 5.1 (Q-IAC-01).

PISO (lo que un auditor top exige): registro declarativo versionado de
los 19 agentes MCP — identidad, clase, tools con nivel de aprobación,
tipo (workflow de datos vs agente LLM), dueño — verificable contra el
árbol real en CI.

ELEMENTO ÚNICO (LEY 12): el manifest es EJECUTABLE con LÍNEA DE FALLA
INDIVIDUAL — la validación compara campo por campo y agente por agente
contra la flota viva, y un edit sin bump de ``version`` falla NOMBRANDO
el agente y el campo exactos (la constitución ejecutable de Ola 4.2,
aplicada al registro de inteligencia). Y el veredicto del guardian
(``ai.guardian``) se sella al ledger de gobierno: **el registro de
agentes no es un archivo — es un evento del gobierno.**

Taxonomía (ficha F35, Anthropic *Building Effective Agents*): la
primera pregunta del censo es workflows vs agents. Los flujos del club
son mayoritariamente WORKFLOWS de datos con gates (13 de 19); solo los
de inteligencia/exploración son agentes LLM de verdad (6 de 19). El
manifest lo declara por agente — sin campos vacíos que mientan.

Contrato por agente (ficha F30, *OSS AI Company*): cada entrada declara
goal (descripción), tools (los canales, ficha F08) y dueño — "la
frontera agente→agente ES frontera de API": un agente sin contrato es
una starring count, no un componente auditado.

Linaje (ficha F01, ADAS): agents-as-code — el agente descrito en
CÓDIGO con metadata es el artefacto registrable; ``prompts`` amarra la
identidad al prompt versionado (RV-1 cerró el circuito costo↔evidencia
y el sha del template vive en el prompt_registry).

Por qué Python declarativo y no JSON (ADR-0014): la constitución
(4.2) es JSON porque la EDITA un tercero y la consume el motor; el
manifest lo produce y consume el MISMO paquete — en Python obtiene
tipos concretos, import estático en tests sin I/O, y cero drift de
formato. ``sha256()`` lo vuelve portable (6.4 lo exporta al bundle).

REGLAS (no convenciones):
- Editar cualquier entrada exige bump de ``MANIFEST_VERSION`` — el
  guardian hace cumplir la línea de falla nombrando agente+campo.
- Determinismo total: ``a_json()`` usa canon de claves ordenadas; dos
  ejecuciones producen el mismo sha256 (sin reloj, sin red).
- Sin PII: nombres canónicos, hashes y niveles — nada de socios.
- La flota viva es la fuente de verdad; este manifest es su espejo
  VERIFICADO. Agregar un agente sin registrarlo aquí = DENY del
  guardian (default-DENY: el agente no existe para el gobierno).

Cableado: ``club_mcp.bootstrap`` llama a ``club_mcp.ai.guardian.
verificar_flota()`` tras instanciar la flota y antes del AgentRegistry
(ADR-0014 §5). La superficie MCP NO se toca: 19/207/207 intacta.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any

from club_mcp.gobierno.ledger import canon


# ── Versión del manifest ──────────────────────────────────────────

MANIFEST_VERSION = 2
"""Bump OBLIGATORIO en todo edit de cualquier entrada (el guardian
falla el CI nombrando agente+campo si el sha cambia sin bump).
v2 (G70·D1): member_360 +list_members — catálogo para autocomplete
de formularios de reserva (207→208 tools)."""

# ── Contrato ──────────────────────────────────────────────────────

TIPO_AGENTE_LLM = "agente_llm"
TIPO_WORKFLOW_DATOS = "workflow_datos"
"""Taxonomía F35: el LLM dirige su proceso (agente) vs rutas de código
predefinidas sobre datos (workflow). Declarar cuál es cuál ES la
auditoría — un 'agente' sin LLM miente en el censo."""

NIVELES_APROBACION: tuple[str, ...] = ("auto", "semi_auto", "hitl", "always_human")
"""Los 4 niveles vivos del ApprovalLevel del árbol (orden por riesgo)."""

DUENO_DEFAULT = "platform"

PRESUPUESTO_DEFAULT_LLAMADAS = 200
"""Tope de llamadas LLM/día por agente (la economía del motor 4.2 ya
hace cumplir el presupuesto del ACTOR; esta cifra declara el orden de
magnitud autorizado por agente en el censo — MG-04 en 5.2 lo amarra
al presupuesto por request)."""


@dataclass(frozen=True)
class AgenteSpec:
    """Contrato declarativo de UN agente de la flota.

    La "frontera de API" de F30: goal (descripcion), canales (tools),
    y el dueño que responde por él. ``clase`` y ``modulo`` amarran el
    registro al árbol real — el guardian los verifica contra vivo.
    """

    nombre: str
    modulo: str
    clase: str
    descripcion: str
    tipo: str
    dueño: str = DUENO_DEFAULT
    tools: dict[str, str] = field(default_factory=dict)
    modelo: str | None = None
    presupuesto_llamadas: int | None = None
    prompts: tuple[str, ...] = ()

    def __post_init__(self) -> None:
        if self.tipo not in (TIPO_AGENTE_LLM, TIPO_WORKFLOW_DATOS):
            raise ValueError(
                f"agente '{self.nombre}': tipo '{self.tipo}' inválido — "
                f"esperado {TIPO_AGENTE_LLM} o {TIPO_WORKFLOW_DATOS}"
            )
        if self.tipo == TIPO_AGENTE_LLM and not self.modelo:
            raise ValueError(
                f"agente '{self.nombre}': un agente_llm DECLARA modelo "
                "(un agente sin modelo declarado miente en el censo)"
            )
        if self.tipo == TIPO_WORKFLOW_DATOS and self.modelo is not None:
            raise ValueError(
                f"agente '{self.nombre}': un workflow_datos no declara "
                "modelo (si llama LLM, es agente_llm — recategorizar)"
            )
        for tool, nivel in self.tools.items():
            if nivel not in NIVELES_APROBACION:
                raise ValueError(
                    f"agente '{self.nombre}' tool '{tool}': nivel "
                    f"'{nivel}' no es un ApprovalLevel vivo del árbol"
                )

    def a_json(self) -> str:
        """Canon determinista de la entrada (para hash y export)."""
        return canon(self.a_dict())

    def a_dict(self) -> dict[str, Any]:
        d: dict[str, Any] = {
            "nombre": self.nombre,
            "modulo": self.modulo,
            "clase": self.clase,
            "descripcion": self.descripcion,
            "tipo": self.tipo,
            "dueño": self.dueño,
            "tools": self.tools,
        }
        if self.modelo is not None:
            d["modelo"] = self.modelo
        if self.presupuesto_llamadas is not None:
            d["presupuesto_llamadas"] = self.presupuesto_llamadas
        if self.prompts:
            d["prompts"] = list(self.prompts)
        return d


# ── La flota declarada (espejo verificado de _AGENT_MODULES) ──────
# Generado desde el censo vivo del árbol (ADR-0014): cada entrada
# refleja módulo, clase, agent_name, tools y approval levels REALES.
# Editar una entrada ⇒ bump MANIFEST_VERSION (el guardian nombra el diff).

FLOTA: tuple[AgenteSpec, ...] = (
    AgenteSpec(
        nombre="family_profile",
        modulo="family_profile",
        clase="FamilyProfileAgent",
        descripcion="Gestion de perfiles familiares e inteligencia",
        tipo=TIPO_AGENTE_LLM,
        dueño="platform",
        tools={
            "family_create_profile": "hitl",
            "family_engagement_plan": "auto",
            "family_360_insight": "auto",
            "family_get_activity_history": "auto",
            "family_get_profile": "auto",
            "family_get_social_graph": "auto",
            "family_lifecycle_analysis": "auto",
            "family_milestone_tracker": "auto",
            "family_predict_churn": "auto",
            "family_recommend_activities": "auto",
            "family_search": "auto",
            "family_set_preferences": "semi_auto",
            "family_social_graph_enriched": "auto",
            "family_social_match": "auto",
            "family_update_members": "hitl",
            "family_update_profile": "semi_auto",
        },
        modelo="claude-sonnet-4-20250514",
        presupuesto_llamadas=PRESUPUESTO_DEFAULT_LLAMADAS,
        prompts=(
            "agent.family_profile",
            "message.welcome_new_family",
        ),
    ),
    AgenteSpec(
        nombre="event_orchestrator",
        modulo="event_orchestrator",
        clase="EventOrchestratorAgent",
        descripcion="Orquestación completa de eventos del club",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "event_build_program": "semi_auto",
            "event_clone_template": "semi_auto",
            "event_conflict_detection": "auto",
            "event_coordinate_vendors": "hitl",
            "event_create": "hitl",
            "event_generate_report": "semi_auto",
            "event_get_analytics": "auto",
            "event_get_calendar": "auto",
            "event_get_calendar_enhanced": "auto",
            "event_manage_capacity": "auto",
            "event_manage_rsvps": "auto",
            "get_event": "auto",
            "list_events": "auto",
        },
    ),
    AgenteSpec(
        nombre="age_group",
        modulo="age_group",
        clase="AgeGroupAgent",
        descripcion="Inteligencia generacional — actividades, balance demográfico, predicciones y engagement por grupo etario",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "age_group_get_activities": "auto",
            "age_group_get_demographics": "auto",
            "age_group_get_participation": "auto",
            "age_group_list": "auto",
            "age_group_recommend_activities": "auto",
            "age_group_register_activity": "hitl",
            "age_group_update_activity": "semi_auto",
            "generate_age_group_engagement_proposals": "auto",
            "get_age_group_forecast": "auto",
            "get_age_group_health_score": "auto",
            "get_generational_analytics": "auto",
        },
    ),
    AgenteSpec(
        nombre="finance",
        modulo="finance",
        clase="FinanceAgent",
        descripcion="Gestión financiera: gastos, facturas, pagos y reportes",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "finance_account_status": "auto",
            "finance_board_briefing": "semi_auto",
            "finance_budget_check": "auto",
            "finance_category_update": "semi_auto",
            "finance_expense_create": "hitl",
            "finance_invoice_create": "hitl",
            "finance_invoices_list": "auto",
            "finance_payment_process": "hitl",
            "finance_report_generate": "semi_auto",
            "finance_transactions_list": "auto",
            "generate_ai_analysis": "auto",
            "get_budget_variance": "auto",
            "get_cashflow_forecast": "auto",
            "get_financial_health_score": "auto",
            "get_financial_summary": "auto",
            "get_seasonal_analysis": "auto",
        },
    ),
    AgenteSpec(
        nombre="wellness",
        modulo="wellness",
        clase="WellnessAgent",
        descripcion="Gestión de bienestar: fitness, spa, nutrición y salud",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "wellness_activity_log": "auto",
            "wellness_anomalies": "auto",
            "wellness_correlate": "auto",
            "wellness_goal_list": "auto",
            "wellness_goal_set": "semi_auto",
            "wellness_insights": "auto",
            "wellness_predict": "auto",
            "wellness_profile_get": "auto",
            "wellness_profile_update": "semi_auto",
            "wellness_recommendations": "auto",
            "wellness_report": "auto",
            "wellness_schedule_class": "hitl",
        },
    ),
    AgenteSpec(
        nombre="compliance",
        modulo="compliance",
        clase="ComplianceAgent",
        descripcion="Gestión de cumplimiento normativo, auditorías y certificaciones",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "compliance_alert_create": "semi_auto",
            "compliance_alert_list": "auto",
            "compliance_audit_create": "hitl",
            "compliance_audit_get": "auto",
            "compliance_check_run": "semi_auto",
            "compliance_document_register": "hitl",
            "compliance_report_generate": "auto",
        },
    ),
    AgenteSpec(
        nombre="sports_recreation",
        modulo="sports_recreation_agent",
        clase="SportsRecreationAgent",
        descripcion="Gestión de deportes y recreación",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "coordinate_coaching": "auto",
            "generate_sports_proposals": "auto",
            "get_equipment_availability": "auto",
            "get_sports_analytics": "auto",
            "get_sports_calendar": "auto",
            "get_sports_health_summary": "auto",
            "get_sports_recommendations": "auto",
            "manage_court_reservations": "auto",
            "manage_fitness_classes": "auto",
            "manage_sport_leagues": "hitl",
            "organize_tournament": "hitl",
        },
    ),
    AgenteSpec(
        nombre="cultural_social",
        modulo="cultural_social_agent",
        clase="CulturalSocialAgent",
        descripcion="Gestión cultural y social",
        tipo=TIPO_AGENTE_LLM,
        dueño="platform",
        tools={
            "generate_cultural_proposals": "auto",
            "get_cultural_analytics": "auto",
            "get_cultural_calendar": "auto",
            "get_cultural_summary": "auto",
            "manage_art_exhibitions": "auto",
            "manage_cultural_program": "hitl",
            "manage_entertainment_acts": "hitl",
            "manage_social_events": "auto",
            "organize_formal_gala": "hitl",
        },
        modelo="claude-sonnet-4-20250514",
        presupuesto_llamadas=PRESUPUESTO_DEFAULT_LLAMADAS,
    ),
    AgenteSpec(
        nombre="communication",
        modulo="communication_agent",
        clase="CommunicationAgent",
        descripcion="Communication Intelligence Platform",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "broadcast_club_announcement": "hitl",
            "generate_communication_insights": "auto",
            "get_campaign_performance": "auto",
            "get_communication_analytics": "auto",
            "get_communication_health": "auto",
            "get_notification_history": "auto",
            "list_announcements": "auto",
            "manage_communication_preferences": "auto",
            "manage_emergency_broadcast": "always_human",
            "manage_notification_templates": "auto",
            "schedule_notification": "auto",
            "send_board_package": "semi_auto",
            "send_personalized_notification": "semi_auto",
            "update_announcement_status": "semi_auto",
        },
    ),
    AgenteSpec(
        nombre="facility_management",
        modulo="facility_management_agent",
        clase="FacilityManagementAgent",
        descripcion="Gestión de instalaciones del club",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "coordinate_event_setup": "hitl",
            "create_facility_reservation": "hitl",
            "get_amenity_utilization": "auto",
            "get_facility": "auto",
            "get_facility_analytics": "auto",
            "get_facility_health": "auto",
            "get_facility_occupancy": "auto",
            "get_facility_reservations": "auto",
            "get_maintenance_schedule": "auto",
            "get_space_optimization": "auto",
            "manage_facilities": "auto",
            "manage_inspections": "auto",
            "report_facility_issue": "auto",
            "schedule_maintenance": "hitl",
        },
    ),
    AgenteSpec(
        nombre="member_engagement",
        modulo="member_engagement_agent",
        clase="MemberEngagementAgent",
        descripcion="Gestión de engagement y fidelización de socios",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "design_reactivation_campaign": "hitl",
            "get_engagement_dashboard": "auto",
            "get_engagement_insights": "auto",
            "manage_loyalty_rewards": "hitl",
            "manage_referrals": "auto",
            "submit_feedback": "auto",
        },
    ),
    AgenteSpec(
        nombre="guest_management",
        modulo="guest_management_agent",
        clase="GuestManagementAgent",
        descripcion="Gestión de invitados y eventos privados",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "generate_guest_engagement_proposals": "auto",
            "get_conversion_funnel": "auto",
            "get_guest_analytics": "auto",
            "get_guest_analytics_enhanced": "auto",
            "get_guest_forecast": "auto",
            "get_guest_health_score": "auto",
            "get_today_guests": "auto",
            "get_today_summary": "auto",
            "manage_guest_privileges": "auto",
            "manage_trial_memberships": "hitl",
            "plan_private_event": "hitl",
            "register_guest": "semi_auto",
        },
    ),
    AgenteSpec(
        nombre="proactive_recommendation",
        modulo="proactive_recommendation_agent",
        clase="ProactiveRecommendationAgent",
        descripcion="Motor de recomendaciones proactivas",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "detect_scheduling_conflicts": "auto",
            "generate_family_recommendations": "auto",
            "generate_quarterly_insights": "auto",
            "identify_social_clusters": "auto",
            "optimize_pricing": "hitl",
            "personalize_communication": "auto",
            "predict_event_attendance": "auto",
            "suggest_new_activities": "hitl",
        },
    ),
    AgenteSpec(
        nombre="document_intelligence",
        modulo="document_intelligence_agent",
        clase="DocumentIntelligenceAgent",
        descripcion="Repositorio de conocimiento y RAG",
        tipo=TIPO_AGENTE_LLM,
        dueño="platform",
        tools={
            "generate_knowledge_report": "hitl",
            "get_repository_stats": "auto",
            "ingest_document": "semi_auto",
            "knowledge_query": "auto",
            "manage_document_access": "hitl",
            "query_documents": "auto",
            "search_documents": "auto",
            "search_similar": "auto",
        },
        modelo="claude-sonnet-4-20250514",
        presupuesto_llamadas=PRESUPUESTO_DEFAULT_LLAMADAS,
    ),
    AgenteSpec(
        nombre="executive_dashboard",
        modulo="executive_dashboard_agent",
        clase="ExecutiveDashboardAgent",
        descripcion="Business Intelligence y dashboard ejecutivo",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "approve_request": "auto",
            "detect_anomalies": "auto",
            "export_report": "semi_auto",
            "generate_quarterly_board_report": "hitl",
            "get_age_group_balance": "auto",
            "get_board_report": "auto",
            "get_executive_summary": "auto",
            "get_financial_overview": "auto",
            "get_membership_health": "auto",
            "get_operational_pulse": "auto",
            "get_pending_approvals": "auto",
            "get_risk_matrix": "auto",
            "reject_request": "auto",
        },
    ),
    AgenteSpec(
        nombre="satisfaction",
        modulo="satisfaction_agent",
        clase="SatisfactionAgent",
        descripcion="Encuestas de satisfacción post-evento",
        tipo=TIPO_AGENTE_LLM,
        dueño="platform",
        tools={
            "active_survey": "auto",
            "analyze_event_satisfaction": "semi_auto",
            "generate_satisfaction_engagement_proposals": "auto",
            "generate_satisfaction_report": "semi_auto",
            "get_satisfaction_benchmark": "auto",
            "get_satisfaction_health_score": "auto",
            "get_satisfaction_intelligence": "auto",
            "get_satisfaction_questions": "auto",
            "get_satisfaction_trends": "auto",
            "get_survey_for_event": "auto",
            "submit_satisfaction_survey": "hitl",
            "survey_results": "auto",
        },
        modelo="claude-sonnet-4-20250514",
        presupuesto_llamadas=PRESUPUESTO_DEFAULT_LLAMADAS,
    ),
    AgenteSpec(
        nombre="advisor_intelligence",
        modulo="advisor_intelligence",
        clase="AdvisorIntelligenceAgent",
        descripcion="Motor de inteligencia analítica del Advisor. Genera narrativas, planes de acción, simulaciones y briefings usando Claude como engine de razonamiento.",
        tipo=TIPO_AGENTE_LLM,
        dueño="platform",
        tools={
            "ask_advisor": "auto",
            "generate_action_plan": "auto",
            "generate_board_brief": "auto",
            "generate_insight_narrative": "auto",
            "simulate_scenario": "auto",
        },
        modelo="claude-sonnet-4-20250514",
        presupuesto_llamadas=PRESUPUESTO_DEFAULT_LLAMADAS,
        prompts=(
            "advisor.ask.system",
            "advisor.board_brief.system",
            "advisor.narrative.system",
            "advisor.scenario.system",
        ),
    ),
    AgenteSpec(
        nombre="member_360",
        modulo="member_360_agent",
        clase="Member360Agent",
        descripcion="Member 360 Intelligence — vista unificada de cada socio",
        tipo=TIPO_WORKFLOW_DATOS,
        dueño="platform",
        tools={
            "generate_member_engagement_proposals": "auto",
            "get_member_360_profile": "auto",
            "get_member_activity_summary": "auto",
            "get_member_churn_prediction": "auto",
            "get_member_health_score": "auto",
            "get_member_journey": "auto",
            "get_member_ltv_analysis": "auto",
            "get_member_risk_assessment": "auto",
            "get_member_social_profile": "auto",
            "search_members_360": "auto",
            # G70·D1 — catálogo plano para autocomplete de formularios
            # (reservas sports/facilities). El guardian de flota exigía
            # registro + bump: hecho en el mismo edit.
            "list_members": "auto",
        },
    ),
    AgenteSpec(
        nombre="ml_intelligence",
        modulo="ml_intelligence",
        clase="MLIntelligenceAgent",
        descripcion="Motor de inteligencia central — detección de anomalías, forecasting, churn prediction, segmentación, chat con Club Manager, y simulaciones hipotéticas.",
        tipo=TIPO_AGENTE_LLM,
        dueño="platform",
        tools={
            "chat_club_manager": "auto",
            "explain_prediction": "auto",
            "get_anomaly_report": "auto",
            "get_churn_ml_scores": "auto",
            "get_data_quality_report": "auto",
            "get_demand_forecast": "auto",
            "get_member_segments": "auto",
            "get_model_health": "auto",
            "get_revenue_forecast": "auto",
            "simulate_hypothetical": "auto",
        },
        modelo="claude-sonnet-4-20250514",
        presupuesto_llamadas=PRESUPUESTO_DEFAULT_LLAMADAS,
    ),
)


def flota_a_dict() -> list[dict[str, Any]]:
    """El manifest completo como lista canónica (orden de FLOTA)."""
    return [a.a_dict() for a in FLOTA]


def manifest_a_json() -> str:
    """Canon JSON del manifest completo — portable (6.4 lo exporta)."""
    return canon(
        {
            "version": MANIFEST_VERSION,
            "agentes": flota_a_dict(),
        }
    )


def sha256_manifest() -> str:
    """Sellado sha256 del manifest (canon JSON — determinista, sin reloj)."""
    import hashlib

    return hashlib.sha256(manifest_a_json().encode("utf-8")).hexdigest()


def buscar_agente(nombre: str) -> AgenteSpec | None:
    """Lookup por nombre canónico (None si no está — el guardian decide)."""
    for a in FLOTA:
        if a.nombre == nombre:
            return a
    return None
