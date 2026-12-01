"""Composition root — the ONLY place agents are instantiated.

P2-C3h B0. Both transports (FastAPI REST bridge + FastMCP server) build
from this module, so they can never diverge again. Sealed findings
(h5-wiring):

  F-1   server.py used claude_service before assigning it (UnboundLocalError)
  F-2   FamilyProfileAgent positional mismatch (3 args -> 2-param __init__)
  F-2b  server.py logged agent.name (attribute does not exist)
  F-3   api/app.py module-level app had ZERO agents (REST = 404 everywhere)
  F-8   member_360 & ml_intelligence were never instantiated (20 tools absent)
  W-2b  CommunicationAgent was instantiated twice (with/without rag_service)

Wiring is signature-driven with an explicit override table: constructor
params are matched BY NAME against shared infrastructure (repos,
approval engine, notifier, claude service, club config, rag service).
Adding an agent = one line in _AGENT_MODULES.

HITL closure (B0.5): _EXECUTOR_BINDINGS registers post-approval
executors on the shared ApprovalEngine — approving now EXECUTES.
Verified seed only; remaining pairs land with their batches.
"""

from __future__ import annotations

import importlib
import inspect
import logging
import re
from dataclasses import dataclass
from typing import TYPE_CHECKING, Any

from club_mcp.agents.base import BaseAgent
from club_mcp.registry import AgentRegistry


if TYPE_CHECKING:
    from collections.abc import Callable


logger = logging.getLogger(__name__)

_AGENT_MODULES: list[str] = [
    "family_profile",
    "event_orchestrator",
    "age_group",
    "finance",
    "wellness",
    "compliance",
    "sports_recreation_agent",
    "cultural_social_agent",
    "communication_agent",
    "facility_management_agent",
    "member_engagement_agent",
    "guest_management_agent",
    "proactive_recommendation_agent",
    "document_intelligence_agent",
    "executive_dashboard_agent",
    "satisfaction_agent",
    "advisor_intelligence",
    # F-8: these two were never instantiated by server.py — their 20 tools
    # existed in source but not in the running system.
    "member_360_agent",
    "ml_intelligence",
]

# Generic "repo" constructor param -> repository module key.
_REPO_BY_MODULE: dict[str, str] = {
    "family_profile": "family_repo",
    "event_orchestrator": "event_repo",
    "age_group": "age_group_repo",
    "wellness": "wellness_repo",
    "compliance": "compliance_repo",
    "sports_recreation_agent": "sports_recreation_repo",
    "cultural_social_agent": "cultural_social_repo",
    "communication_agent": "communication_repo",
    "facility_management_agent": "facility_management_repo",
    "member_engagement_agent": "member_engagement_repo",
    "guest_management_agent": "guest_management_repo",
    "proactive_recommendation_agent": "proactive_recommendation_repo",
    "document_intelligence_agent": "document_intelligence_repo",
    "executive_dashboard_agent": "executive_dashboard_repo",
    "satisfaction_agent": "satisfaction_repo",
    "member_360_agent": "member_360_repo",
    "ml_intelligence": "ml_intelligence_repo",
    # finance/advisor wire by exact param name (finance_repo / claude_service)
}

# Post-approval executors (verified pairs only — extend per batch).
_EXECUTOR_BINDINGS: list[tuple[str, str, str]] = [
    ("finance", "finance_invoice_create", "execute_invoice_create"),
    ("executive_dashboard", "generate_quarterly_board_report", "execute_board_report"),
]


def _snake(name: str) -> str:
    return re.sub(r"(?<!^)(?=[A-Z])", "_", name).lower()


def _load_repo_class(repo_key: str) -> type:
    module_name = f"club_mcp.db.repositories.{repo_key}"
    module = importlib.import_module(module_name)
    target = repo_key.removesuffix("_repo")
    for attr_name in dir(module):
        attr = getattr(module, attr_name)
        if not inspect.isclass(attr):
            continue
        if _snake(attr_name).removesuffix("_repository") == target:
            return attr
    # P2-C3h b0t: fallback — convención de nombre + escaneo del módulo
    from importlib import import_module as _b0t_import

    _b0t_mod = None
    _b0t_err = None
    try:
        _b0t_mod = _b0t_import(module_name)
    except ModuleNotFoundError as _b0t_e:
        _b0t_err = _b0t_e
    if _b0t_mod is not None:
        _b0t_parts = [p.title() if not p.isdigit() else p for p in repo_key.split("_")]
        _b0t_base = "".join(_b0t_parts)
        _b0t_strip = repo_key[:-5] if repo_key.endswith("_repo") else repo_key
        _b0t_base2 = (
            "".join(p.title() if not p.isdigit() else p for p in _b0t_strip.split("_"))
            if _b0t_strip
            else _b0t_base
        )
        _b0t_cands = []
        for _b0t_s in (_b0t_base, _b0t_base2 + "Repo", _b0t_base2 + "Repository", _b0t_base2):
            if _b0t_s and _b0t_s not in _b0t_cands:
                _b0t_cands.append(_b0t_s)
        for _b0t_c in _b0t_cands:
            _b0t_cls = getattr(_b0t_mod, _b0t_c, None)
            if isinstance(_b0t_cls, type):
                return _b0t_cls
        _b0t_defined = sorted(
            _n
            for _n, _v in vars(_b0t_mod).items()
            if isinstance(_v, type)
            and _v.__module__ == _b0t_mod.__name__
            and not _n.startswith("_")
        )
        if len(_b0t_defined) == 1:
            return getattr(_b0t_mod, _b0t_defined[0])
        raise LookupError(
            f"Repository class not found for '{repo_key}' in {module_name}"
            f" (candidatas: {_b0t_cands}; clases definidas: {_b0t_defined})"
        )
    raise LookupError(f"Repository module not found for '{repo_key}': {module_name} ({_b0t_err})")


def _agent_class(module_name: str) -> type:
    module = importlib.import_module(f"club_mcp.agents.{module_name}")
    for attr_name in dir(module):
        attr = getattr(module, attr_name)
        if (
            inspect.isclass(attr)
            and attr is not BaseAgent
            and issubclass(attr, BaseAgent)
            and attr.__module__ == module.__name__
        ):
            return attr
    raise LookupError(f"No BaseAgent subclass in club_mcp.agents.{module_name}")


def _bind_executor(agent: BaseAgent, method_name: str) -> Callable:
    """Adapt an execute_* method to the engine's executor(**params) call.

    Single-param executors take the whole params dict; multi-param ones
    take the params as kwargs.
    """
    method = getattr(agent, method_name, None)
    if method is None:
        raise AttributeError(f"{agent.agent_name} no tiene el método '{method_name}'")
    sig = inspect.signature(method)
    free = [p for p in sig.parameters.values() if p.kind not in (p.VAR_POSITIONAL, p.VAR_KEYWORD)]
    if len(free) == 1:
        only = free[0].name

        async def _dict_wrapper(**kwargs: Any) -> Any:
            return await method(**{only: kwargs})

        return _dict_wrapper

    async def _kwargs_wrapper(**kwargs: Any) -> Any:
        return await method(**kwargs)

    return _kwargs_wrapper


@dataclass
class Runtime:
    agents: list[BaseAgent]
    registry: AgentRegistry
    mcp: Any
    approval_engine: Any
    claude_service: Any
    notifier: Any


def build_runtime() -> Runtime:
    from fastmcp import FastMCP

    from club_mcp.ai.claude_service import ClaudeService
    from club_mcp.ai.resilience import build_resilient_claude_service
    from club_mcp.config.club_registry import get_club_config
    from club_mcp.hitl.approval_engine import ApprovalEngine
    from club_mcp.hitl.notifier import HITLNotifier

    # F-1: claude_service FIRST — it feeds DocumentIntelligenceRepository.
    # G12 (Q-LLM-01): envuelto en ResilientClaudeService — retry exponencial
    # + jitter, timeout por intento, circuit breaker y fallback Ollama.
    # Misma interfaz: los consumidores no cambian.
    claude_service = build_resilient_claude_service(ClaudeService())
    approval_engine = ApprovalEngine()
    notifier = HITLNotifier()
    club_config = get_club_config("castillo_country_club")

    repo_cache: dict[str, Any] = {}

    # Ola 2.1-bis — swap OPT-IN por repos migrados: si el runtime ve
    # CLUB_PERSISTENCE_URL (deploy real / CI persistence), el repo del
    # vertical migrado se cablea a la TABLA (engine async sobre ese URL);
    # sin esa env, TODO sigue in-memory — los 849 tests TestClient sin
    # Postgres no cambian por existir la migración (regla §3.2-1: radio
    # de explosión mínimo). Cada vertical nuevo suma una línea acá.
    import os as _os

    _persist_url = _os.environ.get("CLUB_PERSISTENCE_URL", "")
    _persist_engine: Any = None
    if _persist_url:
        from club_mcp.db.orm.session import make_engine as _make_engine

        _persist_engine = _make_engine(_persist_url)
        # Ola 3.2 — presupuesto LLM persistente (Q-LLM-02 de verdad):
        # el ledger del ResilientClaudeService pasa de memoria de
        # proceso a TABLA (llm_usage_daily + llm_calls append-only) —
        # MISMA API record()/snapshot() para _acall(), el día
        # SOBREVIVE al restart. Swap OPT-IN igual que los 19 repos:
        # sin env, el ledger sigue siendo el contorno in-memory de
        # G12 byte a byte (smoke B0 intacto).
        from club_mcp.db.orm.repositories.llm_calls_repo import (
            LLMCallsRepository as _LLMCallsRepoORM,
        )
        from club_mcp.db.orm.repositories.llm_calls_repo import (
            TokenUsageLedgerPersistent as _LedgerORM,
        )

        _llm_ledger = _LedgerORM(_LLMCallsRepoORM(_persist_engine))
        claude_service.ledger = _llm_ledger  # type: ignore[attr-defined]
        logger.info(
            "[bootstrap] CLUB_PERSISTENCE_URL presente — presupuesto LLM "
            "persistente (Ola 3.2: llm_calls + llm_usage_daily)"
        )
        # Ola 2.3 — estado durable del ApprovalEngine (Q-PER-03): el
        # motor HITL delega solicitudes a approvals + ledger
        # approval_events; sin env, 100% in-memory (contrato igual).
        from club_mcp.db.orm.repositories.approval_repo import ApprovalStore

        approval_engine._store = ApprovalStore(_persist_engine)  # type: ignore[attr-defined]
        logger.info(
            "[bootstrap] CLUB_PERSISTENCE_URL presente — ApprovalEngine con "
            "estado durable (Ola 2.3: approvals + approval_events)"
        )
        logger.info(
            "[bootstrap] CLUB_PERSISTENCE_URL presente — repos migrados a PG "
            "(2.1-bis: family · 2.1-tris: engagement · 2.2: event · "
            "2.1-quinqua: compliance · 2.1-sexta: guest · "
            "2.1-septima: satisfaction · 2.1-octava: communication · "
            "2.1-nona: cultural_social · "
            "2.1-décima: executive_dashboard · "
            "2.1-undécima: proactive_recommendation · "
            "2.1-duodécima: facility_management · "
            "2.1-decimatercera: age_group · "
            "2.1-decimocuarta: sports_recreation · "
            "2.1-decimoquinta: finance · "
            "2.1-decimosexta: wellness · "
            "2.1-decimaseptima: member_360 · "
            "2.1-decimoctava: document_intelligence · "
            "2.3: approval_engine)"
        )

    def _orm_repo(key: str) -> Any | None:
        """Repo persistente del vertical migrado, o None si no aplica."""
        if _persist_engine is None:
            return None
        if key == "family_repo":
            from club_mcp.db.orm.repositories.family_repo import (
                FamilyRepository as _FamilyRepoORM,
            )

            return _FamilyRepoORM(_persist_engine)
        if key == "member_engagement_repo":
            from club_mcp.db.orm.repositories.engagement_repo import (
                MemberEngagementRepository as _EngagementRepoORM,
            )

            return _EngagementRepoORM(_persist_engine)
        if key == "event_repo":
            from club_mcp.db.orm.repositories.event_repo import (
                EventRepository as _EventRepoORM,
            )

            return _EventRepoORM(_persist_engine)
        if key == "compliance_repo":
            from club_mcp.db.orm.repositories.compliance_repo import (
                ComplianceRepository as _ComplianceRepoORM,
            )

            return _ComplianceRepoORM(_persist_engine)
        if key == "guest_management_repo":
            from club_mcp.db.orm.repositories.guest_repo import (
                GuestManagementRepository as _GuestRepoORM,
            )

            return _GuestRepoORM(_persist_engine)
        if key == "satisfaction_repo":
            from club_mcp.db.orm.repositories.satisfaction_repo import (
                SatisfactionRepository as _SatisfactionRepoORM,
            )

            return _SatisfactionRepoORM(_persist_engine)
        if key == "communication_repo":
            from club_mcp.db.orm.repositories.communication_repo import (
                CommunicationRepository as _CommunicationRepoORM,
            )

            return _CommunicationRepoORM(_persist_engine)
        if key == "cultural_social_repo":
            from club_mcp.db.orm.repositories.cultural_social_repo import (
                CulturalSocialRepository as _CulturalSocialRepoORM,
            )

            return _CulturalSocialRepoORM(_persist_engine)
        if key == "executive_dashboard_repo":
            from club_mcp.db.orm.repositories.executive_dashboard_repo import (
                ExecutiveDashboardRepository as _ExecutiveDashboardRepoORM,
            )

            return _ExecutiveDashboardRepoORM(_persist_engine)
        if key == "proactive_recommendation_repo":
            from club_mcp.db.orm.repositories.proactive_recommendation_repo import (
                ProactiveRecommendationRepository as _ProactiveRepoORM,
            )

            return _ProactiveRepoORM(_persist_engine)
        if key == "facility_management_repo":
            from club_mcp.db.orm.repositories.facility_management_repo import (
                FacilityManagementRepository as _FacilityRepoORM,
            )

            return _FacilityRepoORM(_persist_engine)
        if key == "age_group_repo":
            from club_mcp.db.orm.repositories.age_group_repo import (
                AgeGroupRepository as _AgeGroupRepoORM,
            )

            return _AgeGroupRepoORM(_persist_engine)
        if key == "sports_recreation_repo":
            from club_mcp.db.orm.repositories.sports_recreation_repo import (
                SportsRecreationRepository as _SportsRepoORM,
            )

            return _SportsRepoORM(_persist_engine)
        if key == "finance_repo":
            from club_mcp.db.orm.repositories.finance_repo import (
                FinanceRepository as _FinanceRepoORM,
            )

            return _FinanceRepoORM(_persist_engine)
        if key == "wellness_repo":
            from club_mcp.db.orm.repositories.wellness_repo import (
                WellnessRepository as _WellnessRepoORM,
            )

            return _WellnessRepoORM(_persist_engine)
        if key == "member_360_repo":
            from club_mcp.db.orm.repositories.member360_repo import (
                Member360Repository as _Member360RepoORM,
            )

            return _Member360RepoORM(_persist_engine)
        if key == "document_intelligence_repo":
            # Ola 2.1-decimoctava: metadatos + reports a tabla; el
            # pipeline RAG se HEREDA (2.2 pgvector · lazy build
            # idéntico — rag_service_ready sigue sin disparar el build).
            from club_mcp.db.orm.repositories.document_intelligence_repo import (
                DocumentIntelligenceRepository as _DocIntelRepoORM,
            )

            return _DocIntelRepoORM(_persist_engine, claude_service=claude_service)
        if key == "ml_intelligence_repo":
            # Ola 2.1-decimonovena: READ-ONLY cross-domain — Q-PER-01
            # CERRADO (0 repos in-memory). El swap es un data-layer:
            # la matemática (ensemble/Prophet/PSI/clustering) es
            # IMPORTADA del módulo in-memory — fuente única de verdad;
            # el repo junta las series de las TABLAS de las 18
            # verticales + la tabla de features (canon byte a byte).
            from club_mcp.db.orm.repositories.ml_intelligence_repo import (
                MLIntelligenceRepository as _MLIntelRepoORM,
            )

            return _MLIntelRepoORM(_persist_engine)
        return None

    def repo_for(key: str) -> Any:
        if key not in repo_cache:
            orm_repo = _orm_repo(key)
            if orm_repo is not None:
                repo_cache[key] = orm_repo
            else:
                cls = _load_repo_class(key)
                if key == "document_intelligence_repo":
                    repo_cache[key] = cls(claude_service=claude_service)
                else:
                    repo_cache[key] = cls()
        return repo_cache[key]

    # rag_service comes from the document repo (single CommunicationAgent, W-2b)
    doc_repo = repo_for("document_intelligence_repo")
    # 0055: public contract — same semantics as the old
    # getattr(doc_repo, "_rag_service", None): None WITHOUT triggering
    # the lazy RAG build (loading bge-m3 at bootstrap is a behavior change).
    rag_service = doc_repo.rag_service_ready

    agents: list[BaseAgent] = []
    for module_name in _AGENT_MODULES:
        cls = _agent_class(module_name)
        sig = inspect.signature(cls.__init__)
        kwargs: dict[str, Any] = {}
        for pname, p in sig.parameters.items():
            if pname == "self":
                continue
            repo_key: str | None = None
            if pname == "repo":
                repo_key = _REPO_BY_MODULE.get(module_name)
            elif pname.endswith("_repo"):
                repo_key = pname
            if repo_key is not None:
                kwargs[pname] = repo_for(repo_key)
            elif pname == "approval_engine":
                kwargs[pname] = approval_engine
            elif pname == "notifier":
                kwargs[pname] = notifier
            elif pname == "claude_service":
                kwargs[pname] = claude_service
            elif pname == "club_config":
                kwargs[pname] = club_config
            elif pname == "rag_service":
                kwargs[pname] = rag_service
            elif p.default is inspect.Parameter.empty:
                kwargs[pname] = None
                logger.warning(
                    "[bootstrap] %s.%s sin resolución explícita — None",
                    cls.__name__,
                    pname,
                )
        agents.append(cls(**kwargs))
        logger.info("[bootstrap] agente cableado: %s", agents[-1].agent_name)

    # MCP transport (registration with W-2b dedupe guard + F-2b fix)
    mcp = FastMCP(name="Castillo Country Club MCP", version="0.2.0")
    total_tools = 0
    seen: set[str] = set()
    for agent in agents:
        if agent.agent_name in seen:
            logger.warning("[bootstrap] agente duplicado ignorado: %s", agent.agent_name)
            continue
        seen.add(agent.agent_name)
        count = agent.register_with_mcp(mcp)
        total_tools += count
        logger.info("Agent registered: %s (%d tools)", agent.agent_name, count)

    registry = AgentRegistry(agents)

    # Ola 5.1 (Q-IAC-01, ADR-0014): el AI Guardian verifica la flota
    # contra ai/manifest.py en el punto de composición — default-DENY.
    # La flota vive en runtime; este es el punto de aplicación de su
    # registro. Doctrina del gobierno (fabrica.py): el arranque NUNCA
    # muere por el guardian, pero tampoco opera sin él — warning en
    # dev; el gate de CI (test_manifest_flota) hace fallar el pipeline
    # si la flota no valida. Superficie MCP intacta: 19/207/207.
    try:
        from club_mcp.ai.guardian import verificar_flota

        veredicto_flota = verificar_flota(agentes=agents)
        if veredicto_flota.permitido:
            logger.info(
                "[bootstrap] AI Guardian: flota VERDE — %s",
                veredicto_flota.resumen(),
            )
        else:
            logger.warning(
                "[bootstrap] AI Guardian: flota DENY — %s (CI lo bloquea)",
                veredicto_flota.resumen(),
            )
    except Exception as exc:
        logger.warning("[bootstrap] AI Guardian no evaluó la flota: %s", exc)

    # Ola 5.2 (Q-IAC-02, ADR-0015): el guardian del MODEL REGISTRY —
    # mismo punto de composición, segunda verificación: los 6 agentes
    # LLM del manifest declaran un pin; el registry debe gobernar ese
    # pin con stage vivo y JOIN agente↔modelo honesto. Línea de falla
    # individual extendida al gobierno de modelos: editar sin bump de
    # REGISTRY_VERSION rompe CI nombrando pin+campo. Doctrina idéntica
    # al 5.1: warning en dev, gate en CI, superficie intacta.
    try:
        from club_mcp.ai.model_registry import (
            REGISTRY_VERSION as _REGV,
        )
        from club_mcp.ai.model_registry import (
            verificar_registry,
        )

        fallos_registry = verificar_registry()
        if fallos_registry:
            logger.warning(
                "[bootstrap] AI Guardian (modelos v%s): registry DENY — %s (CI lo bloquea)",
                _REGV,
                fallos_registry[0].detalle,
            )
        else:
            logger.info(
                "[bootstrap] AI Guardian (modelos v%s): registry VERDE — "
                "pins gobernados · flota LLM amarrada",
                _REGV,
            )
    except Exception as exc:
        logger.warning("[bootstrap] AI Guardian (modelos) no evaluó el registry: %s", exc)

    # Ola 5.3 (Q-IAC-03, ADR-0016): el guardian de MEMORIA y
    # CONOCIMIENTO — tercera verificación en el punto de composición:
    # la política de memoria (capas+TTL+detector PII MEM-02) y la
    # política KG (cada categoría de ingesta del RAG con nivel de
    # acceso y retención declarados) como artefactos versionados.
    # Línea de falla individual: una categoría sin ley o un detector
    # sin piso rompe CI nombrando capa+campo. Doctrina idéntica al
    # 5.1/5.2: warning en dev, gate en CI, superficie intacta.
    try:
        from club_mcp.ai.memoria import MEMORIA_VERSION as _MEMV
        from club_mcp.ai.memoria import verificar_memoria

        veredicto_memoria = verificar_memoria()
        if veredicto_memoria.permitido:
            logger.info(
                "[bootstrap] AI Guardian (memoria v%s): política VERDE — "
                "%s · PII vetada · linaje obligatorio",
                _MEMV,
                veredicto_memoria.resumen(),
            )
        else:
            logger.warning(
                "[bootstrap] AI Guardian (memoria v%s): DENY — %s (CI lo bloquea)",
                _MEMV,
                veredicto_memoria.resumen(),
            )
    except Exception as exc:
        logger.warning("[bootstrap] AI Guardian (memoria) no evaluó la política: %s", exc)

    # Ola 5.4 (Q-IAC-04, ADR-0017): el guardian de RAI — cuarta
    # verificación en el punto de composición: el manifest RAI con
    # los 7 pilares (accountability/transparencia/privacidad/
    # seguridad/fairness/robustez/auditoría) mapeados al ciclo NIST
    # AI RMF, cada pilar con evidencia VIVA del árbol (módulo+
    # símbolos) verificada por existencia + veredicto. La
    # evaluación no se autodeclara: se demuestra — un pilar sin
    # evidencia ejecutable es falsa compliance y rompe CI nombrando
    # pilar+campo. Doctrina idéntica al 5.1/5.2/5.3: warning en
    # dev, gate en CI, superficie intacta.
    try:
        from club_mcp.ai.rai import RAI_VERSION as _RAIV
        from club_mcp.ai.rai import evaluar_rai

        veredicto_rai = evaluar_rai()
        if veredicto_rai.permitido:
            logger.info(
                "[bootstrap] AI Guardian (RAI v%s): manifest VERDE — "
                "%s · evidencia verificada contra el árbol",
                _RAIV,
                veredicto_rai.resumen(),
            )
        else:
            logger.warning(
                "[bootstrap] AI Guardian (RAI v%s): DENY — %s (CI lo bloquea)",
                _RAIV,
                veredicto_rai.resumen(),
            )
    except Exception as exc:
        logger.warning("[bootstrap] AI Guardian (RAI) no evaluó el manifest: %s", exc)

    # Ola 6.5 (Q-DV-06, ADR-0022): ARRANQUE AUDITABLE — el cierre de la
    # deuda DV-006. Los 4 guardianes de arriba ya corrían en t=0, pero
    # su veredicto vivía solo en logs efímeros. Ahora el arranque SE
    # SELLA al ledger de gobierno como evento ``arranque_guardianes``
    # (los 6 guardianes de la era: flota · modelos · memoria · RAI ·
    # constitución · skills) — el acta viaja en el mismo libro que
    # amarra veredictos y snapshots, y con el puerto v3 bajo la MISMA
    # raíz Merkle del bundle. Doctrina intacta: el arranque NUNCA muere
    # por el gobierno — el sellado es best-effort con acta de verdad
    # (un guardian en DENY entra al acta como tal; el gate de CI
    # sigue siendo el que bloquea).
    try:
        from club_mcp.gobierno.arranque import sellar_arranque
        from club_mcp.gobierno.ledger import LedgerGobierno

        _led_arranque = LedgerGobierno()
        _acta, _evento_arranque = sellar_arranque(_led_arranque, agentes=agents)
        if _acta.permitido:
            logger.info(
                "[bootstrap] arranque auditable: acta VERDE sellada @ seq %d — %s",
                _evento_arranque.seq,
                _acta.resumen(),
            )
        else:
            _rojos = [g.guardian for g in _acta.guardianes if g.estado not in ("verde", "ausente")]
            logger.warning(
                "[bootstrap] arranque auditable: acta ROJA sellada @ seq %d "
                "(guardianes: %s) — CI lo bloquea",
                _evento_arranque.seq,
                ", ".join(_rojos),
            )
    except Exception as exc:
        logger.warning("[bootstrap] arranque auditable no pudo sellarse: %s", exc)

    # B0.5 — close the HITL loop
    for agent_name, tool_name, method_name in _EXECUTOR_BINDINGS:
        target = next((a for a in agents if a.agent_name == agent_name), None)
        if target is None:
            logger.warning("[bootstrap] executor: agente '%s' no encontrado", agent_name)
            continue
        try:
            approval_engine.register_executor(
                agent_name, tool_name, _bind_executor(target, method_name)
            )
            logger.info(
                "[bootstrap] executor HITL: %s.%s → %s",
                agent_name,
                tool_name,
                method_name,
            )
        except AttributeError as exc:
            logger.warning("[bootstrap] executor omitido: %s", exc)

    logger.info(
        "Runtime listo: %d agentes · %d tools · %d executores HITL",
        len(agents),
        total_tools,
        len(_EXECUTOR_BINDINGS),
    )
    return Runtime(
        agents=agents,
        registry=registry,
        mcp=mcp,
        approval_engine=approval_engine,
        claude_service=claude_service,
        notifier=notifier,
    )


_RUNTIME: Runtime | None = None


def get_runtime() -> Runtime:
    """Process-wide singleton (tests may call build_runtime directly)."""
    global _RUNTIME
    if _RUNTIME is None:
        _RUNTIME = build_runtime()
    return _RUNTIME
