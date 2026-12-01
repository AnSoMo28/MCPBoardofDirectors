# ADR-0021 · El bundle v2: la familia de veredictos con recibos, bajo la misma raíz

**Estado:** Aceptado (Ola 6.4 · Q-EV-02 · charter §5.5 guía G45)
**Fecha:** 2026-12-01
**Contexto:** Ola 6 (IaC red team + evals) — el paso de CIERRE de la
era, tras el motor de evals del 6.3 (run #102, c6d64af).

## Contexto

El charter §5.5 paso 6.4 ordena tres cosas: el reporte de cierre de
las Olas 5-6 (¿qué quedó gobernado?, ¿qué quedó como deuda?), la
extensión del puerto de evidencia 4.4 para exportar manifest+RAI+
evals+red-team en el MISMO bundle (**DV-003 se evalúa aquí**), y el
bump final G46. El elemento único declarado por el charter: **el
bundle de evidencia de INTELIGENCIA** — un tercero verifica offline
no solo que el gobierno funciona, sino que cada agente/modelo/memoria
/eval está registrado, limitado y medido: la plataforma demuestra con
raíz Merkle que su inteligencia está gobernada **y puesta a prueba**
de punta a punta.

Fuentes (regla #1): **F15** (NIST AI RMF: Manage — el ciclo se cierra
con la evidencia gestionada, no prometida) · **F20** (gates CI: pass/
fail nombrado, nunca la media) · **F42** (GoT: el merge de ramas como
metáfora del cierre — el bundle es el merge de DOS líneas de evidencia,
la del gobierno 4.x y la de la inteligencia 5-6) · **F29** (receipts
de producción: la misma ley del ledger 4.1, ahora para la familia
completa) · **F34** (el filesystem-de-tools como registry operacional
— la flota se exporta desde el manifest VIVO, no desde una copia).

Búsqueda dirigida ejecutada al inicio de la sesión (regla de la guía
G45 §5.5): revisión de la práctica 2026 de evidence bundles para AI
assurance (attestation artifacts, EU AI Act Art. 9-15 technical
documentation): el patrón dominante sigue siendo el ZIP de PDFs con
narrativa; la línea de vanguardia es el artifact verificable con
hashes re-derivables. Este paso extiende esa línea con lo que ningún
bundle del mercado tiene: los VEREDICTOS de prueba (ataque y medición)
amarrados con recibos Merkle al MISMO ledger que audita al gobierno
humano.

## Decisión

**Extensión de `gobierno/puerto_evidencia.py`** (PUERTO_VERSION 1→2,
bump obligatorio) **+ `gobierno/verificar_bundle.py`** (CLI del
tercero, 2 checks nuevos) **+ suite 30** + ADR-0021 + reporte de
cierre + bump G46 (7 archivos):

1. **`FORMATO_BUNDLE_V2` — EL BUNDLE DE EVIDENCIA DE INTELIGENCIA
   (elemento único):** dos componentes nuevos bajo la MISMA raíz
   Merkle del bundle:
   - `familia_veredictos`: los TRES veredictos 6.x (`veredicto_red_team`
     · `veredicto_red_team_orquestado` · `veredicto_evals`) con su
     resumen ejecutivo (reconstruido de los detalles SELLADOS del
     evento — la fuente de verdad, no una promesa del emisor) y su
     RECIBO de inclusión Merkle cuando la época del evento está
     cerrada (doctrina 4.4 intacta: época abierta = recibo `null`, la
     cadena lineal ya sella el evento — se declara, no se inventa).
     El tercero verifica cada recibo con el MISMO folding RFC 6962 de
     `verificar_recibo.py` (O(log n) hashes) contra la raíz de época
     que vive DENTRO del ledger del mismo bundle.
   - `inteligencia`: el registro de la flota (manifest 5.1: 19 agentes
     · 207 tools · `sha256_manifest()` del canon VIVO) + el manifest
     RAI (5.4: 7 pilares × NIST AI RMF · `sha256_rai()` del canon
     vivo). Los sha se comparan contra lo que el árbol publica — el
     bundle no puede declarar una inteligencia que el árbol no tiene.

2. **Auto-detección honesta del formato:** `emitir()` sin parámetros.
   Sin veredictos 6.x → bundle v1 (el contrato 4.4 INTACTO byte a
   byte: la suite `test_puerto_evidencia.py` de la Ola 4.4 no cambia
   ni una línea). Con los TRES → v2. Con familia PARCIAL o REPETIDA →
   `EvidenciaError`: **la familia viaja entera o no viaja** — quien
   dice «gobernado · atacado · medido» exporta los tres o no exporta
   la familia. El formato describe lo que el ledger CONTIENE, no lo
   que el emisor promete.

3. **Fail-closed de VERIFICACIÓN (checks 7+8, módulo y CLI):** (7) el
   componente familia existe, trae los tres, y cada veredicto AMARRA
   al ledger del mismo bundle (acción + seq + hash recalculados desde
   el evento real) — un registro de familia que afirme veredictos que
   el ledger no contiene es historia parcial = bundle inválido; (8) el
   registro de inteligencia es el formato estructural declarado (flota
   con sha · RAI con 7 pilares y sha). La CLI standalone duplica las
   constantes a propósito (standalone) y el test de contrato amarra la
   duplicación — **DV-003 queda evaluado y RESUELTO POR DECISIÓN**: la
   duplicación permanece como el precio documentado de la portabilidad
   (un contrato compartido por código generado introduciría una
   dependencia de build en la máquina del tercero — exactamente lo que
   H-11 veta); el drift se blinda por test, no por build.

4. **La cadena que el tercero re-deriva offline queda COMPLETA:**
   `prompt_sha256 (RV-1) → llamada llm_calls → veredicto que aprobó el
   caso → caso golden (GenealogíaCaso 6.3) → métricas evals →
   veredicto_evals → familia → ledger del bundle → manifiesto → raíz
   Merkle`. El sistema puede demostrar con UN acta de 64 caracteres no
   solo que está gobernado, sino **registrado, atacado y medido**.

## Alternativas rechazadas

- **Exportar los tres veredictos como tres eventos sueltos del ledger
  (sin componente familia):** el ledger ya viaja entero — pero sin el
  registro de familia con recibos, el tercero debe RECONSTRUIR qué
  eventos son la familia y re-derivar los caminos Merkle a mano: la
  evidencia que exige trabajo del auditor no es evidencia, es tarea.
- **Bundle v3 separado del de gobierno:** dos artefactos = dos raíces
  = el merge F42 imposible; la familia se amarra AL MISMO ledger que
  audita al gobierno humano (LEY 12 — nadie abre un segundo libro).
- **Recibo obligatorio (rechazar época abierta):** rompería la
  doctrina 4.4 (época abierta = cadena íntegra + NOTA) y acoplaría la
  emisión de evidencia al tamaño de época — el sello llega cuando
  llega; la evidencia no espera.

## Consecuencias

- **La vanguardia del paso queda declarada:** en 2027-2030, cuando la
  assurance de sistemas de IA exija demostrar el estado de prueba de
  la inteligencia (no solo su existencia), este árbol ya lo sella por
  diseño: los tres veredictos de la familia viajan con recibos bajo la
  misma raíz que la constitución — «gobernado · atacado · medido ·
  exportable», los cuatro términos con recibo.
- **Cobertura v1:** PUERTO_VERSION=2 · familia completa con recibos
  (época cerrada) · flota 19/207 + RAI 7 pilares con sha del canon
  vivo · pytest 1538→1568 (+30) · superficie MCP 19/207/207 INTACTA ·
  v1 retrocompatible (las actas publicadas siguen calzando).
- **La era IaC queda cerrada en tierra con el bump G46** (masters
  v9.40): el reporte de cierre de las Olas 5-6 vive en los masters y
  este ADR es su acta técnica. Deuda explícita que queda: el muestreo
  EN LÍNEA del tráfico llm_calls con juez LLM pineado (registry MG-04)
  + context recall (declarada en 6.3) · la exportación del registry
  de pins 5.2 como cuarto componente del bundle (el registro de
  inteligencia ya amarra la flota y el RAI; los pins viajan hoy por el
  veredicto_evals que los cita) · DV-006 (arranque_guardianes)
  permanece decisión del propietario, sin cambiar.
