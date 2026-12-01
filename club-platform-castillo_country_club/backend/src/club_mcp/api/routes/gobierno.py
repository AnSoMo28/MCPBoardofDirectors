"""Puerto de confianza — Fase 2.1 (Q-FE-01 del charter G48 §5.6).

PISO (lo que un auditor top exige): el gobierno más completo del mercado
es invisible si nadie lo VE. La era IaC dejó la cadena de evidencia
cerrada de punta a punta (acta de arranque → gobierno → familia → raíz
Merkle, ADR-0021/0022), verificable offline con CLIs stdlib — pero solo
para quien abre una terminal. Este router es EL PUENTE: expone los
artefactos del gobierno al panel de confianza del frontend con la misma
doctrina de toda la era — sin inventar, sin decorar, sin PII.

ELEMENTO ÚNICO (LEY 12): los dashboards 2026 muestran estados
decorativos («AI healthy ✓») que nadie puede verificar. Este endpoint
expone CONFIANZA CON RECIBO: cada guardian con su sha del canon vivo,
cada skill con su versión y hash, la raíz Merkle del bundle como sello
copiable — y el comando CLI que un tercero corre para re-derivar cada
número offline. La pantalla no dice «confía en nosotros»: entrega el
arte-facto para que el tercero verifique. El badge con recibo.

DOCTRINA (BD-5, Smashing 05/2026): los patrones que la investigación
clase-world validó para confianza en pantallas de IA, aplicados acá:
- Dynamic Checklist: los guardianes como lista de pasos con estado
  individual (no un booleano «todo OK») — el acta ES la checklist.
- Audit Trail persistente: cada métrica con su hash + cómo verificarlo.
- Trust calibration: tono mecánico para alto riesgo (el panel muestra
  DENY/error tal cual — nada de lenguaje suavizado en gobierno).
- Design for Partial Success: un guardian en DENY no apaga el panel:
  se nombra la línea de falla (el acta describe, no promete).

REGLAS (no convenciones — las hace cumplir el tipo):
- READ-ONLY: este router no muta NADA — el gobierno se mide y se
  sella en el arranque (ADR-0022); acá solo se LEE lo atestiguado.
  La mutación de gobierno por endpoint sería una ruta prohibida (el
  sombrero SEGURIDAD la veta).
- Sin PII: el acta y las skills nacen sin PII (regla del ledger y del
  índice); este router no agrega ninguno — passthrough puro.
- Determinismo del snapshot: la medición corre contra el árbol VIVO
  en cada request (el panel muestra el estado CORRIENTE, no un cache
  que puede mentir); el ts del acta es el de la medición.
- Fail-open HONESTO: si un guardian no puede evaluarse, entra como
  ``estado="error"`` con su motivo (la verdad observada del acta) —
  el endpoint NUNCA inventa un estado para verse bonito.

CABLEADO: montado en ``app.py`` bajo ``/api/gobierno`` — es endpoint
BRIDGE (BFF), NO tool MCP: la superficie 19/207/207 queda INTACTA
(charter Fase 2, invariante de era).
"""

from __future__ import annotations

from typing import Any

from fastapi import APIRouter

from club_mcp.gobierno.arranque import ACCION_ARRANQUE, ARRANQUE_VERSION, medir_arranque
from club_mcp.gobierno.skills import verificar_skills


router = APIRouter()


@router.get("/confianza")
async def confianza() -> dict[str, Any]:
    """El snapshot de confianza del gobierno — el feed del panel.

    Devuelve LO MISMO que el acta sellada al ledger (misma fuente:
    ``medir_arranque``), más el índice de skills y los comandos de
    verificación del tercero. El frontend no puede desincronizarse del
    acta porque NO hay segunda fuente: esta ES el acta, serializada.
    """
    acta = medir_arranque()
    skills = verificar_skills()
    return {
        "panel_version": 1,
        "arranque_version": ARRANQUE_VERSION,
        "accion_ledger": ACCION_ARRANQUE,
        "ts": acta.ts,
        "permitido": acta.permitido,
        "resumen": acta.resumen(),
        # Dynamic Checklist: cada guardian con SU estado (verde/deny/
        # error/ausente), versión, sha y línea de falla individual
        "guardianes": [
            {
                "guardian": g.guardian,
                "estado": g.estado,
                "version": g.version,
                "sha": g.sha,
                "resumen": g.resumen,
                "detalle": g.detalle,
            }
            for g in acta.guardianes
        ],
        # Skills atestadas (6.6): el índice-ley con su propio veredicto
        "skills": {
            "version": skills.skills_version,
            "permitido": skills.permitido,
            "verificadas": skills.skills_verificadas,
            "indice_sha256": skills.indice_sha256,
            "resumen": skills.resumen(),
            "fallos": [
                {"skill": f.skill, "campo": f.campo, "detalle": f.detalle}
                for f in skills.fallos
            ],
        },
        # Audit Trail: cómo verifica el tercero CADA número offline
        "verificacion": {
            "bundle": "python verificar_bundle.py bundle.json",
            "arranque": "python verificar_arranque.py ledger.json",
            "recibo": "python verificar_recibo.py <recibo> <raíz>",
            "nota": (
                "CLIs stdlib-puras del paquete club_mcp.gobierno — sin "
                "deps, sin red, sin repo: el tercero re-deriva cada hash"
            ),
        },
    }
