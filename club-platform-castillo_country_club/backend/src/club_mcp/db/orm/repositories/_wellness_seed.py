"""G70·D3 — constante _WELLNESS_SEED para el repo ORM wellness.

Las 8 familias del CONTRATO family_search (fam-001..fam-008, las mismas
que el frontend lista en el selector de Wellness). Cada una con perfil,
metas y actividades diferenciadas — el dashboard de familia cobra vida
con datos reales por familia, no un clon repetido 8 veces.

Se importa desde wellness_repo.py (constante de módulo, mismo patrón
que _FACILITY_SEED en facilities).
"""
from __future__ import annotations

from datetime import UTC, datetime, timedelta
from typing import Any


def _days_ago(n: int) -> str:
    return (datetime.now(UTC) - timedelta(days=n)).strftime("%Y-%m-%d")


def _profile(
    fid: str, name: str, level: str, activities: list[str], notes: str
) -> dict[str, Any]:
    return {
        "id": f"wlp-{fid}",
        "family_id": fid,
        "family_name": name,
        "fitness_level": level,
        "health_conditions": [],
        "allergies": [],
        "dietary_restrictions": [],
        "preferred_activities": activities,
        "emergency_contact": "Recepción Castillo",
        "emergency_phone": "+506 8888-0000",
        "notes": notes,
        "created_at": _days_ago(200),
        "updated_at": _days_ago(5),
    }


def _goal(
    fid: str, n: int, gtype: str, title: str, target: float,
    current: float, unit: str, status: str, days_left: int
) -> dict[str, Any]:
    return {
        "id": f"wg-{fid}-{n}",
        "family_id": fid,
        "goal_type": gtype,
        "title": title,
        "description": "",
        "target_value": target,
        "current_value": current,
        "unit": unit,
        "status": status,
        "target_date": (datetime.now(UTC) + timedelta(days=days_left)).strftime("%Y-%m-%d"),
        "created_at": _days_ago(60),
    }


def _act(
    fid: str, n: int, atype: str, member: str, mins: int,
    cal: int, days: int, dist: float = 0.0, desc: str = ""
) -> dict[str, Any]:
    return {
        "id": f"wa-{fid}-{n}",
        "family_id": fid,
        "member_name": member,
        "activity_type": atype,
        "description": desc,
        "duration_minutes": mins,
        "calories_burned": cal,
        "distance_km": dist,
        "notes": "",
        "date": _days_ago(days),
        "created_at": _days_ago(days),
    }


_WELLNESS_SEED: list[dict[str, Any]] = [
    {
        "family_id": "fam-001",
        "profile": _profile(
            "fam-001", "Familia Castillo Montero", "intermediate",
            ["gym", "swimming", "tennis"],
            "Familia deportista — entrena junta los fines de semana.",
        ),
        "goals": [
            _goal("fam-001", 1, "fitness", "100 km de natación semestrales", 100, 64, "km", "active", 45),
            _goal("fam-001", 2, "custom", "4 sesiones de gimnasio por mes", 4, 3, "sesiones", "active", 20),
        ],
        "activities": [
            _act("fam-001", 1, "swimming", "Carlos", 45, 320, 1, 1.2, "Nado libre matutino"),
            _act("fam-001", 2, "gym", "Carlos", 60, 410, 3, 0, "Pesas + cardio"),
            _act("fam-001", 3, "tennis", "Lucía", 90, 530, 4, 0, "Dobles familiares"),
            _act("fam-001", 4, "swimming", "Lucía", 40, 290, 6, 1.0),
            _act("fam-001", 5, "gym", "Carlos", 55, 380, 8, 0),
            _act("fam-001", 6, "swimming", "Carlos", 45, 320, 10, 1.1),
        ],
    },
    {
        "family_id": "fam-002",
        "profile": _profile(
            "fam-002", "Familia Herrera Solano", "advanced",
            ["yoga", "other", "other"],
            "Nivel avanzado — padres maratonistas, teens en ciclismo.",
        ),
        "goals": [
            _goal("fam-002", 1, "fitness", "Medio maratón familiar", 21, 15, "km", "active", 60),
            _goal("fam-002", 2, "weight", "Mantener IMC saludable", 25, 24, "imc", "completed", 0),
        ],
        "activities": [
            _act("fam-002", 1, "other", "Andrés", 75, 680, 1, 12.5, "Trote largo"),
            _act("fam-002", 2, "yoga", "Beatriz", 60, 240, 2, 0, "Vinyasa"),
            _act("fam-002", 3, "other", "Mateo", 95, 620, 3, 28.0, "Ruta Escazú"),
            _act("fam-002", 4, "other", "Beatriz", 50, 450, 5, 8.0),
            _act("fam-002", 5, "other", "Andrés", 110, 710, 7, 32.0),
            _act("fam-002", 6, "yoga", "Valentina", 45, 180, 8, 0),
            _act("fam-002", 7, "other", "Andrés", 70, 640, 11, 11.5),
        ],
    },
    {
        "family_id": "fam-003",
        "profile": _profile(
            "fam-003", "Familia Vargas Quirós", "beginner",
            ["other", "swimming"],
            "Comenzando su camino de bienestar — rutina suave.",
        ),
        "goals": [
            _goal("fam-003", 1, "custom", "Caminar 30 min, 5 días/semana", 5, 3, "días", "active", 30),
        ],
        "activities": [
            _act("fam-003", 1, "other", "Ricardo", 30, 140, 1, 2.5),
            _act("fam-003", 2, "swimming", "Paula", 25, 180, 3, 0.6, "Clase de acuatismo"),
            _act("fam-003", 3, "other", "Paula", 35, 160, 5, 3.0),
            _act("fam-003", 4, "other", "Ricardo", 30, 140, 8, 2.6),
        ],
    },
    {
        "family_id": "fam-004",
        "profile": _profile(
            "fam-004", "Familia Jiménez Oviedo", "intermediate",
            ["gym", "yoga"],
            "Pareja joven — fuerza y movilidad.",
        ),
        "goals": [
            _goal("fam-004", 1, "strength", "Peso muerto 100 kg", 100, 85, "kg", "active", 50),
        ],
        "activities": [
            _act("fam-004", 1, "gym", "Diego", 70, 480, 2, 0, "Fuerza A"),
            _act("fam-004", 2, "yoga", "Mariana", 55, 210, 4, 0, "Yin yoga"),
            _act("fam-004", 3, "gym", "Mariana", 60, 400, 6, 0, "Full body"),
            _act("fam-004", 4, "gym", "Diego", 65, 450, 9, 0, "Fuerza B"),
        ],
    },
    {
        "family_id": "fam-005",
        "profile": _profile(
            "fam-005", "Familia Brenes Mora", "beginner",
            ["other", "yoga"],
            "Bienestar familiar — sesiones suaves con los niños.",
        ),
        "goals": [
            _goal("fam-005", 1, "custom", "Yoga familiar semanal", 4, 2, "sesiones", "active", 35),
        ],
        "activities": [
            _act("fam-005", 1, "yoga", "Familia", 40, 150, 1, 0, "Sesión familiar"),
            _act("fam-005", 2, "other", "Sofía", 45, 200, 4, 3.8),
            _act("fam-005", 3, "yoga", "Familia", 40, 150, 8, 0, "Sesión familiar"),
        ],
    },
    {
        "family_id": "fam-006",
        "profile": _profile(
            "fam-006", "Familia Salazar Ulloa", "intermediate",
            ["tennis", "swimming"],
            "Afición al tenis — clases semanales.",
        ),
        "goals": [
            _goal("fam-006", 1, "custom", "Subir a categoría B de tenis", 1, 0, "categoría", "active", 90),
        ],
        "activities": [
            _act("fam-006", 1, "tennis", "Emilio", 90, 560, 2, 0, "Clase con profe"),
            _act("fam-006", 2, "swimming", "Camila", 35, 250, 5, 0.9),
            _act("fam-006", 3, "tennis", "Emilio", 80, 500, 6, 0, "Partido"),
        ],
    },
    {
        "family_id": "fam-007",
        "profile": _profile(
            "fam-007", "Familia Rodríguez Paniagua", "advanced",
            ["other", "other", "gym"],
            "Familia competitiva — triatlón en la mira.",
        ),
        "goals": [
            _goal("fam-007", 1, "fitness", "Triatlón sprint", 1, 0, "evento", "active", 75),
            _goal("fam-007", 2, "custom", "6 sesiones/semana", 6, 5, "sesiones", "active", 14),
        ],
        "activities": [
            _act("fam-007", 1, "other", "Javier", 60, 560, 1, 10.0, "Series"),
            _act("fam-007", 2, "other", "Javier", 120, 780, 2, 38.0, "Rodaje"),
            _act("fam-007", 3, "swimming", "Ana", 50, 380, 3, 1.5, "Técnica"),
            _act("fam-007", 4, "gym", "Ana", 60, 420, 5, 0, "Funcional"),
            _act("fam-007", 5, "other", "Javier", 90, 800, 7, 15.0, "Fondo"),
            _act("fam-007", 6, "other", "Tomás", 80, 520, 9, 24.0),
            _act("fam-007", 7, "swimming", "Javier", 55, 420, 11, 1.7),
            _act("fam-007", 8, "gym", "Tomás", 55, 390, 13, 0),
        ],
    },
    {
        "family_id": "fam-008",
        "profile": _profile(
            "fam-008", "Familia Madrigal Venegas", "beginner",
            ["other", "swimming"],
            "Recién incorporados — conociendo las instalaciones.",
        ),
        "goals": [
            _goal("fam-008", 1, "custom", "3 visitas al club por mes", 3, 1, "visitas", "active", 25),
        ],
        "activities": [
            _act("fam-008", 1, "other", "Elena", 25, 110, 2, 2.0),
            _act("fam-008", 2, "swimming", "Elena", 20, 150, 9, 0.5, "Primera clase"),
        ],
    },
]
