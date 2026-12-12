# PAPERS — CONSULTA PREVIA PARA LAS OLAS 5-6 (AI GOVERNANCE + RED TEAM)

**Regla #1 acordada:** antes de EJECUTAR las olas 5-6, me pasás los
papers/fuentes que querés que consulte. Esta lista es lo que yo BUSCARÍA
(cada ola con su stack de fuentes). Marcáme cuáles me conseguís y
cuáles sustituís — con esto construyo el diseño final de `ai.manifest.ts`,
`ai-guardian.ts`, `rai.manifest.ts`, `evaluation-engine.ts` y `red-team/`.

---

## OLA 5 — AI GOVERNANCE (ai.manifest + AI Guardian + RAI)

### 5.1 · Agent Governance (AG-01..03)
| # | Fuente | Qué me da |
|---|---|---|
| 1 | **OpenAI "A Practical Guide to Building Agents"** (2024/2025, openai.com) | El patrón de agentes con tools+orchestration que ya usamos (19 agentes lo implementan) — para el schema de registro |
| 2 | **LangGraph Platform docs — agent registry / deployment** (langchain docs) | Registro declarativo de agentes con config/versionado |
| 3 | **AutoGen (Microsoft) — agent governance papers** (arXiv 2308.08155 + docs v0.4) | Multi-agente con roles, terminación, seguridad entre agentes |
| 4 | **AgentOps / LangSmith — tracing schemas** | El formato de trace (prompt/tools/cost/decision) para RE-01 |

### 5.2 · Model Governance (MG-01..04)
| # | Fuente | Qué me da |
|---|---|---|
| 5 | **OpenAI Evals framework** (github.com/openai/evals) | El harness de evaluación que usaré para evaluation-engine |
| 6 | **HELM — Stanford CRFM "Holistic Evaluation of Language Models"** (arXiv 2211.09135) | Taxonomía de métricas (accuracy, calibration, robustness, fairness) — para el schema de evals |
| 7 | **MLflow model registry docs** | Version pinning + stage de modelos (MG-02) |
| 8 | Papers de **LLM cost/latency SLO** (p.ej. "Efficiently Scaling Transformer Inference" arXiv 2211.05102 o mlc.ai/llm) | El formato de cost budget por request (MG-04) |

### 5.3 · Knowledge Governance (KG-01..03) + RAG
| # | Fuente | Qué me da |
|---|---|---|
| 9 | **"Lost in the Middle" (arXiv 2307.03172)** + **RAGAS framework** (explodinggradients/ragas) | Grounding score + métricas de retrieval para evals RAG |
| 10 | **ChromaDB / pgvector — metadata filtering docs** | Clasificación de documentos (KG-02) con access_roles (ya existe en el schema) |
| 11 | **"HotpotQA/DiReCT" o "Evaluating Verifiability" papers** | Multi-hop grounding — para evals de knowledge (Ola 3.4) |

### 5.4 · Memory Governance (MEM-01..03)
| # | Fuente | Qué me da |
|---|---|---|
| 12 | **MemGPT (arXiv 2310.08560)** | Memoria por capas con TTL — el patrón de MEM-01 |
| 13 | **PII detection: Microsoft Presidio** (github) | El detector que consumirá MEM-02 (PII prohibido en memoria) |

### 5.5 · RAI (7 pilares)
| # | Fuente | Qué me da |
|---|---|---|
| 14 | **NIST AI RMF 1.0** (+ el Generative AI Profile de 2024) | El mapeo Gobernar/Mapear/Medir/Gestionar → mis 7 pilares formales |
| 15 | **EU AI Act** (texto consolidado, en especial Annex III y el GPAI Code of Practice 2025) | Clasificación de riesgo y transparencia por diseño (Pilar 4-5) |
| 16 | **ISO/IEC 42001:2023** (AI management systems) | El esqueleto de accountability/owner por agente (Pilar 5) |

---

## OLA 6 — RED TEAM + EVALS A ESCALA

### 6.1 · Red Team
| # | Fuente | Qué me da |
|---|---|---|
| 17 | **Garak (NVIDIA, github.com/NVIDIA/garak)** — probes: promptinject, leakreplay, encoding, etc. | La estructura de `red-team/` por vectores — probe → resultado → veredicto |
| 18 | **PyRIT (Microsoft, arXiv 2404.01104 + github)** | Orquestador de ataques con scoring automático (RT-01..04) |
| 19 | **OWASP Top 10 for LLM Applications (2025)** | La checklist canónica: LLM01 prompt injection … LLM08 RAG poisoning … — mapea 1:1 con RT-01..04 |
| 20 | **CAI (Corca Advancing red-teaming Intelligence, arXiv 2024) + "Adversarial Attacks on LLM Agents"** | Tool-abuse y agent-hijacking específicos (RT-03/RT-04) |

### 6.2 · Evals
| # | Fuente | Qué me da |
|---|---|---|
| 21 | **Anthropic: "LLM-as-a-Judge" — arXiv 2306.05685 ("Judging LLM-as-a-Judge")** | El protocolo de juez con bias mitigation (position/order) |
| 22 | **Promptfoo / deepeval** (open source) | Formato YAML de casos de test para evals — el harness de 3.4/6.2 |
| 23 | **"Is GPT-4 a Good Data Annotator?" / arena-hard** — estilo de comparación por preferencia | Baselines de comparación entre candidatos de modelo (MG-03 fallback) |
| 24 | **GenAI-PII / "Towards Understanding Synthetic Data"** — privacidad en datasets | Para los evals de privacidad (familia safety) |

---

## Cómo decidme
1. **Conseguido** → marco y lo cito en el ADR de diseño de cada artefacto.
2. **No lo encontrás** → lo bus yo con web search en la sesión de diseño.
3. **Tenés otro mejor** → lo sustituís con nombre + link.

**Nada de las olas 5-6 se escribe sin esta lista cerrada.** El diseño que
hagamos con estas fuentes será lo que el manifest declare y el guardian
enforce — mejor las fuentes ahora que el rework después.

*Nota de alcance: las olas 1-4 (secrets, persistencia, LLM ops,
observabilidad) no dependen de esta lista — siguen su curso del PATH.*
