# ADR-0031 · Los pins bajo la raíz — el registry de modelos como componente del bundle (DV-009 cerrada) + el corpus documental tras identidad (rider DV-010)

- **Estado:** ACEPTADA (Ola 7.3 · rider de la era PRODUCCIÓN VISIBLE)
- **Fecha:** 2026-12-05
- **Fuentes internas:** ADR-0021 (bundle v2 — la deuda declarada) · ADR-0022 (bundle v3, el patrón de extensión) · ADR-0015 (el registry 5.2) · ADR-0029 (el patrón deny-by-default del borde, S58) · G51 §2.2 (DV-009/DV-010) · G51 §8 (S61 = «SOLO si 7.1/7.2 cierran limpios» — cerraron: runs #118/#119 VERDE)
- **Fuentes externas (verificación propia, no de memoria):** Docker Docs «Use Compose secrets» (el patrón de secreto por archivo que hace que el pin importe en producción) · MLflow Model Registry docs, sección aliases («load model versions by alias» — la primitiva regulatoria del pin inmutable) · RFC 6962 (Merkle, ya citado por ADR-0013) · OWASP API Security Top 10, API8:2023 (rider de documents.py)

## Contexto

La Ola 6.3 cerró el motor de evals con genealogía sellada y la 6.4 exportó la familia de veredictos bajo la raíz Merkle. Pero quedó una asimetría que ADR-0021 registró como deuda (DV-009): **el registro de pins de modelos 5.2 viajaba «citado por veredicto_evals»** — implícito en el corpus golden, nunca como componente. Un tercero que verificaba el bundle podía confirmar QUÉ se midió (las métricas), pero no CON QUÉ registro de modelos exacto: el sha del registry no viajaba amarrado a nada.

En paralelo, al diseñar este rider se halló un gap real de la CLI standalone: `verificar_bundle.py` — la puerta del tercero, stdlib pura — solo aceptaba formatos v1/v2. **Un bundle v3 (el formato de la Ola 6.5, el que la plataforma emite desde run #107) reventaba en la máquina del auditor con «manifiesto ilegible».** El blindaje anti-drift de DV-003 (la CLI duplica constantes a propósito) solo amarraba v1/v2: la extensión de la 6.5 extendió el módulo pero no la CLI. Y en la misma línea, el guardián `modelos` del acta de arranque medía el registry sin sellar su sha (`sha: None`): el acta atestiguaba «registry VERDE» sin el hash del canon que la hacía verificable.

El rider también recoge lo que G51 §2.2 dejó registrado al cerrar S58 (DV-010): `documents.py` — el router preexistente con `POST /api/documents/upload` y `GET /api/documents/supported` sin `Depends` de auth — era el último endpoint del árbol nacido antes de la ley del borde. El 0100 cerró los 3 endpoints del puente de gobierno; este router quedó registrado como «candidato a rider de la 7.2» y la 7.2 no lo tomó (su tesis era la topología). La 7.3 lo toma.

## La decisión (dos actos, un principio: la evidencia viaja entera o no viaja)

### 1 · El bundle v4 — `modelos` como cuarto componente de la inteligencia

El puerto de evidencia (PUERTO_VERSION 3→4) exporta el registry de pins 5.2 como componente `modelos` bajo la MISMA raíz Merkle, con amarrado estructural doble:

- **El evento sella el sha.** `registrar_veredicto_evals` ahora declara `registry_sha256` + `registry_version` del registry vivo (la marca de la era 7.3). El veredicto que dice «medido» dice con qué registro midió.
- **El componente reproduce ese sha y se auto-verifica.** El canon del componente ES `registry_a_json()` del módulo; la verificación re-deriva `sha256(canon{"version","modelos"})` y lo compara con el declarado, y el declarado con el del evento `veredicto_evals` del MISMO bundle — dos verificaciones, un solo hecho.
- **Auto-detección honesta (la doctrina de v2/v3).** El formato lo decide lo que el ledger CONTIENE: un veredicto_evals de la era 6.3 (sin la marca) produce v3 como siempre — la historia no se invalida, se extiende. Con la marca, v4.

### 2 · La CLI del tercero completa — v3 y v4 verificables offline

`verificar_bundle.py` acepta y verifica los cuatro formatos con dos checks nuevos: **(9) arranque** — el componente amarra al evento `arranque_guardianes` del ledger exportado (seq + acta_sha256 + los 6 guardianes, tolerando `sha: None` de los actas de la era 6.5 — historia viva) — y **(10) modelos** — el sha del registry re-derivado del canon del componente y amarrado al `registry_sha256` del evento `veredicto_evals`. El gap v3 (un bundle del formato actual reventando en la puerta del auditor) queda cerrado y blindado por test de contrato: la suite exige que la CLI declare TODOS los formatos del módulo.

### 3 · El guardián modelos sella su canon

`_guardian_modelos` del acta de arranque pasa de `sha: None` a `sha256_registry()` (+ `REGISTRY_VERSION` como version) — el mismo contrato que flota/constitución/skills ya cumplían: el acta atestigua el canon CON su hash. Los actas 6.5 con `sha: None` siguen verificando en la CLI (la historia no se invalida).

### 4 · El rider documents.py (DV-010 cerrada)

Ambos endpoints del router documental exigen `Depends(require_roles("admin", "junta"))` — la MISMA dependencia del panel de gobierno (ADR-0029), aplicada al último router preexistente sin auth. La subida del corpus documental del club (contratos, finanzas, RRHH — los documentos que alimentan el RAG) es cosa de la dirección: un socio autenticado lee el club, no escribe su corpus; un anónimo ni siquiera descubre que el endpoint existe. La suite deny-by-default replica la matriz del 0100 (401 sin credencial / 401 token basura / 403 socio-staff / 200 admin-junta) para GET y POST.

## Por qué componente y no cita (alternativas descartadas)

- **Cita extendida en el veredicto_evals (lo mínimo):** sellar el sha en el evento sin componente. Descartado: el tercero seguiría sin poder reconstruir el registro — la cita sin contenido es promesa, y la promesa es exactamente lo que el bundle nació para reemplazar. Además dejaba el sha sin canon que re-derivar (verificación unilateral).
- **Componente en bundle aparte («modelos.json» suelto):** rompía la raíz única — la cadena exportable es UNA (arranque → gobierno → familia → raíz); un archivo aparte con su propio hash no hereda la inmutabilidad de la raíz publicada.
- **v5 con renombre de componentes:** churn innecesario — `modelos` es una extensión estructural idéntica a `arranque` (v3): componente nuevo + check nuevo + marca de era. El patrón escala sin romper nada.

## Consecuencias

- **La cadena exportable queda completa de punta a punta:** arranque (con el sha del registry) → gobierno → familia (medida con el registry que VIAJA en el bundle) → raíz. El tercero que pregunta «¿con qué modelos medían?» tiene el registro completo en el mismo acta, amarrado por hash al veredicto y por la raíz al resto del gobierno.
- **La CLI standalone vuelve a ser la puerta completa:** v1/v2/v3/v4 verificables offline con stdlib pura — el gap v3 (hallado y cerrado por este rider) queda blindado por el test de contrato de formatos.
- **pytest 1688→1725 (+37):** suite del componente modelos (17: marca de era · auto-detección · canon vivo · tamper-evident ×3 · determinismo · sello · CLI ×4) + suite deny-by-default de documents (13: matriz completa GET/POST) + 7 tests extendidos en suites existentes (bump amarrado, arranque con sha).
- **Superficie MCP 19/207/207 INTACTA:** el endpoint /api/documents ya existía (no es tool MCP); la dependencia de auth no toca el manifest.
- **DV-009 CERRADA · DV-010 (remanente documents.py) CERRADA.** El registro de deuda queda con DV-003 (permanece por decisión), DV-004 (gatillo Fase 2.2+), DV-007 (primera reunión real), DV-008 (presupuesto del propietario), DV-011 (digests del despliegue físico) — ninguna ejecutable desde sandbox sin decisión o máquina del propietario.
- **Deuda nueva: NINGUNA.** Las dos piezas del rider cierran sus registros de origen sin abrir frentes: la era Ola 7 queda con su cola heredada intacta (despliegue físico · DV-007 · DV-008 · DV-011) y el registro de vanguardia sin deuda nueva.

## Elemento único (LEY 12)

**El bundle de evidencia que lleva su PROPIA cadena de suministro de inteligencia** — no solo «qué midimos y qué resistió» (v2/v3), sino CON QUÉ registro de modelos exacto se midió, amarrado por hash doble (evento↔componente) bajo la misma raíz Merkle verificable offline. En diez mil repos el model registry es una taberna de MLflow que nadie puede reconciliar con las métricas publicadas; aquí el veredicto de evals y el registro de pins viajan en el MISMO acta inmutable, y mutar cualquiera de los dos revienta la verificación del tercero.
