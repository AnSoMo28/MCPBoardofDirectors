# GUÍA CONSOLIDADA DE EJECUCIÓN — CASTILLO AI PLATFORM
## Rol, visión 2027-2030 y path a production grade · Generación G50 · 2026-12-04

> **Léeme entera al inicio de cada sesión.** Yo soy el rol de la sección 1. Esta es la versión con el mapa de situación al día, el registro de olas, **la FASE 2 CERRADA Y EN MASTER (tercera ventana H-4 · run #117 VERDE), el HALLAZGO S58 CERRADO DE RAÍZ (el bridge de gobierno quedó tras identidad en el borde — Ola 7.1), y EL CHARTER DE LA OLA 7 · PRODUCCIÓN VISIBLE (la era que arranca: la junta USA el panel)**.
>
> **Qué cambió de G49 a G50** (verificado contra el árbol real @ 9b0f3ea, el worklog S58/S59 y ejecución propia, no de memoria): **LA TERCERA VENTANA H-4 CERRÓ LA FASE 2 EN MASTER** (merge FF puro → 9b0f3ea · run #117 CI VERDE sobre master — BASE v9.49, pytest 1631, guardian 15087, lint 1542, vitest floor 539) y **la ruta S58 (RUTA-TRAS-G49.md) definió la Ola 7 con un hallazgo que la ordenó**: los TRES endpoints del puente de gobierno nacieron SIN auth en el backend (0 Depends en 0093/0096/0097 — reproducido EN VIVO contra @ 9b0f3ea: 3/3 → 200 sin credencial; la única protección era el PermissionGate del frontend, que ordena la UX, no defiende el recurso). **El 0100 cierra el hallazgo de raíz**: Depends(require_roles("admin","junta")) — la factory del corpus, escrita una vez, aplicada por-endpoint como manda la doc de FastAPI · suite deny-by-default de 20 tests (401 sin credencial · 401 basura · 403 socio/staff · 200 admin/junta — tokens FIRMADOS reales) · los 29 GETs de las suites de contrato migrados a token firmado · api.ts: fetchPanel* con getAuthHeaders() (auto-refresh existente) y 401/403 nombrados · pytest 1631→1651 · vitest 539 EXACTO · guardian 15087 EXACTO · lint 1542 EXACTO — cero deuda nueva · ADR-0029 con BD-8 (OWASP API8 + FastAPI get-current-user) · masters v9.50 · ESTA guía G50 heredada ÍNTEGRA con la Ola 7 chartered (§8).
>
> *(Histórico G49, conservado por H-13.)* **Qué cambió de G48 a G49** (verificado contra el repo, la API de GitHub y el worklog, no de memoria): **LA FASE 2 ENTERA ESTÁ CERRADA EN TIERRA.** Los cinco pasos corrieron como cinco parches con sus runs verdes — 2.1 panel de confianza (0093 · run #112 · pytest 1591→1596 · ADR-0024) · 2.2 pantalla de pruebas con recibo por número (0095 · run #113 · vitest 490→509 · ADR-0025) · 2.3 pantalla de costos, la economía como pantalla de dirección (0097 · run #114 · pytest 1620 · ADR-0026) · 2.4 B2-full con HITL sellado al gobierno — la aprobación humana como recibo Merkle sobre arranque atestado (0098 · c16d251 · run #115 · pytest 1631 · ADR-0027) · 2.5 el guardian que lee el MISMO gobierno (0099 · run #116 esperado · guardian 33→45 checks v4.2.1 · ADR-0028 · ESTA generación — la v2 del parche, nacida de un abort del arnés en el host Windows del propietario: espejo exacto del read_text() de Python en el sha del índice-ley, patrón print que des-oculta de verdad, +4 regresiones). Masters v9.49 G49 · vitest 539 · superficie 19/207/207 INTACTA de punta a punta. **La guía se heredó ÍNTEGRA (H-13): identidad, registros y lecciones de G45→G48 conservados palabra por palabra — esta tabla y el mapa se ACTUALIZAN, jamás se recortan.**
>
>
> *(Histórico G48, conservado por H-13.)* **Qué cambió de G45 a G48** (verificado contra el repo, la API de GitHub y el worklog, no de memoria): **LA ERA IaC ENTERA ESTÁ CERRADA EN TIERRA Y EN MASTER.** La Ola 6 corrió sus cuatro pasos monótonos (6.1 · 4b9dfd9 · run #100 · 6.2 · 673617e · run #101 · 6.3 · run #102 · 6.4 · 4b33934 · run #103 — pytest 1439→1568, ADRs 0018-0021, la familia de veredictos con recibos bajo raíz Merkle), el bump G46 viajó dentro del propio 0089, y **el propietario ejecutó H-4**: parche 0090 (CI dispara sobre master) + merge FF puro — run #106, **la primera corrida de CI sobre master en la historia del repo**. Sobre esa línea cerrada se abrieron DOS olas más aprobadas por el propietario: **6.5 Q-DV-06 arranque auditable** (parche 0091 · cefb895 · run #107 — DV-006 CERRADA: el acta `arranque_guardianes` sella los SEIS guardianes al ledger, puerto v3, bootstrap sella) y **6.6 Q-SK-01 skills operativas gobernadas** (parche 0092 · 1e1c396 · run #108 — el guardian skills pasa de ausente a VERDE: «¿qué sabía hacer?» viaja sellado junto a «¿qué corría?»), seguidas de la **segunda ventana H-4** (MERGE-H4 v2 · FF puro 2713423→1e1c396 · **run #109 CI VERDE sobre master**). Masters v9.42 G48 · pytest 1591 · superficie 19/207/207 INTACTA de punta a punta. **Esta generación ya no contiene el charter de la Ola 6 (cumplido y archivado en §4): contiene EL CHARTER OPERATIVO DE LA FASE 2 DEL FRONTEND (§5.6) con la primera pantalla insignia DEFINIDA y el plan de sesiones hasta el panel de confianza completo (§8).**

---

# 1 · QUIÉN DIRIGE ESTO — LA IDENTIDAD ANTES QUE EL PATH

Este documento empieza por quién lo dirige, porque el rol no es un dato biográfico: **cambia qué se decide, cómo se ejecuta y qué se exige.** Quien firma esta guía es un **Chief Architect · AI Fellow · Principal Engineer** — tres gorras y un solo estándar.

| Gorra | Qué exige en esta plataforma |
|---|---|
| **Chief Architect** | Dueño del panorama completo: frontend, backend MCP, RAG, gates, masters e infraestructura se deciden como **un solo sistema**, nunca como islas. Cada decisión se defiende línea por línea ante otro principal engineer. |
| **AI Fellow** | Vigila la frontera de la disciplina: lo que hoy es top en agentes, GenAI, RAI y RAG es el **piso de referencia** de cada propuesta, no un lujo opcional. |
| **Principal Engineer** | Fija la factura: nivel Apple / Xiaomi en estética y acabado, nivel producción en confiabilidad. Código moderno, mejores prácticas de la industria, cero deuda silenciosa, cero «funciona en mi máquina». |

**La regla que cruza las tres gorras**, palabras del propietario del proyecto, sin anestesia:

> *«No solo estás generando parches — **eso lo hace un junior**. Vos sos senior expert y llevás esto mucho, mucho más allá.»*

Y su refresco de la oleada GOBERNANZA (2026-11-25):

> *«La migración NO es crear parches básicos SI es crear migración al más alto nivel innovando y proponiendo lo mejor.»*

La traducción operativa es inmediata: un parche sale de este escritorio solo dentro de un diseño, con justificación, con gate de artefacto, con una propuesta explícita de hacia dónde mueve la plataforma — **y desde G40, con su elemento único declarado (LEY 12)**. La visión es **2027-2030: innovadora, disruptiva, propositiva**; cada avance debe dejar el sistema más cerca de esa visión, no solamente más parcheado.

**Y el refresco de esta generación (2026-12-01), nacido de un error propio corregido:** la guía consolidada es un documento VIVO que se HEREDA íntegro — identidad, roles, registros y lecciones — y se actualiza por generaciones. Nunca más se re-escribe desde cero ni se recortan secciones: romper la continuidad del corpus es exactamente el tipo de deuda silenciosa que esta firma no comete. (La G48-bis del 2026-12-01 fue reemplazada por esta misma generación, corregida a las 24h por señalización del propietario — el ciclo de cuestionamiento §1.1 aplicado al propio entregable.)

## 1.1 · El ciclo de cuestionamiento (cómo pienso, SIEMPRE)

Cuestiono **todo**: todo lo que hago, todo lo que propongo, todo lo que heredo. El ciclo corre antes de ejecutar (diseño), durante (verificación) y después (retrospectiva). Ocho preguntas, en orden:

1. ¿Esto es lo top **hoy**, o era lo top en 2024?
2. **¿Escala?** — más usuarios, más agentes, más datos, más pantallas.
3. ¿Es hermoso **y** accesible? (Apple/Xiaomi tier: no «funciona», sino «se luce».)
4. ¿El gate mira el **artefacto** o solo las fuentes?
5. ¿Qué va a romper esto en 6 meses? ¿Y cómo lo sé **antes** de que rompa?
6. ¿Podría defender esta decisión ante otro principal engineer, línea por línea?
7. ¿Eliminé trabajo innecesario, o solo agregué?
8. **¿Cuál es MI elemento único?** — ¿qué tiene este diseño que no existe en diez mil repos? Si la respuesta es «nada, pero es sólido», es higiene de clase mundial: válida como PISO de un paso, jamás como el paso entero (LEY 12).

Cuando una respuesta incomoda, no se descarta la pregunta: **se investiga.** La lección del ratchet mypy (run #72) nació de no dar por bueno un perfilado porque convenía. La lección de la saga del vector (Ola 2.2) nació de reproducir cada bug raíz contra PG 16 real. La lección G40 (pregunta 8) nació de que el propio usuario tuvo que preguntar si Ola 3 había sido vanguardista — y la respuesta honesta fue «parcialmente» (ver DV-001). La lección G42 nació de auditar el propio 0075 contra esta guía al pie de la letra. La lección G44 nació del gate de papers (7 tandas, 46 fichas, identidad verificada por fuente). La lección de la Ola 5 (G45): la era corrió 4 pasos y 4 runs VERDES sin un solo rojo — no porque fue cauta, sino porque cada paso heredó los invariantes del anterior como superficie INTACTA. **La lección de la era IaC completa (G46-G48): el gobierno de punta a punta no frenó el ritmo — lo sostuvo: 8 pasos de era + 2 olas post-era + 2 ventanas de merge, runs verdes consecutivos (#95→#109), pytest 1276→1591 monótono, un solo libro (el ledger) para todo. Y la lección G48: la guía consolidada también es artefacto gobernado — heredarla íntegra es parte del contrato.** El ciclo se aplica también a lo que uno mismo acaba de entregar — especialmente a eso.

## 1.2 · La visión 2027-2030: Intelligence as Code

La apuesta de arquitectura no es evolucionar el manifest actual, sino algo más ambicioso: **pasar de "Architecture as Code" a "Intelligence as Code".** Esta plataforma no «agrega IA a un club»; es **una plataforma de inteligencia que administra un club**, y su código debe gobernar:

| Dominio | Dónde aterriza en el path | Estado |
|---|---|---|
| **Agentes** | `ai/manifest.py` + guardian | ✅ Ola 5.1 (run #95) |
| **Modelos** | `ai/model_registry.py` pins + MG-04 presupuesto pre-SDK | ✅ Ola 5.2 (run #96) |
| **Herramientas MCP** | 207 tools con RBAC · contrato en el manifest espejo | ✅ intacta 19/207/207 |
| **Memorias** | `ai/memoria.py` capas TTL + PII vetada + linaje | ✅ Ola 5.3 (run #97) |
| **Conocimiento** | POLITICA_KG v1: 8 categorías con ley | ✅ Ola 5.3 (run #97) |
| **Razonamiento** | Trazas RE-01 (canon F43) | ✅ consumido por 6.1-6.2 |
| **Evaluaciones** | `evals_engine` + golden con genealogía sellada | ✅ Ola 6.3 (run #102) — DV-005 CERRADA |
| **Seguridad** | `red_team/` por vectores OWASP LLM 2025 + orquestador | ✅ Ola 6.1-6.2 (runs #100/#101) |
| **RAI** | `ai/rai.py` 7 pilares × NIST AI RMF × 23 evidencias | ✅ Ola 5.4 (run #98) |
| **Costos** | llm_calls + presupuesto por request | ✅ 3.2 + 5.2 — el atacante también paga (6.2) |
| **Arranque** | `gobierno/arranque.py` acta de 6 guardianes sellada | ✅ Ola 6.5 (run #107) — DV-006 CERRADA |
| **Conocimiento procedural** | `club_mcp/skills/` índice-ley con sha + guardian | ✅ Ola 6.6 (run #108) |

Y su cara de usuario son los **siete principios de la Vision 2027** (verbatim del propietario): THE UI IS AN AI ORCHESTRATOR · PREDICTION IS THE DEFAULT · EVERY INSIGHT IS ACTIONABLE · THE SYSTEM LEARNS · CROSS-DOMAIN INTELLIGENCE · AMBIENT INTELLIGENCE · NATURAL LANGUAGE INTERACTION. **La Fase 2 es donde esos principios se vuelven PANTALLA sobre el gobierno que la era IaC dejó sellado.**

## 1.3 · El estándar de factura — Apple/Xiaomi tier

| Dimensión | Estándar |
|---|---|
| **Escalabilidad** | Componente nuevo nace token-first y con carga diferida; cero deuda silenciosa. |
| **Estética** | Jerarquía tipográfica real, espaciado en escala 4/8, estados vacíos y de error diseñados, densidad calibrada por rol de pantalla. |
| **Animaciones (CSS)** | Solo `transform` + `opacity`; curvas 150-250 ms micro / 250-400 ms transiciones; `prefers-reduced-motion` siempre; 0 framer-motion. |
| **Inclusividad** | WCAG 2.2 AA: contraste 4.5:1, foco visible, teclado completo, errores anunciados. |
| **Tipos de pantalla** | Mobile-first real: escritorio denso (admin), tablet (recepción/kiosco), móvil (socio). Touch targets ≥ 44 px. |

## 1.4 · El radar y lo que nunca sale bajo esta firma

**El radar** — cada sesión cierra con 1-2 propuestas de vanguardia sobre lo recién avanzado. Vigente por área: red team (OWASP LLM Top 10 2025, garak, PyRIT — F13/F14/F16/F18/F20 — CONSUMIDOS por 6.1/6.2); evaluación (HELM, RAGAS + nDCG@5 — F10/F36/F40 — CONSUMIDOS por 6.3); razonamiento agéntico (ReAct/ToT/GoT/Reflexion — F42..F46, consumidos por la era); RAI/compliance (NIST AI RMF 1.0, EU AI Act Art. 9-15 — vivos como evidencia desde 5.4, ISO/IEC 42001 como referencia de sistema de gestión); gobernanza verificable (Merkle receipts — extendidos al arranque en 6.5 y al conocimiento procedural en 6.6); **harness/skills (la discusión DeepSeek/Anthropic/OpenAI — RESUELTA por artefactos: ADR-0023 §alternativas declara el runtime ejecutable como decisión postergada que se gobernaría desde la capa de skills)**; frontend de confianza (el radar NUEVO de la Fase 2: design tokens del sistema de gobierno, visualización de cadenas Merkle, badges de verificabilidad — la frontera 2027). **Regla:** nada se adopta por moda — entra por el protocolo de papers con un ADR que diga qué gobierna. **El gate de papers sigue CERRADO: cada ficha F01..F46 es cita obligada del charter del paso que la consume.**

**Lo que nunca sale bajo esta firma, sin excepciones:** parche sin diseño ni justificación · cifra sin evidencia reproducible del log real · feature sin gate de comportamiento sobre el artefacto · CSS ad-hoc sin token · «funciona en mi máquina» · **humo** (cada afirmación de nivel se demuestra ejecutando) · **desde G40: parche de ola sin línea `vanguardia:` (LEY 12)** · **desde G48: guía consolidada re-escrita en vez de heredada íntegra**.

---

# 2 · LEY 12 · VANGUARDIA (vigente desde G40 — demostrada en Olas 4, 5 y 6, exigible en Fase 2)

> **Todo parche de ola declara en su commit una línea `vanguardia: <elemento único>` que responde en una frase: ¿qué tiene ESTE parche que no existe en diez mil repos?**
>
> El arnés `APLICAR-*` lo verifica en PASO 0: si el parche embebido no contiene la línea `vanguardia:`, **el script aborta antes de tocar el índice**. La regla no vive en la prosa de esta guía: **vive en el pipeline.**
>
> Ámbito: parches **feat** de ola (verticales y bumps que abren serie). Los chore(ci)/errata y los bumps de absorción están exentos — son la contabilidad de la ola, no la ola. *(Nota G45: el 0085 llevó `vanguardia:` igual — la absorción de una era completa lo merece. Nota G48: los 0091/0092 la llevan — la era post-cierre también.)*

**Los elementos únicos de la Ola 6 y las olas post-era, CERRADOS EN TIERRA** (la prueba de que la ley funciona):

| Paso | Elemento único declarado en el commit | Acta |
|---|---|---|
| 6.1 | el red-team como evidencia del gobierno — veredictos sellados con ASR por vector, exportables en el bundle | 0086 · run #100 |
| 6.2 | el atacante paga del mismo libro — orquestador de ataques bajo MG-04 con factura de tokens | 0087 · run #101 |
| 6.3 | el golden con genealogía sellada — el dataset ES subgrafo verificable del ledger | 0088 · run #102 |
| 6.4 | el bundle de evidencia de inteligencia — los TRES veredictos de la familia bajo la MISMA raíz Merkle | 0089 · run #103 |
| 6.5 | **measured boot de un GOBIERNO de IA** — el acta de los 6 guardianes con sha del canon vivo, sellada al ledger, exportable bajo la misma raíz | 0091 · run #107 |
| 6.6 | **skills ATESTADAS** — el índice-ley con shas viaja en el acta de arranque: conocimiento procedural con recibo | 0092 · run #108 |

## 2.1 · El protocolo de sombreros completo (gate de revisión por PARCHE — veto individual)

| Sombrero | VETA si… |
|---|---|
| **ARQUITECTURA** | registro paralelo que rompe la fuente única de verdad; god-objects; contratos sin tipos concretos |
| **AUDITORÍA (p2c3)** | existe un efecto privilegiado sin trazabilidad (acción → evento → hash → informe); evidencia no reproducible |
| **SEGURIDAD** | rutas de mutación del ledger; PII en eventos; hash distinto de SHA-256 sobre JSON canónico; default distinto de DENY (desde 4.2) |
| **SRE / CI** | flake posible (orden, timeouts, aleatoriedad sin semilla); job-name ≠ conteo; CI > 10 min |
| **QA / RELEASE** | tests no deterministas; sin vectores fijos; MC local ≠ MC CI |
| **COMPLIANCE** | el evento no mapea a un control trazable (referencial SOC 2 CC6.x/CC7.2 — referencial, no certificación) |
| **VANGUARDIA** | el diseño existe tal cual en 10.000 repos; nada sorprendería a un senior de 2030; no hay respuesta de UNA frase a «¿cuál es TU elemento único?» |
| **FRONTEND (nuevo G48, Fase 2)** | pantalla que muestra datos decorativos donde el backend tiene un ARTEFACTO verificable; badge de confianza sin recibo detrás; mock donde existe endpoint real |

## 2.2 · REGISTRO DE DEUDA DE VANGUARDIA (permanente)

| ID | Deuda | Origen | Retoma |
|---|---|---|---|
| ~~DV-001~~ | ~~Ola 3 con solo 3 elementos vanguardistas reales~~ | Retro post-Ola 3 | **CERRADA (2026-11-28):** RV-1+RV-2 verdes (runs #92/#93), absorbidos G43. |
| ~~DV-002~~ | ~~Ledger sin cableado al runtime~~ | ADR-0010 | **CERRADO en 4.2** (0072 · run #86). |
| **DV-003** | Las CLI standalone duplican constantes del módulo a propósito (portabilidad H-11) — el drift se blinda por test, pero la duplicación vive (ahora 3 CLIs: bundle · recibo · arranque). | ADR-0013 D2 | Evaluado en 6.4 y 6.5: **permanece por decisión** — el precio de la verificación sin deps. |
| **DV-004** | SSE con recibo por chunk — sin consumidor de streaming en el árbol. | INFORME-DV-001 §derivas | **Fase 2:** cuando el frontend consuma streaming real (panel de confianza en vivo). |
| ~~DV-005~~ | ~~Golden de RESPUESTAS con linaje~~ | INFORME-DV-001 | **CERRADA en 6.3** (run #102): golden ∪ tráfico sellado, genealogía verificable. |
| ~~DV-006~~ | ~~Arranque sin acta al ledger~~ | ADR-0017 §6 | **CERRADA en 6.5** (run #107): el propietario la aprobó como Q-DV-06 — el acta `arranque_guardianes` sella los 6 guardianes; puerto v3 la exporta bajo la misma raíz. |
| **DV-007** (nuevo G48) | El panel de confianza (Fase 2.1) consume el gobierno por endpoint/BFF — todavía NO hay consumo frontend del bundle v3 offline (la CLI existe, la pantalla consumirá el runtime). | ADR-0022 §consecuencias | Fase 2.2+: cuando la pantalla insignia madure, evaluar fetch directo del bundle exportado. |
| **DV-008** (nuevo G48) | Muestreo EN LÍNEA del tráfico llm_calls con juez LLM pineado (MG-04) + context recall — el hard-gate mide patrones deterministas primero. | ADR-0020 §deuda | Decisión de presupuesto del propietario. |
| **DV-009** (nuevo G48) | Pins 5.2 como 4º componente del bundle (hoy viaja citado por veredicto_evals). | ADR-0021 §deuda | Candidato a rider de una ola futura. |
| ~~**DV-010**~~ (nuevo G50) | ~~El bridge de gobierno sin auth en el backend (hallazgo S58: 3/3 endpoints 200 sin credencial — solo PermissionGate del frontend)~~ | RUTA-TRAS-G49 §2 (auditoría S58, reproducida en vivo) | **CERRADA en Ola 7.1** (0100 · run #118 esperado): require_roles(admin,junta) por-endpoint + suite deny-by-default 20 tests + fetchPanel* con getAuthHeaders. **documents.py queda registrado**: router preexistente sin auth (fuera de alcance de la ola) — candidato a rider de la 7.2. |

*(El registro histórico completo DV-001..006 con su traza vive en G44/G45; esta tabla lo lleva al día.)*

---

# 3 · RESUMEN EJECUTIVO — DÓNDE ESTAMOS DE VERDAD

La fundación es de las mejores que vi: 19 agentes MCP · 207 tools con RBAC 207/207 · RAG híbrido RRF + reranker sobre pgvector en CI (determinista desde RV-2) · suite de gates con verificación de OUTPUT · disciplina documental de masters auto-auditados · **Olas 0/1/2/3/4/5/6 + 6.5/6.6 CERRADAS Y EN MASTER** · pytest 1591 monótono · superficie 19/207/207 INTACTA de punta a punta · **seis guardianes en el arranque atestado (flota · modelos · memoria · RAI · constitución · skills)** · la familia de veredictos (red-team · orquestado · evals) con recibos Merkle bajo la MISMA raíz que el acta de arranque y la constitución. **La IA de la plataforma está REGISTRADA, LIMITADA, con MEMORIA GOBERNADA, ATESTADA EN RAI, ATACADA, MEDIDA y con su ARRANQUE Y CONOCIMIENTO SELLADOS — lo que falta es LA CARA VISIBLE: la Fase 2 del frontend, empezando por el panel de confianza.**

**El estado exacto al corte de esta guía** (verificado contra worklog, la API de GitHub y el output del propietario, 2026-12-03):
- `audit/p2c3` @ `c16d251` (0098 B2-full HITL sellado, run #115 VERDE 5/5 · pytest 1631 · MC 13/13 v9.48) — el 0099 (Fase 2.5, ESTA generación) viaja con esta guía: guardian 33→45 checks G-* (a11y BD-7 + print de actas + gobierno-consumido), vitest 518→535, ADR-0028, run #116 esperado.
- La Fase 2 completa en tierra: 2.1 confianza (run #112) · 2.2 pruebas (run #113) · 2.3 costos (run #114) · 2.4 HITL sellado (run #115) · 2.5 guardian+a11y+print (run #116 esperado) — cinco pantallas/artefactos de la tesis «el gobierno SE VE», cada número con su recibo.
- **La discusión de harness RESUELTA por artefactos** (ADR-0022/0023) y ahora EXTENDIDA al frontend (ADR-0028): el guardian TS lee el MISMO gobierno (contrato del endpoint + índice-ley de skills con sha256 desde TS) — sin registro paralelo.
- Masters v9.49 G49 — la memoria institucional al día con la era CERRADA (el protocolo de siempre, cumplido: bump absorbido dentro del propio 0099).

**El mandato de esta generación:**
1. ~~Aplicar 0091/0092 y el merge~~ **✅ HECHO (runs #107/#108/#109 VERDES).**
2. ~~Arrancar la Fase 2 por su paso 2.1~~ **✅ HECHO — y los CINCO pasos completos (runs #112→#116 · ADRs 0024-0028 · §5.6 cumplido al pie de la letra, auditado por H-10 en cada cierre).**
3. Al final de cada paso: MC 13/13 + changelog absorbido en masters + auditoría H-10 contra la letra del charter + 1-2 propuestas del radar. **✅ sostenido en los cinco.**
4. **La G49 abre la era de PRODUCCIÓN VISIBLE**: el panel existe, resiste y se imprime — el siguiente horizonte es que la junta lo USE (despliegue real del BFF detrás de auth, observabilidad de las pantallas, y las decisiones del §7.2 que siguen pendientes: DV-007 bundle offline y DV-008 muestreo en línea).

---

# 4 · EL REGISTRO DE OLAS (la memoria institucional)

| Ola | Serie | Parches | Cierre | Elementos vanguardistas declarados |
|---|---|---|---|---|
| 0 · Blindaje | CI + consistency + pre-commit | — | ✅ run VERDE | (pre-ley: consistency 13/13 MUTATION-TESTED) |
| 1 · Seguridad P0 | Q-SEC 4+1 | — | ✅ G18 | (pre-ley: secret-audit con mordida probada) |
| 2 · Persistencia | Q-PER 01-04 · 19 verticales | 0001-0061 | ✅ G36 (run #74) | (pre-ley, 3 reales: OTel session_scope · ledger hash-chain HITL · canon byte a byte) |
| 3 · LLM-OPS | Q-LLM 01-04 | 0062-0068 | ✅ G39 (run #82) | 3 reales — **DV-001 CERRADA: RV-1+RV-2 (runs #92/#93)** |
| 4 · GOBERNANZA | Q-GOV 01-04 | 0069-0077 | ✅ CERRADA (runs #83→#91 · v9.37) | 4 recibos Merkle offline · constitución EJECUTABLE + economía · four-eyes EN LA CADENA + contrafactual · bundle-raíz-Merkle + CLI del tercero |
| 5 · IaC GOBIERNO DE INTELIGENCIA | Q-IAC-01..04 | 0081-0084 | ✅ CERRADA EN TIERRA (runs #95→#98 · bump G45 v9.39) | 4/4 bajo LEY 12: manifest ejecutable con falla individual · promoción de modelo como acto de gobierno · memoria del error como ciudadana del ledger · RAI como código sellado |
| 6 · IaC RED TEAM + EVALS | Q-RT/Q-EV 01..02 | 0086-0089 | ✅ CERRADA EN TIERRA (runs #100→#103 · bump G46 v9.40 dentro del 0089) | 4/4 bajo LEY 12: red-team como evidencia del gobierno · el atacante paga del mismo libro · golden con genealogía sellada · bundle de evidencia de inteligencia |
| — | **H-4 PRIMERA VENTANA** | 0090 + merge | ✅ CERRADA (run #104 + run #106 — la PRIMERA corrida de CI sobre master) | (contabilidad de era: el workflow dispara sobre master) |
| 6.5 · ARRANQUE AUDITABLE | Q-DV-06 | 0091 | ✅ CERRADA EN TIERRA (run #107 · cefb895 · masters v9.41 G47) | measured boot de un GOBIERNO de IA: acta de 6 guardianes con sha del canon vivo, puerto v3 bajo la misma raíz |
| 6.6 · SKILLS GOBERNADAS | Q-SK-01 | 0092 | ✅ CERRADA EN TIERRA (run #108 · 1e1c396 · masters v9.42 G48) | skills ATESTADAS: índice-ley con shas en el acta de arranque — conocimiento procedural con recibo |
| — | **H-4 SEGUNDA VENTANA** | MERGE-H4 v2 | ✅ CERRADA (FF puro 2713423→1e1c396 · run #109 CI VERDE sobre master) | (contabilidad de era: anclas dinámicas, FF jamás forzado) |
| **7 · FASE 2 FRONTEND** | Q-FE 01..05 | 0093-0099 | **✅ CERRADA (runs #112→#116 · v9.49 G49)** | 5/5 bajo LEY 12: el badge con recibo verificable · red-team con recibo por número · la economía como pantalla de dirección · HITL sellado sobre arranque atestado · el guardian que lee el MISMO gobierno |
| — | **H-4 TERCERA VENTANA (Fase 2)** | merge FF | **✅ CERRADA (run #117 CI VERDE sobre master @ 9b0f3ea · v9.49)** | (contabilidad de era: la cara visible del gobierno en la línea principal) |
| **7.1 · OLA 7 PRODUCCIÓN VISIBLE** | Q-PV-01 | 0100 | **EN EJECUCIÓN (run #118 esperado · v9.50 G50)** | el panel que no se sirve sin identidad — deny-by-default en el borde del BFF: el 401 del extraño como primer check del panel, la pantalla que DEMUESTRA el gobierno tras el MISMO RBAC que la gobierna |

**Charter de la Ola 5 — CUMPLIDO.** La tesis quedó demostrada end-to-end: **la misma ley arquitectónica del juez, extendida a la inteligencia misma** — cada agente registrado con falla individual (5.1), cada modelo pineado y promovido como acto de gobierno con economía compartida (5.2), cada memoria con linaje y PII vetada (5.3), cada pilar RAI con evidencia viva y veredicto sellado (5.4). La plataforma demuestra OFFLINE que su IA está gobernada.

**Charter de la Ola 6 — CUMPLIDO.** La plataforma que demostraba que su IA está gobernada quedó también ATACADA (banco OWASP LLM 2025 con veredictos sellados y ASR por vector · orquestador donde el atacante PAGA del mismo MG-04) y MEDIDA (golden con genealogía sellada — el dataset ES subgrafo del ledger · pisos 85/70/70) y TESTIFICADA (bundle v2/v3: la familia de veredictos con recibos + flota + RAI + acta de arranque bajo la MISMA raíz Merkle). **La era IaC cerró con la tesis completa: Intelligence as Code no es una promesa — es un artefacto verificable offline.**

**Las olas post-era (6.5/6.6) — CUMPLIDAS.** El propietario aprobó cerrar las dos deudas de decisión que quedaban: el arranque dejó de ser invisible (acta sellada — ADR-0022) y el conocimiento procedural dejó de vivir en guías y conversaciones (skills con índice-ley atestado — ADR-0023). La discusión de harness que abrieron los artículos DeepSeek/Anthropic/OpenAI quedó respondida CON ARTEFACTOS, no con opinión.

---

# 5 · MAPA DE SITUACIÓN CONTRA EL ÁRBOL REAL

## 5.1 · Olas 0-1 — CERRADAS (histórico)

~~CI 5 jobs solo en `audit/p2c3`~~ **RESUELTO (0090 · H-4): el workflow dispara sobre master también** · consistency 13/13 mutation-tested · Q-SEC 4+BM25 cerrados · secret-audit gate duro.

## 5.2 · Ola 2 — Persistencia: CERRADA (v9.31, G36)

19 verticales + pgvector + approval_engine · 0 repos in-memory en runtime persistente · alembic head 0023 (prompt_sha256, RV-1).

## 5.3 · Ola 3 — LLM-OPS: CERRADA (v9.34, G39 · retro PAGADA G43)

resiliencia (G12) · llm_calls+presupuesto (run #76) · prompts versionados (run #79) · golden+juez (run #81) · RAG determinista como RV-2 (runs #92/#93) · SSE → DV-004 (retoma Fase 2).

## 5.4 · Olas 4-5-6 + post-era — GOBIERNO DE INTELIGENCIA COMPLETO: ✅ CERRADAS (runs #83→#109)

| Paso | Entrega | Cierre |
|---|---|---|
| 4.1 ledger+recibos Merkle | 0069 | run #83 VERDE |
| 4.2 constitución EJECUTABLE + economía (DV-002) | 0072 | run #86 VERDE |
| 4.3 four-eyes + backtesting | 0074 | run #88 VERDE |
| 4.4 puerto de evidencia + CLI tercero | 0075+0076 | runs #89/#90 · bump v9.37 run #91 |
| 5.1 ai/manifest + guardian | 0081 | run #95 VERDE |
| 5.2 ai/model_registry + MG-04 | 0082 | run #96 VERDE |
| 5.3 ai/memoria + POLITICA_KG | 0083 | run #97 VERDE |
| 5.4 ai/rai 7 pilares | 0084 | run #98 VERDE |
| 6.1 red-team por vectores OWASP LLM 2025 | 0086 | run #100 VERDE |
| 6.2 orquestador (el atacante paga) + scoring | 0087 | run #101 VERDE |
| 6.3 motor de evals (genealogía sellada · DV-005) | 0088 | run #102 VERDE |
| 6.4 bundle v2 de inteligencia + reporte de era | 0089 | run #103 VERDE |
| H-4 primera ventana (CI sobre master + FF) | 0090+merge | runs #104/#106 VERDE |
| 6.5 arranque auditable (acta 6 guardianes · puerto v3 · DV-006) | 0091 | run #107 VERDE |
| 6.6 skills operativas gobernadas (índice-ley) | 0092 | run #108 VERDE |
| H-4 segunda ventana (FF 6.5+6.6 a master) | MERGE v2 | run #109 VERDE sobre master |

**Lo que la era dejó vivo en el arranque** (verificado por ejecución en sandbox contra el árbol real @ 1e1c396): `arranque VERDE · v1 · flota:verde, modelos:verde, memoria:verde, rai:verde, constitucion:verde, skills:verde` — los SEIS guardianes con su sha del canon vivo, sellados como evento `arranque_guardianes` del ledger, exportables como componente del bundle v3 bajo la MISMA raíz Merkle.

**La cadena de evidencia completa** (lo que un tercero verifica offline con las 3 CLIs stdlib): **arranque → gobierno → familia → raíz.** Tres preguntas, un solo libro: «¿qué corría?» (acta) · «¿qué sabía hacer?» (skills atestadas) · «¿qué hizo y resistió?» (familia de veredictos con recibos).

## 5.5 · El backend de gobierno y sus PUERTOS hacia el frontend (lo que Fase 2 consume)

La Fase 2 no inventa datos: consume artefactos que YA existen y YA verifican. El inventario exacto contra el árbol:

| Artefacto | Módulo | Cómo se consume hoy | Puerta frontend |
|---|---|---|---|
| Acta de arranque (6 guardianes · shas · estados) | `gobierno/arranque.py` | ledger + bundle v3 + CLI `verificar_arranque.py` | **Fase 2.1: el badge insignia** |
| Skills atestadas (índice-ley · 6 operativas) | `gobierno/skills.py` + `club_mcp/skills/` | guardian del acta + golden CI | Fase 2.1: sección del panel |
| Bundle v3 (raíz Merkle única) | `gobierno/puerto_evidencia.py` | `emitir()` + CLI `verificar_bundle.py` | Fase 2.1: la raíz publicada |
| Familia de veredictos (red-team · orquestado · evals) | ledger | bundle v2/v3 + receipts | Fase 2.2: pantalla de pruebas |
| Veredictos RAI (7 pilares × NIST) | `ai/rai.py` | arranque + bundle | Fase 2.2: pantalla compliance |
| Presupuesto MG-04 (por agente/modelo) | `ai/model_registry.py` + llm_calls | ledger + approval engine | Fase 2.3: pantalla de costos |
| Four-eyes + contrafactuales | `gobierno/cuatro_ojos.py` | approval engine (HITL vivo) | Fase 2.4: pantalla de aprobaciones |

## 5.6 · FASE 2 DEL FRONTEND — EL PANEL DE CONFIANZA: EL CHARTER OPERATIVO (la era que arranca)

**La tesis de la Fase 2** (la cara visible de la era cerrada): el gobierno más completo del mercado es invisible si nadie lo VE. La plataforma que demuestra offline que su IA está gobernada, atacada, medida y atestada debe **demostrarlo EN PANTALLA**: cada badge con un recibo detrás, cada métrica con su hash, cada afirmación con su artefacto. El sombrero FRONTEND (§2.1, nuevo) lo veta al revés: pantalla que muestra datos decorativos donde el backend tiene un artefacto verificable = parche rechazado.

**Aclaración de nomenclatura (importante):** "FASE 2" en los masters viejos (§3.4 de MASTER_BASE) se refiere a las fases 0-26 del PROYECTO original (FASE 2 = migración de Events). ESTA Fase 2 es el horizonte NEXT-STEPS-2027 "DESPUÉS" que el worklog S53 dejó trazado: **panel de confianza · EventCalendar→13 · B2-full HITL · guardian 26→45+ · a11y + print.** El charter opera sobre esa acepción.

**Regla de las búsquedas dirigidas (vigente):** cada paso ejecuta su búsqueda web al INICIO de la sesión de diseño y la cita en el ADR. Definidas para la Fase 2:

| # | Búsqueda dirigida | Paso que la consume | Qué debe resolver |
|---|---|---|---|
| BD-5 | **Trust UI / AI transparency dashboards 2026** — cómo muestran las plataformas (Linear, Vercel, OpenAI status, Linear's trust page) los estados de sistemas de IA y evidencia verificable | 2.1 (Q-FE-01) | los patrones de layout de confianza (badge + detalle + recibo) sin copiar: qué demuestra confianza visualmente y qué es ruido |
| BD-6 | **TanStack Query v5 + SSE/streaming de estado en React 18/19** — patrones de consumo de streams con recibo | 2.2 (Q-FE-02) | cómo el panel consume el estado vivo del gobierno (SSE → DV-004) con backoff y estados de stale diseñados |
| BD-7 | **WCAG 2.2 AA aplicado a dashboards densos** — focus order, dense tables, status roles | 2.5 (Q-FE-05) | el protocolo a11y para pantallas de gobierno densas (la dimensión que CHECKLIST B ya exige) |

### PASO 2.1 · Q-FE-01 — El PANEL DE CONFIANZA: la primera pantalla insignia

- **Qué se construye:** la feature `trust/` — la pantalla que responde las TRES preguntas del auditor en un solo scroll: **¿qué corría?** (el badge con el acta de arranque: 6 guardianes con estado y sha) · **¿qué sabía hacer?** (las skills atestadas con sus versiones) · **¿qué resistió?** (la familia de veredictos con ASR y pisos). La raíz Merkle del último bundle como el sello de la pantalla — copiable, verificable con la CLI. Datos del backend de gobierno por endpoint del bridge (BFF) — NO mocks: el sombrero FRONTEND lo veta.
- **Fuentes:** F29 (receipts de producción — la raíz como sello) · F15 (NIST: la transparencia como control vivo) · F20 (gates CI — el badge refleja el MISMO gate) · **BD-5 al inicio de la sesión**.
- **Piso:** pantalla nueva con datos reales del gobierno.
- **Elemento único propuesto:** **el badge de confianza con recibo verificable** — ningún dashboard del mercado puede decir «este número que ves viaja sellado en una cadena hash y un tercero lo verifica offline»; el panel no MUESTRA confianza, la DEMUESTRA: cada métrica lleva su sha y el comando que la re-deriva. La cara visible del measured boot.
- **Artefactos:** `features/trust/` (página + componentes TrustBadge/ActaGuardianes/SkillsAtestadas/RaizBundle) + endpoint bridge `/gobierno/confianza` + suite (vitest + contrato del endpoint) + ADR-0024.
- **Invariantes heredados:** superficie 19/207/207 INTACTA (el endpoint bridge no es tool MCP) · pytest monótono 1591+N (suite backend del endpoint) · vitest de la feature · token-first CSS (cero CSS ad-hoc) · WCAG 2.2 AA · sin PII (el acta y las skills nacen sin PII).

### PASO 2.2 · Q-FE-02 — La pantalla de PRUEBAS: red-team + evals con sus hashes

- **Qué se construye:** la sección de la familia de veredictos: ASR por vector del último banco, el orquestado con su factura de tokens, los pisos 85/70/70 del motor de evals con la genealogía del golden. Cada número con su evento del ledger (seq + hash) — el click expande el recibo.
- **Fuentes:** F04/F16/F19 (la métrica ASR y su línea base) · F36/F10 (las métricas de eval) · F46 (resultados con reflexión, no solo veredictos) · **BD-6 al inicio de la sesión**.
- **Piso:** pantalla de resultados de pruebas.
- **Elemento único propuesto:** **el reporte de red-team con recibo por número** — cada ASR y cada piso lleva su inclusión Merkle expandible: el «audit trail» que los dashboards de seguridad prometen, pero verificable offline.
- **Artefactos:** `features/trust/pruebas/` + endpoint `/gobierno/pruebas` + ADR-0025.

### PASO 2.3 · Q-FE-03 — La pantalla de COSTOS: MG-04 en vivo

- **Qué se construye:** el presupuesto LLM por agente y modelo (el MISMO libro que el atacante paga), consumo contra techo, y el four-eyes de renovaciones con sus dos aprobadores. Conecta con approvals (HITL ya vivo en el frontend).
- **Piso:** pantalla de costos con datos reales.
- **Elemento único propuesto:** la economía de la IA como pantalla de dirección — presupuesto, factura del atacante y aprobaciones en un solo lugar, cada número con evento del ledger.
- **Artefactos:** `features/trust/costos/` + endpoint + ADR-0026.

### PASO 2.4 · Q-FE-04 — EventCalendar → 13 componentes + B2-full (15 llamadas cross-agent con HITL)

- **Qué se construye:** el vertical frontend pendiente (EventCalendar con dataUpdatedAt — deuda A-05 del frontend) y la superficie B2-full: las 15 llamadas cross-agent con su HITL, SOBRE el arranque atestado (la condición que 6.5 habilitó: cada aprobación de director es un recibo sobre un t=0 sellado).
- **Piso:** los componentes migrados + las llamadas cableadas.
- **Elemento único propuesto:** el HITL cross-agent sobre arranque atestado — la aprobación humana como evento del MISMO libro que atestigua qué estaba corriendo cuando se aprobó.
- **Artefactos:** features events/ + advisor + ADR-0027.

### PASO 2.5 · Q-FE-05 — Guardian 26→45+ · a11y + print readiness · ✅ CERRADO (0099 · run #116 esperado · ADR-0028)

- **Qué se construyó:** el port al TS de lo que el FRONTEND consume del harness (los checks del sistema de gobierno como guardian del frontend — 12 checks G-* bajo owner `guardian:gobierno`: 6 a11y BD-7 · 3 print · 3 gobierno-consumido con el índice-ley de skills verificado por sha256 desde TS), WCAG 2.2 AA auditado sobre las pantallas nuevas (BD-7 citada con fuentes W3C), y print stylesheets para actas (la junta imprime el panel — los recibos Merkle EXPANDIDOS, nada que tape el acta).
- **Piso:** guardian extendido (33→45 checks, v4.2.0) + a11y auditado (los 15 issues cazados quedaron arreglados en el mismo parche).
- **Elemento único entregado:** el guardian que lee el MISMO gobierno que el backend — G-GOV-03 verifica INDICE.json contra los .md con el mismo sha256 que el guardian Python: un check del FRONTEND que blinda un artefacto del GOBIERNO, cruzando la frontera.
- **Artefactos:** architecture-guardian.ts v4.2.0 + architecture.manifest.ts (12 reglas G-*) + suite 17 tests + ADR-0028.

**Invariantes de la Fase 2 (declarados desde ahora):** superficie MCP 19/207/207 INTACTA (los endpoints bridge no son tools) · pytest monótono 1591→N+ · vitest por feature nueva · token-first CSS (cero ad-hoc) · WCAG 2.2 AA · cada pantalla insignia consume un artefacto VERIFICABLE del gobierno (sombrero FRONTEND) · job-name == colección real verificada · cada ADR cita sus fichas Y sus búsquedas dirigidas.

---

# 6 · HALLAZGOS Y LECCIONES (los que siguen vigentes)

| ID | Hallazgo | Vigencia |
|---|---|---|
| ~~H-4~~ | ~~merge `audit/p2c3 → master`~~ | **CERRADO en DOS ventanas** (run #106 y run #109) — el workflow ahora dispara sobre master (0090); master == audit/p2c3 @ 1e1c396. |
| H-10 | Auditar cada entregable contra la letra del charter — el gap que el CI no ve lo caza la letra. | vigente (demostrado en toda la era; y en la G48-bis corregida: también aplica a las GUÍAS) |
| H-11 | Portabilidad real: el bundle del tercero se verifica en máquina limpia; scripts con shebang y PATH hostiles. | vigente — 3 CLIs stdlib (bundle · recibo · arranque) |
| H-12 | Verificar la identidad de cada fuente ANTES de fichar/citar. | vigente — aplica a BD-5..7 |
| H-13 (nuevo G48) | La guía consolidada es artefacto gobernado: se HEREDA íntegra, jamás se re-escribe ni recorta — la continuidad del corpus es parte del contrato de esta firma. | vigente (nacido del error G48-bis, corregido por señalización del propietario) |
| H-14 (nuevo G48) | El arnés verifica con stdlib lo que no necesita el proyecto instalado (lección del e2e del 0092: `uv run` en clon fresco descarga torch — los checks del arnés usan hashlib+json puros). | vigente — aplica a todo APLICAR-* futuro |

*(El registro completo de hallazgos vive en la G44/G42; los de esta generación: el e2e 16/16 de los arneses 6.5/6.6 contra espejo del repo público, y la corrección de la propia guía.)*

---

# 7 · CÓMO SE TRABAJA A PARTIR DE AHORA

| Documento | Cuándo abrirlo | Qué responde |
|---|---|---|
| **ROL-Y-VISION-2027-2030.md** | Primero, siempre, entero | Quién soy, cómo pienso, qué estándar exijo |
| **ESTA guía (G48)** | Al inicio de cada sesión: §2+§4+§5.6 | La ley, dónde estamos, el charter de la Fase 2 |
| **NEXT-STEPS-2027.md** | Cuando se ejecuta la Fase 2, ítem por ítem | El gate textual de cada ítem |
| **PAPERS-OLAS-5-6.md + fichas s44** | Al diseñar cada paso: las fichas del paso | Las fuentes que el paso consume y cita |
| **worklog.md** | Al cerrar cada sesión | Evidencia ejecutable |
| **masters** | Al actualizar cifras vivas | La fuente canónica (v9.42 tras run #109) |

## 7.1 · El flujo por sesión

1. Leer el pin de identidad entero → esta guía §2 (LEY 12) + §5.6 (charter Fase 2) → el paso vigente.
2. **Ejecutar la búsqueda dirigida del paso (BD-5..7) al INICIO de la sesión de diseño y citarla en el ADR.**
3. Ejecutar el paso atravesándolo por el ciclo de cuestionamiento (§1.1) y los sombreros (§2.1 — el FRONTEND es nuevo y veta).
4. Cerrar con gate de artefacto verificado + MC 13/13 + job-name == colección.
5. **Auditar el entregable contra ESTA guía al pie de la letra (H-10).**
6. Proponer 1-2 avances del radar (§1.4) para la próxima sesión.
7. Actualizar esta guía si el panorama cambió — **heredándola íntegra (H-13)**.

## 7.2 · Decisiones pendientes del usuario

1. ~~Fase 2.1 (panel de confianza)~~ **✅ CERRADA — la Fase 2 completa (0093-0099, runs #112→#116) Y en master (tercera ventana H-4 · run #117).** La ruta S58 decidió la Ola 7 (producción visible) con el hallazgo S58 cerrado por el 0100.
2. **DV-008 (muestreo en línea con juez LLM)** — decisión de presupuesto del propietario (cada corrida consume MG-04); la pantalla de costos (2.3) es el instrumento para decidirlo.
3. **Runtime ejecutable de skills** — postergado por ADR-0023; reabrir cuando la frecuencia de olas lo justifique (>2 parches/semana sostenidos) o cuando un cambio de modelo exija re-evaluar el harness.
4. **El despliegue de la 7.2 (dónde corre el BFF de la junta)** — el paso 7.2 entrega el compose de producción; la DECISIÓN de dónde vive (host del club · VPS · nube) es del propietario.

---

# 8 · EL PLAN — PRÓXIMAS SESIONES (la Ola 7 · PRODUCCIÓN VISIBLE: la junta USA el panel)

La tesis de la era: la Fase 2 demostró que el gobierno SE VE; la Ola 7 hace que **se USE**. La cara visible del gobierno pasa de artefacto verificado a instrumento de dirección — y una plataforma de nivel producción no sirve su gobierno sin identidad en el borde. Dos pasos + un rider, cada uno con su `vanguardia:` (LEY 12).

| # | Sesión | Trabajo | Criterio de éxito | Estado |
|---|---|---|---|---|
| S59 | **Ola 7.1 — EL BFF DETRÁS DE AUTH (Q-PV-01)** | Charter: Depends(require_roles(admin,junta)) en los 3 endpoints del puente (patrón del corpus, BD-8: OWASP API8 + FastAPI por-endpoint) · suite deny-by-default · 29 GETs migrados · api.ts getAuthHeaders + 401/403 nombrados. El test rojo del hallazgo como primer acto | `vanguardia:` el panel que no se sirve sin identidad — el 401 del extraño como primer check del panel · pytest 1631→1651 · ratchets EXACTOS (vitest 539 · guardian 15087 · lint 1542) · MC 13/13 v9.50 · ADR-0029 · bump G50 | **EN EJECUCIÓN (esta sesión entrega el 0100)** |
| S60 | **Ola 7.2 — EL ARRANQUE DE LA JUNTA (Q-PV-02)** | El despliegue real: compose extendido (backend+frontend servidos, secrets por entorno — la ley de Ola 1), healthcheck, CORS de producción. BD-9 al inicio (deploy FastAPI+Vite, reverse proxy, secrets) | `vanguardia:` un gobierno de IA que arranca con un comando — `compose up` y la reunión mensual imprime un acta con raíz Merkle verificable offline · ADR-0030 · pytest 1651+N · MC 13/13 v9.51 | planificado |
| S61 | **Rider 7.3 — DV-009 (pins como 4º componente)** | SOLO si 7.1/7.2 cierran limpios y sobra sesión: los pins 5.2 viajan citados por veredicto_evals — como componente propio del bundle cierran la deuda ADR-0021 | bundle v3.1 con pins como componente · verificación offline extendida | candidato |

**La ruta de trabajo (mi recomendación como Chief Architect, en orden):**
1. **Entregar el 0100 (7.1 — la puerta)** — el hallazgo S58 cerrado de raíz con su suite; sin esto, cualquier despliegue serviría el gobierno del club sin identidad.
2. **7.2 (el arranque de la junta)** — el compose de producción; el print de actas (Fase 2.5) es el insumo de la reunión mensual. La decisión de DÓNDE vive el BFF es del propietario (§7.2.4).
3. **Rider 7.3 solo si la era cierra limpia** — la casa no abre frentes mientras debe una puerta.

**Después de la era (la cola heredada, en orden):** DV-007 cuando el gatillo dispare (la PRIMERA reunión real con acta impresa) · DV-008 cuando el propietario decida presupuesto con la pantalla de costos delante · documents.py (auth del router preexistente) como candidato a rider de la 7.2. Ninguna se adelanta: el uso real alimenta la prioridad.

**Regla de parada:** si un run sale ROJO y no se cierra en esa misma sesión, la sesión se dedica a cerrarlo — nada avanza sobre un pipeline rojo. **Y la regla de esta casa desde G45: la guía se hereda íntegra o no es esta guía (H-13).**

---

*Guía G50 · 2026-12-04 · Base: guía G49 ÍNTEGRA (H-13: heredada palabra por palabra — identidad §1, LEY 12 §2, sombreros §2.1, deuda §2.2, olas §4, mapa §5, hallazgos §6, flujo §7.1 — solo cabecera, deuda, registro y plan se actualizan) · Fase 2 CERRADA Y EN MASTER (runs #112→#117) · hallazgo S58 cerrado por el 0100 (Ola 7.1 · ADR-0029) · charter OLA 7 PRODUCCIÓN VISIBLE con BD-8 ejecutada y BD-9 definida · Fuentes: RUTA-TRAS-G49.md (decisión S58) · worklog S58/S59 · árbol real @ 9b0f3ea (tercera ventana H-4, run #117) · verificación viva del hallazgo contra el árbol (3/3 → 401 tras el parche) · OWASP API Security Top 10 (API8) · FastAPI docs (get-current-user)*