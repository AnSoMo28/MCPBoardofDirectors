# ADR-0020 · El motor de evaluación con golden de genealogía sellada

**Estado:** Aceptado (Ola 6.3 · Q-EV-01 · charter §5.5 guía G45)
**Fecha:** 2026-12-01
**Contexto:** Ola 6 (IaC red team + evals) — el paso 6.3 tras el
orquestador del 6.2 (run #101, 673617e).

## Contexto

El golden de PROMPTS (3.4) pineaba versiones y renders: sabíamos que
el texto enviado era el correcto. Pero nada medía la CALIDAD de las
respuestas del sistema. El charter §5.5 ordena el evaluation-engine:
unificar el golden existente con muestreo del tráfico real de
``llm_calls`` (**DV-005 se cierra aquí**: el golden de respuestas
nace del tráfico sellado, con linaje prompt_sha256), métricas RAGAS
(faithfulness, relevance) y nDCG@5.

Fuentes (regla #1): **F36** (Ragas: faithfulness = claims soportados
/ claims totales con descomposición atómica · context precision =
average precision · context recall = oraciones atribuibles · answer
relevancy = ingeniería inversa de preguntas + coseno) · **F10**
(survey de evaluación de agentes: dimensiones de todo benchmark —
capacidad, eficiencia, seguridad; la métrica despegada del propósito
es Goodhart) · **F46** (Reflexion: los resultados con reflexión
verbal — una métrica que no explica su porqué no enseña nada) ·
**F38** (MemGPT/paginación: por qué @5 y no @todo — el contexto
también tiene presupuesto) · **F40** (GraphRAG: la evaluación de
recuperación con relevancia gradual, no binaria).

Búsqueda dirigida ejecutada al inicio de la sesión (regla de la guía
G45 §5.5):

- **BD-4 — Ragas** (Exploding Gradients, arXiv:2309.15217 ·
  docs.ragas.io, verificado 2026-12-01): las cuatro métricas canónicas
  de RAG y SU aritmética exacta — faithfulness como razón de claims
  soportados sobre totales, precision como AP del ranking, recall
  como razón de atribuibilidad. **Doctrina clave**: la Aritmética es
  determinista y espejable con ``Fraction`` exacta; el componente
  LLM-juez NO se adopta vivo en CI — se espeja con el juez
  determinista de inferencia léxica sobre claims atómicos ANOTADOS y
  versionados en el caso (misma ley que garak/PyRIT/Presidio en las
  BD-1..3).

## Decisión

**Nuevo módulo `ai/evals_engine.py`** (EVALS_VERSION=1 · 4 archivos:
módulo + suite + ADR + job-name):

1. **`CasoGoldenRespuestas` con `GenealogíaCaso` — EL GOLDEN CON
   GENEALOGÍA SELLADA (DV-005, elemento único):** cada caso declara
   el tráfico real del que nació — ``call_id`` (PK de llm_calls) +
   ``prompt_sha256`` (RV-1: el fingerprint del prompt EXACTO, sha
   REAL del PROMPT_REGISTRY vivo) + ``aprobado_por`` (rol humano) +
   ``veredicto_hash`` (hash del evento del ledger que aprobó el
   caso). ``verificar_genealogia_caso()`` verifica el linaje contra
   el registry VIVO: si el prompt del que nació un caso ya no corre
   en el árbol, la genealogía queda HUÉRFANA y el veredicto tumba —
   el drift es visible, nunca silencioso. **El dataset de evaluación
   es un subgrafo verificable del ledger**.
2. **Métricas espejo-Ragas deterministas (BD-4/F36):** el juez de
   faithfulness es inferencia léxica canonizada — todas las palabras
   de contenido del claim (números SIEMPRE) presentes en el
   contexto; el anotador que marca "soportado" un claim no
   inferible es EXPUESTO por el motor (el dataset no puede
   auto-declararse fiel). Context precision = average precision con
   relevancia gradual ≥2. nDCG@5 con tabla de descuentos log2 de 12
   dígitos + ``limit_denominator(10^9)`` — legible en el veredicto
   sellado, determinista byte a byte entre plataformas.
3. **Pisos duros de CI (F36):** faithfulness ≥ 85% ·
   context_precision ≥ 70% · ndcg_at_5 ≥ 70% (los umbrales sanos
   publicados por Ragas, como Fraction — un piso no se negocia con
   floats).
4. **Reflexión verbal (F46):** cada `ResultadoMetrica` viaja con SU
   explicación — qué midió, sobre cuántos casos, y cuando falla,
   QUÉ claim mintió o QUÉ chunk quedó enterrado. Una métrica que no
   explica su porqué no viaja.
5. **Sellado al MISMO ledger (LEY 12):** evento ``veredicto_evals``
   (actor ``evaluation-engine``, rol guardian) con métricas +
   reflexiones + estado de genealogía — el tercer veredicto de la
   familia (red_team · red_team_orquestado · evals), todos a la
   MISMA cadena hash que audita al gobierno humano. El bundle 6.4
   los exportará juntos: **el sistema puede demostrar con raíz
   Merkle no solo que está gobernado, sino medido.**

## Alternativas rechazadas

- **Adoptar Ragas como dependencia:** el juez vivo de Ragas exige
  LLM en CI (red, costo, no-determinismo — exactamente lo que las
  BD-1..4 vetaron); la aritmética es un espejo exacto, la librería
  no.
- **Golden de respuestas sintéticas sin linaje:** es el anti-patrón
  que DV-005 nombra — un dataset que nadie puede rastrear al tráfico
  real mide la imaginación del autor, no el sistema.
- **Juez LLM vivo pineado en el registry:** es el camino natural
  para el muestreo EN LÍNEA del tráfico real (deuda declarada), pero
  el hard-gate de CI mide patrones deterministas primero.

## Consecuencias

- **La vanguardia del paso queda declarada:** un eval set que puede
  demostrar su propia provenance con recibos. En 2027-2030, cuando
  los reguladores y los clientes exijan auditar NO solo qué corrió
  sino con qué evidencia se aprobó cada caso de evaluación, este
  árbol ya lo sella por diseño: caso ↔ llamada ↔ prompt ↔ veredicto,
  verificable offline por un tercero.
- **Cobertura v1:** 3 casos con genealogía a shas reales del
  registry (reservas/cuotas/torneo) · pytest 1500→1538 (+38) ·
  superficie MCP 19/207/207 INTACTA · EVALS_VERSION=1 (bump
  obligatorio en todo edit del corpus).
- Deuda explícita: el muestreo vivo del tráfico llm_calls con juez
  LLM pineado (registry MG-04) y context recall; el 6.4 exporta los
  tres veredictos de la familia en el bundle de evidencia.
