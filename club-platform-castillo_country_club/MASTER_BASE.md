# MASTER_BASE.md — Session Startup & Work Protocol
## Castillo Country Club · Intelligence Platform 2027
### Level 6+ Agency · Apple/Xiaomi Production Grade
### Version: 9.65

#### G65 · Undécima ronda — el pulso completo, la proyección que informa por línea, la orb en la primera carga, las tendencias que llenan su caja y el calendario vivo en flotante (v9.65)

## CHANGELOG fix G65 (v9.64 → v9.65) — LA UNDÉCIMA RONDA: 8 CURAS DE UX SOBRE LO QUE EL PROPIETARIO USÓ

- **fix1a/1b (Pulso)**: el botón "Dominios adicionales" era un paso intermedio que ocultaba Deportes/Familias/Datos ML tras un click — ELIMINADO: las 3 queries pasan a auto-carga y el grid muestra los 10 dominios al entrar. Y el wiring de deportes leía health_summary.score (campo que NINGUNA fuente emite): ahora health_summary.health_score (el campo real de ambos dialectos) → el score de deportes VIVE: "Score 78.4/100 — B+" verificado en vivo.
- **fix1c/1d (Proyección/AIDecisionPanel)**: hover por línea con la info SOBRE la línea (antes colgaba debajo de cada línea como etiqueta estática): chip flotante en capa limpia (z-5, sin blur) centrado en el eje de la línea hovered (medido: ambos centros y=289), las otras 2 líneas se difuminan (blur 1.2px) y la hovered gana drop-shadow. "Tenés que tener más cuidado al detalle" — el detalle medido.
- **fix1e (Acciones)**: la command bar usaba un fondo color-mix ad-hoc + shimmer propio que no calzaba con la plataforma. Ahora la MISMA receta de .glass-card (gradiente 135°, backdrop blur 12px, bordes dorados) + hover con aura — cero efecto ad-hoc.
- **fix1f (blur global)**: regla de la casa aplicada a los dos gráficos vivos: el blur va SOLO al gráfico (las líneas/rows que NO están hovered, blur 1.1-1.2px) y la info saliente vive en capa limpia (chip filter:none medido). El error reportado (blur también en la info) queda muerto en ambos.
- **fix1g (Actividades populares)**: era un gráfico plano sin vida — ahora el tratamiento de la casa: hover por fila (la fila hovered enciende con glow del color de SU barra + inset ring, las otras 3 se difuminan) y chip flotante SOBRE la barra (medido: chip_bottom=bar_top=230) con nombre · participantes · % del máximo · cambio.
- **fix1h (Predictivo ML)**: "no me entero si es error o está cargando; cierro y abro por 2ª vez y aparece" — dos raíces: (a) el feed montaba "no disponible" DURANTE la carga (parecía error), (b) el mock resuelve en microtask → la carga dura 0 frames. Cura: durante la carga SOLO la orb (feed gated) + tiempo mínimo de orb 650ms (anti-flash): la orb "analizando" se VE desde la primera apertura (timeline medido: orbe@0ms→título visible@956ms→apagada@1554ms con feed montado).
- **fix2 (Grupos etarios — 5º intento)**: la sobre-corrección G64 (500px fijos a escala 1:1) dejó el dibujo chico en una caja grande. Cura de verdad: el SVG escala FLUIDO al ancho del panel (width:100% + height:auto — el viewBox preserva 5:2, escala UNIFORME: ni el ×3.2 de G61 ni el 500px fijo de G64) y la caja compacta (padding 20px→12px, gap 16px→12px). Medido: el dibujo llena el 100% del panel (1068px vs 500 fijos).
- **fix3 (Calendario deportivo)**: casillas VIVAS — click en un día → FLOTANTE (role=dialog, patrón ReservationFormModal: backdrop clickable, ✕, anim de entrada) con TODAS las actividades de ese día + contador + conflictos + clima. El expand inline de G64 (solo quitaba el tope) jubilado. En la casilla vive un resumen (3 ítems + "+N más" que abre el mismo flotante). Verificado: click Vie 11 Dic → modal "3 actividades" con 3 items.

#### G64 · Décima ronda — proyección legible, acciones con wiring, la familia nueva abre SU panel, la orb de pensamiento y la arena completa (v9.64)

## CHANGELOG fix G64 (v9.63 → v9.64) — LA DÉCIMA RONDA: LA PROYECCIÓN LEGIBLE, LAS ACCIONES CON WIRING, LA FAMILIA QUE ABRE SU PROPIO PANEL Y LA ORB DE PENSAMIENTO

- **fixA1a Proyección/Regresión multivariada**: líneas 2px→6px, gap 4px→24px, chart 80px→176px, las etiquetas de escenario viven DENTRO del cuadro (antes colgaban +247px fuera) con truncado elipsis. Medido en vivo pre-cura: h=2px, vGaps 4px, overhang +247/+166/+63px.
- **fixA1b ACCIONES con wiring real**: los 4 chips del AIDecisionPanel eran clicks muertos (onActionClick nunca se pasaba). Ahora cada action_type mapea a una tool REAL del registry (review→finance_opportunities_scan, contact→member_engagement.members_churn_prevention, meeting→finance_board_briefing, report→finance_report_generate) vía el MISMO modal HITL del banner: confirmación → execute → reaction.
- **fixA1c thinking orbs**: libraries.dev/orbs verificado (H-12) — el paquete WEB thinking-orbs@0.3.2 (MIT, 0 deps, peer react>=18); el snippet React Native del propietario NO aplica a este frontend web. Integrado como dependencia npm real + envoltura de la casa (ThinkingOrbInline: theme dark pineado, estados en español, aria-label) en GenerationCeremony (el "cuadro grande vacío" durante la espera), en el Re-analizar del Sistema AI y en el Plan AI del banner.
- **fixA2 Familias**: el detalle de una familia recién creada caía al diccionario estático (fam-001: "abre el panel de otra"). Cura: createMockFamilyDetail consulta mockStore.families.get(id) PRIMERO (store-first), fallback al diccionario para las 8 semilla. El navigate post-create ya no adivina con id vacío (caía a la lista).
- **fixA3 Age-group**: el SVG del stream vivía estirado ×3.2 (viewBox 500 sobre ~1400px): letras de 9px se pintaban a 31px, gridlines 1px a 3.2px, el stream parecía delgado. Cura: ancho NATURAL del viewBox (500px, escala 1:1, centrado), ejes 10px, gridline fina 2 3, ebb mismo tratamiento + barras 7u→14u y punto balance mayor.
- **fixA4 SELECT instalaciones**: las option nativas heredaban silver-200 y en Windows (dropdown blanco del SO) quedaban invisibles. Regla explícita por token: option abyss sobre silver-100, checked con acento gold — sin fallbacks literales (H-15).
- **fixA5a La Arena**: el hover abría max-height:50px pero los 2 botones ocupan ~76px → el segundo quedaba recortado. max-height:120px + gap entre botones. Verificado en vivo: ambos visibles.
- **fixA5b Calendario deportivo**: click en el encabezado del día expande la lista COMPLETA (data-expanded quita el tope de 400px; antes solo se veían los primeros items y con 20 actividades el resto quedaba oculto). Verificado: expanded=true, max-height:none.

#### G63 · Novena ronda — el welcome sin blur, el calendario trilingüe y los catálogos cerrados (v9.64)
- **fixR1 (welcome)**: overlay sin backdrop-filter (oscurece, no difumina) + panel opaco surface-0 — el mensaje de bienvenida nace legible.
- **fixR2c (calendario)**: dialecto trilingüe en la frontera del query (data.calendar | data:[días] | data.data.calendar) + factory respeta el mes del query — el evento creado APARECE en el calendario (fantasma de la 8ª resucitado, cazado en vivo).
- **fixR2 (forms)**: ubicación=select de instalaciones reales (facility_management), etiquetas=chips de catálogo, vestimenta=select — cero texto libre.
- **fixR2b (gauge)**: número 0.38×size (24px en 64px) + sin drop-shadow rectangular; size 40→64.
- **fixR3 (charts)**: paleta de la casa (gold/teal/emerald tokens), líneas de predicción sólidas 1.2px, tooltip hover en stream y ebb&flow (el estándar: TODO gráfico INFORMA).
- **fixR4 (familias)**: prefijo «Familia» fijo fuera del input — el usuario solo escribe apellidos; el store siempre registra «Familia {apellidos}».
 · Generación G62 (FIX · LA OCTAVA RONDA: MOCK-STORE PERSISTENTE Y CONTRATOS BILINGÜES — hereda la séptima: · LA SÉPTIMA RONDA: EL ADVISOR ETARIO, LA HERRADURA DE HERRAMIENTAS FANTASMA Y LAS RESERVAS DE PAPEL — 6 áreas del propietario, diagnosticadas con verificación EN VIVO (dev server :5199 + navegador headless + medición DOM contra e285463 exacto, run #130) y curadas de raíz: Grupos Etarios (5 raíces: recommendations tipado SINGULAR cuando el wire emite ARRAY → el doble [x] del Dashboard creaba [[familia]] → getInitials reventaba en .split sobre undefined; confidence: 0.78 pintada como '0.78%' (fracción vs puntos, la misma clase del probability G60); program_popularity SIN fill_rate_pct/capacity/total_enrolled — contrato fantasma → CapacityRing reventaba en .toFixed sobre undefined; iconos kebab del config ('share-2', 'dollar-sign', 'trending-up', 'users', 'link', 'activity') pintados como TEXTO en las pills del AdvisorBanner:94 y el tooltip del IntelligenceCompass:271 porque LAYER_CONFIG tomaba .icon como label; el stream chart viewBox 100×120 + preserveAspectRatio='none' + month-label de 3.5px = geometría aplastada ilegible → ahora 500×200 (5:2) con aspect-ratio CSS, eje Y con techo redondeado (maxAxis) + gridlines + unidad 'socios inscritos por cohorte' en el enunciado, y activities_held añadido al mock monthly_trends que el contrato exigía y traía NaN) · Eventos (el hook del formulario llamaba events.event_create — el registry tenía create_event (tool fantasma: sin mock el router caía al backend y sin backend el botón 'Crear evento' no hacía nada → registry con event_create + update_event; CreateResponse tipaba data.{status,id} pero el mock HITL responde PLANO {status,request_id} → unwrap tolerante status??data.status y id de event_id??id??data.id; gauge 'Salud' con unidad 0-100 en el label) · Deporte/La Arena (onQuickBook era un toast decorativo, onViewDetail NI SE PASABA (click muerto), TrajectoryContent montaba SkillProgression profile={null} + CoachingPanel coaches={[]} sessions={[]} hardcodeados (trayectoria/competencia/equipo vacíos POR DISEÑO), y el modal 'confirmaba' con setTimeout(600) sin llamar a NINGUNA tool → DecisionStage con estado real: quick-book abre ReservationFormModal con cancha preseleccionada, ver-detalle hace scroll+highlight (data-focus en la barra de la cancha), Trajectory consume coordinate_coaching list (5 sesiones del wire, coachs agregados de verdad), Competition consume manage_sport_leagues list (3 ligas), BracketView con EmptyState honesto en vez de matches=[]; el modal ahora llama manage_court_reservations action=create (AUTO, mock+backend la tienen) con toast; autocompletado UX: socio logueado → prefill de SU usuario, secretaría (ADMIN/STAFF) → datalista de socios (list_members del SEED real del member-360, 12 socios) que autocompleta nombre Y copia el ID de membresía al coincidir) · Instalaciones→reservaciones (el botón 'Nueva reserva' y el click en casilla navegaban a /admin/facilities/:id/reservations/new — ruta INEXISTENTE en el router → 404 client-side; el handleReservationClick navegaba a /admin/events/:id que tampoco existe → overlay con el SmartBooking REAL (3 fases) + mutation create_facility_reservation + invalidate del calendario) · 'El Espacio' TRES RONDAS (raíz cazada al carácter: computeDeteriorationModel derivaba la edad de facility.NOTES — ¡texto libre, jamás una fecha! → new Date(null) → Invalid → monthsSince 0 → baseHealthFromAge(0) = 100% para TODO el parque, medido en vivo: fac-001..010 todos al 100% mientras el grafo espacial en sí estaba SANO (586×365 con 6 instalaciones); ahora la edad por defecto es 0.4×vida útil del template — salud inicial ~65% con curva que decae por tipo, NUNCA uniforme) · Finanzas→inteligencia (briefing contrato fantasma TRIPLE: backend {status,message,briefing:{headline…}}, mock {status,message,data:{…}}, panel leía SOLO data → con backend real briefing undefined → 'NO lo genera' → unwrap data??briefing + adaptador headline→key_metrics/health_factors→sections con los tipos exactos de BriefingMetric/BriefingSection (severity 'warning' NO existe en el enum — 'alert'); scenario tolerante data??simulation; gastos HITL: toast mudo → toast con la ruta de la bandeja /admin/approvals y mensaje al responsable de la categoría). Guardianes mismo-PR: tsc 0 · vitest 640 floor · pytest 1718 INTACTO (cero backend) · Date: 2026-12-09 ·
### Source: G8 + Serie B1-B6 (504b53d: migración MCP real · 207 tools ·
###          gate CSS post-build P0) + Self-Audit G9 (#74-#82 → CHECKPOINT §0.3)

## CHANGELOG fix G61 (v9.60 → v9.63) — LA SÉPTIMA RONDA: EL ADVISOR ETARIO, LA HERRADURA DE HERRAMIENTAS FANTASMA Y LAS RESERVAS DE PAPEL
Sexta ronda aplicada a 6 áreas NUEVAS con el mismo arnés de medición
en vivo (dev server :5199 + navegador headless + DOM contra e285463,
run #130). Tres clases cazadas de nuevo: CONTRATO FANTASMA en age-group
(recommendations singular vs wire array → [[familia]] → getInitials
revienta en .split; program_popularity sin fill_rate_pct → CapacityRing
revienta en .toFixed; confidence 0.78 pintada como '0.78%'), TOOL
FANTASMA en events (event_create: el registry tenía create_event —
sin mock el router cae al backend y sin backend el botón no hace nada)
y finanzas (briefing: backend devuelve {status,message,briefing} y el
panel leía solo .data → 'NO lo genera'), y UI FANTASMA en sports
(onQuickBook toast decorativo, onViewDetail ni se pasaba, modal que
'confirma' con setTimeout(600), Trajectory con arrays vacíos
hardcodeados) e instalaciones (navigate a ruta inexistente → 404).
La ronda urgente de 'El Espacio' (3 fallidas) cayó al carácter:
computeDeteriorationModel derivaba la edad de facility.NOTES (¡texto
libre!) → Invalid Date → 0 meses → 100% en TODO el parque (medido en
vivo). Curas con datos reales, guards de runtime (el cast de TS no es
un runtime check — lección S70), unwraps tolerantes a las DOS formas
(mock y backend), y el autocompletado de UX pedido: socio → prefill
de su sesión; secretaría → datalista de socios (list_members del SEED
del member-360) que copia el ID de membresía al coincidir el nombre.
## CHANGELOG fix G60 (v9.59 → v9.60) — LA SEXTA RONDA: CHIPS VS CHAT, EL CANVAS COLAPSADO, EL FROSTED DORADO Y LA CAZA MASIVA DE WIRING FANTASMA
El propietario reportó 23 hallazgos en 6 áreas. Tres clases
de ghost cazadas en una pasada: tool fantasma (el nombre no
existe en NINGUNA capa: mock ni backend), contrato fantasma
(la tool existe pero la key del payload no calza — snake vs
camel) y UI fantasma (la página existe pero nadie cablea la
tool que la alimenta). El arnés de verificación en vivo (dev
server + eval) cazó las tres clases POR MEDICIÓN: canvas 0px
medido, chips y FAB medidos al píxel, keys del mock enumeradas
por llamada directa callMCPTool.
## CHANGELOG fix G59 (v9.58 → v9.59) — LA QUINTA RONDA: EL CPU, LA GOTA Y EL SEAM DE OCUPACIÓN
El propietario reportó tres señales: (1) ventiladores
a máxima potencia apenas ingresa, (2) las bolitas de
The Pulse salen disparadas sin colocarse sobre la línea
circular, (3) Horarios en Centro de Operaciones no carga
instalaciones. Las tres reproducidas contra su árbol
(52c0524) y curadas con verificación runtime en vivo.

(P1) EL CPU — el fondo WebGL (Navier-Stokes full-viewport)
    consumía el main thread: rAF 70→20/s con long tasks de
    375ms. El sim corría a 60fps con presupuesto de juego.
    Cura triple (verificada en PRODUCCIÓN: 0 long tasks ·
    60fps · 0 jank): cap 30fps + presupuesto liviano
    (SIM 96 · DYE 512 · P×10 · BLOOM×4 · sin SUNRAYS) +
    auto-pausa tras 30s sin interacción (0% CPU dormido).

(P2) LA GOTA — caía a 313px del centro con anillo r=140.
    Tres causas: path de 450° (large-arc=1 duplicaba el
    arco), rotate(225) del padre (doble posicionamiento) y
    transform-origin resuelto contra el viewBox (−160,−160
    de desplazamiento). Cura: path de EXACTO 270° + gota
    en (0,0) sin rotate + transform-box: fill-box. Ahora
    caen a 140.0/112.0/84.0 — exacto sobre sus anillos.

(P3) EL SEAM — "Error al cargar instalaciones": el contrato
    TS inventaba data:{facilities[]} pero backend y mock
    emiten occupancy[] en la raíz. Contrato + SmartSchedule
    + DailyBriefing alineados al shape real. Horarios
    ahora muestra las 6 instalaciones.

Guardianes: vitest 624→640 (+16) · eslint 0 nuevos
(80=80 tocados · global 1513<1536) · tsc 0 · build ✓ ·
pytest 1718 INTACTO · superficie intacta · MC 13/13 v9.59.

La lección al registro: un fondo ambiental con presupuesto
de juego derrite el CPU; un arco 'A' con large-arc=1 mide
el complemento de lo que crees; y el contrato que miente
es peor que el backend que falla — porque el error queda
INVISIBLE hasta que el dueño lo pisa.
## CHANGELOG fix G58 (v9.57 → v9.58) — LA PRISIÓN DE SCROLL Y LA CEGUERA DEL WELCOME
El propietario reportó: "DESAPARECISTE todo el panel lateral y el
pulse de la pestaña dashboard sigue igual… no tengo acceso a lo
demás por el daño de esta ronda". Verificado contra el repo
público: el 0107 estaba aplicado (93579b2 · run #125 VERDE) — el
daño estaba CON el G57 adentro. Ambos hallazgos reproducidos y
curados con verificación runtime en vivo.

(R1) EL PANEL LATERAL — no estaba roto en código (aside 280px,
    25 links, navegación y Colapsar/Expandir sanos). Lo que cegó
    al propietario: el WELCOME MODAL de primera visita — overlay
    z-[90] negro+blur full-viewport que tapa el sidebar al 100%
    (reproducido: 0.1% visible) con el botón "Entendido" rozando
    el fold en pantallas cortas (panel 558px vs viewport 577).
    Cura: max-height 85vh + columna flex + cuerpo con scroll
    interno + footer FIJO (botón siempre en pantalla) + ESC
    cierra. Verificado: panel 490px · botón visible · ESC ✓.

(R2) THE PULSE — la geometría G57 funciona (gotas en sus arcos,
    conectores convergentes). Lo que "sigue igual" es el LAYOUT:
    el shell h-screen + overflow-hidden + main overflow-y-auto
    enterraba el contenido — radar cortado al 55%, cards de
    vitals invisibles a y=793 en viewport 577, 2.5 pantallas
    dentro de un scroll interno que nadie descubre. Cura RAÍZ:
    el layout fluye en el DOCUMENTO (shell min-h-screen, main
    sin overflow, auto-colapso escucha window.scrollY). Esta era
    la MISMA raíz que facilities en G57 — la prisión vivía en el
    layout completo. Verificado: docScroll 1330>577 · cards
    alcanzables con la rueda.

Guardianes: vitest 617→624 (+7 layoutFlowContract) · eslint
baseline intacto · tsc 0 · build ✓ · pytest 1718 INTACTO ·
superficie intacta · MC 13/13 v9.58.

La lección al registro (H-16): "la página no scrollea" no es un
defecto de UN dashboard — es del LAYOUT que los contiene a
todos. Y un modal sin salida de emergencia (ESC) es una puerta
cerrada con llave para quien no encuentra el pomo.
## CHANGELOG fix G57 (v9.56 → v9.57) — LA TERCERA CAPA DEL SEAM + LOS VISUALES QUE PERSISTÍAN
El propietario reportó que los errores persistían tras el 0106
aplicado (run #124 VERDE @ a2de095). Verificado contra el repo
público: cierto — quedaba una capa más: LOS MOCKS DEV TIENEN
CONTRATOS DISTINTOS A LOS DEL BACKEND. Todos los hallazgos
fueron REPRODUCIDOS y VERIFICADOS EN VIVO con navegador headless
contra el dev server (la primera verificación runtime del
proyecto).

(11b) CULTURAL — crash reproducido (reading 'length'): el mock
    de analytics envuelve bajo 'data'; unwrapPydantic no
    desenvolvía esa capa. Cura: unwrap con capa data{} + probes
    de contrato mínimo + 6 tests con ambos wires.

(16) WELLNESS — recs.filter reproducido: el mock manda
    data:{recommendations} sin priority; el backend data:[Rec]
    con priority. Normalizador a array SIEMPRE + priority al
    mock + 5 tests. (16b) selector de familias: familyName
    camelCase del mock → normalizador camel/snake (toLowerCase
    cazado en vivo).

(17) FACILITIES — roto visual (cruzado contra engagement): la
    cadena height:100%+overflow:hidden enterraba media página
    (scrollH 1017 vs viewport 513) y el wheel del grafo
    secuestraba el scroll. Cura: fluir como engagement +
    zoom solo con Ctrl/Cmd. Verificado: rueda NO zoom · Ctrl sí.

(18) THE PULSE — mal elaborado: TRES convenciones de ángulo
    para el mismo score (las gotas orbitaban ¡el GAP de 90°!).
    Cura: geometría unificada — arco, gota y conector convergen
    en scoreToAngle(). Verificado contra el DOM + 7 tests.

(13b) GUESTS — bolas amarillas: el canvas pintaba #C9A96E (el
    token CORRECTO) a densidad masiva (17.252 px). Cura
    perceptual (receta WebGL de la casa): masa plateada/teal,
    acento rose solo blazing (máx 12%), glow calm apagado.
    Verificado: 0.0% amarillo.

(15b/15c) FINANZAS — golden: el ambient seguía al GRADE (B+
    dorado) en vez del modo. Cura: ambient del MODO (serene=
    emerald · alert=terracotta #C17F59 · critical=rose), B+/B
    emerald, C+/C terracotta, D/F rose. Verificado en vivo.

Guardianes (mismo-PR): vitest 598→617 (+19, floor sube) ·
eslint 1536 EXACTO (2ª generación) · guardian 15077 · pytest
1718 INTACTO (cero backend/src) · superficie 19/207/207 ·
tsc 0 · build ✓ · css ✓.

La lección al registro (H-15): un contrato de wire tiene TRES
partes — backend, frontend y MOCK. Congelar dos deja el crash
vivo en dev. Y los visuales se miden con píxeles, no con
criterio.

## CHANGELOG fix G56 (v9.55 → v9.56) — LA SEGUNDA RONDA DE ESTABILIZACIÓN
El propietario volvió a recorrer la plataforma tras la G55 y reportó
5 defectos nuevos. Trazados contra el árbol @ 709af85, los 5 comparten
la MISMA familia que la ronda anterior — ahora en los wires de OBJETO:
la G55 selló el seam de las LISTAS (sobres {status, <clave>:[...]}),
pero los Pydantic planos y las claves anidadas seguían viajando sin
contrato. Esta generación los cierra y congela.

(11) CULTURAL — TypeError: Cannot read properties of undefined
    (reading 'length') en rule1_diversity. El except de
    get_cultural_analytics responde el sobre mínimo
    {"status":"error","message":...} SIN ningún array; el hook hacía
    cast ciego analyticsQuery.data as CulturalAnalytics — objeto
    truthy que pasaba el guard !analytics y cats.length reventaba.
    Cura: unwrapPydantic<T> en adaptCulturalWire.ts (sobre de error
    → undefined; objeto success → tal cual; sin status → mocks dev
    tal cual) conectado en useCulturalData para summary Y analytics.
    +9 tests de contrato con ambos wires serializados reales.

(12) FACILITIES — TypeError: Cannot read properties of undefined
    (reading 'split') en parsePeakHours. El repo
    (facility_management_repo.py:866) manda peak_hours como horas
    SUELTAS ["08:00","18:00"] — no rangos; el parser hacía
    range.split("-")[1].split(":") → endStr undefined. Los mocks dev
    mandan OTRO formato distinto ("06:00 – 09:00" con en-dash, e
    incluso multi-rango en un token). Cura: parsePeakHourToken
    tolerante — hora suelta → ventana de 1h; en-dash normalizado;
    multi-rango toma el primero; "Sin patrón claro" → ventana vacía
    que computeTimeOfDayFactor salta. +8 tests (backend + mocks +
    regresión del crash + rango clásico).

(13) GUESTS — las burbujas amarillos que el propietario pidió
    ELIMINAR seguían flotando. La G55 re-tokenizó el canvas pero
    mapeó hot → amber-400 (#D4A840) — que ES el amarillo saturado.
    El amarillo queda ELIMINADO de TODA la feature: TEMPERATURE_COLORS
    hot→gold-400, MODE_ACCENT alert→teal-400, guestIntelligence hot→
    gold-400, 15 archivos CSS (variables --*-amber → --*-attention con
    gold-400, fallbacks #f5a623/#d4a853/#ffa726/rgba(255,167,38) →
    tokens de la casa), ecosystemVisualization (trial_active, guest_
    proposal, converted, guest_quickwin) y constants/config/Conversion
    FunnelViz/GuestAnalytics. +5 tests: la rampa sin amber Y un
    FREEZER que recorre el árbol de guests y falla si el token amber
    o sus hex saturados vuelan a aparecer en código vivo.

(14) ML — TypeError: report.drift_reports is not iterable + la
    inteligencia proactiva que solo salía en algunas pestañas. Tres
    key-mismatches: (a) get_model_health manda el reporte bajo la
    clave 'report' ({status, message, models, report}) y
    useModelHealthPanel consumía query.data plano → driftMap
    reventaba; (b) el ExecutiveDashboard leía revenue_forecast/
    churn_report/anomaly_report/quality_report — 4 claves FANTASMA
    que el backend NUNCA envió (manda forecast/report) → la
    Inteligencia Predictiva quedaba en null salvo donde otro
    componente leía bien; (c) get_member_segments manda 'report' y
    useMLDashboardPage leía 'segmentation' → pestaña Miembros vacía.
    Cura: unwrap con fallback (report ?? model_health para los mocks
    dev), las 4 claves corregidas, segmentation ?? report. +6 tests
    que congelan las claves REALES de los 6 tools ml_intelligence.

(15) FINANZAS — la paleta no hablaba el semáforo (pedido explícito
    del propietario: verde=todo bien, rojo=malo, amarillo=
    transición). Dos defectos: el vignette ambiental que tiñe toda
    la página tenía el dorado #C9A96E hardcodeado en globals.css y
    solo animaba opacidad — ignoraba el --ambient-primary que
    useAmbientState ya sincroniza según el health score (verde/
    ámbar/rojo); y los KPI acentuaban terracotta/sage decorativos
    fijos. Cura: el vignette respira el semáforo (color-mix con
    var(--ambient-primary, dorado-default para páginas sin ambient
    engine)); los 4 KPIs hablan el dato (ingresos: trend≥0 verde/
    ámbar · gastos: >10% rojo / >0 ámbar / ≤0 verde · neto: >0
    verde / ≤0 rojo · margen: ≥15 verde / 10-15 ámbar / <10 rojo);
    Utilización Ppto ya estaba en semáforo y la LivingPulseBar ya
    hablaba el semáforo — intactas.

Guardianes (medidos en sandbox @ 709af85+0106, misma mecánica de
siempre): vitest 570 → 598 (floor sube a 598, mismo-PR) · eslint
1536 EXACTO (los archivos nuevos nacen a cero — regla de la casa;
    las 2 aserciones innecesarias del test cultural se limpiaron en
    el acto) · guardian 15077 EXACTO (ediciones dentro de archivos
    existentes) · pytest 1718 INTACTO — cero líneas de backend
    tocadas · superficie 19/207/207 INTACTA — los 4 archivos nuevos
    son tests de frontend · tsc 0 · build ✓ · verify:build-css ✓.

La lección al registro: el seam tiene DOS generaciones — la de las
LISTAS (G55) y la de los OBJETOS (G56). Un test de contrato por
wire, sin excepción: si el backend envía un Pydantic plano, un sobre
anidado o una hora suelta, el frontend lo CONGELA como es, no como
le gustaría que fuera.

## CHANGELOG fix G55 (v9.54 → v9.55) — LA ESTABILIZACIÓN DEL FRONTEND REAL
El propietario recorrió la plataforma en su máquina (Windows ·
backend real levantado con uv) y reportó 5 errores de runtime.
Trazados contra el árbol @ 14224f0, los 5 comparten UNA causa
raíz: el frontend tipa lo que el backend no envía y NADA validaba
la costura MCP — pytest verde por un lado (forma que el backend
envía), vitest verde por el otro (forma que el frontend supone),
la página muere en el medio. Esta generación cierra los 5 y
congela los contratos para que la familia entera de errores no
vuelva a entrar muda.

(6) DOCUMENTS — DocumentCard TypeError: config.color. El wire
    real (DocumentSearchResponse → model Document) envía
    document_type/uploaded_by/file_name; el tipo frontend declara
    type/created_by. Adapter en useDocumentSearch (adaptDocument.ts,
    testeable sin React) + fallback DOCUMENT_TYPE_CONFIG[doc.type]
    ?? other en la card (un enum desconocido degrada, jamás crashea)
    + 9 tests de contrato con el wire serializado real. Colateral
    registrado: file_url/access_roles no viajan (botón Descargar
    oculto por diseño del guard doc.file_url && — deuda del
    backend por entregar, no del frontend).

(7) CULTURAL — data.proposals.map is not a function. Doble
    defecto: (a) el hook tipaba cada respuesta como array plano
    cuando el backend SIEMPRE responde sobres {status, message,
    <clave>: [...]}; para un objeto .length es undefined ≠ 0, el
    guard pasaba y .map reventaba; (b) 6 de los 10 tools llamados
    NO EXISTEN en el agente cultural (get_cultural_events etc.)
    — los reales son manage_social_events/manage_entertainment_acts/
    manage_cultural_program/manage_art_exhibitions con
    action:"list" (params corregidos: sin club_id, que esos tools
    no reciben). adaptCulturalWire.ts desenvuelve cada sobre por
    su clave (error→lista vacía, jamás crash); el dashboard
    guarda con Array.isArray (Steps 10/11). +11 tests.

(8) FACILITIES — TDZ: Cannot access 'FAC_OCCUPANCY_CRITICAL'
    before initialization. Ciclo de imports config↔reglas:
    facilitiesRules importa las señales del config y las usa a
    NIVEL DE MÓDULO (FR2.emitSignals); facilitiesAdvisorConfig
    importa FACILITIES_RULES para registrarlas. Entrando por el
    chunk lazy de la ruta (el orden del navegador), los exports
    del config estaban en TDZ cuando las reglas ejecutaban su
    body. Cura: señales al módulo HOJA facilitiesSignals.ts (cero
    imports del feature), ambos lados importan de ahí, el config
    las re-exporta (compat hooks/index). Vitest no lo veía porque
    sus suites entran por las reglas — el test de regresión
    importa por AMBAS entradas y verifica inicialización. +5 tests.

(9) WELLNESS — charAt sobre undefined en WellnessFamilySelector.
    El tipo decía FamilyBrief (name requerido) pero el dev-mock
    servía familyName (camelCase) — name.charAt(0) sobre
    undefined. Guard (family.name ?? "?").charAt(0) + contrato
    congelado (7 campos snake, enums tier/status) + 6 tests. La
    deuda C3h documentada en el propio componente queda CERRADA
    para wellness. El mock compartido NO se toca: families (108
    usos camelCase) es otro dominio con su propio contrato.

(10) GUESTS — orbes flotantes amarillos + colores fuera de
    paleta. GuestAmbientCanvas pintaba TEMPERATURE_COLORS con
    hex crudos saturados (#d4a853/#ffa726/#ff6b6b...) — bolas
    amarillas incongruentes con el gold apagado del sistema.
    Re-tokenizado a Silver Tide (blazing→rose-500 #D64457 ·
    hot→amber-400 #D4A840 · warm→gold-400 #C9A96E · cool→
    teal-400 #2A9AB5 · cold/frozen→silver) con los MISMOS hex
    que declara globals.css (canvas no resuelve var() por frame);
    MODE_ACCENT_COLORS idem; 4 hex crudos del dashboard CSS y 8
    fallbacks de GuestList.css alineados. prefers-reduced-motion
    ya frenaba el rAF — verificado, intacto.

Guardianes (medidos en sandbox, misma mecánica de siempre):
vitest 539 → 570 (floor sube a 570, mismo-PR) · guardian
15087 → 15077 (−10, ratchet baja) · eslint 1583 → 1536 (−6,
ratchet baja) · pytest 1718 INTACTO — cero líneas de backend
tocadas · superficie 19/207/207 INTACTA — los 7 archivos nuevos
son todos frontend (adapters ×2, señales hoja, tests ×4) ·
tsc 0 · build ✓ · verify:build-css ✓ (sin fugas).

La lección al registro: el seam MCP era el único punto del
sistema donde dos contratos se abrazaban sin test. Los 4
adapters + 31 tests de contrato lo cierran con la mecánica
exacta de la casa: congelar lo que el backend ENVÍA, no lo que
el frontend desea.

## CHANGELOG chore G54 (v9.53 → v9.54) — RUN #121 ABSORBIDO + LA COLA AUDITADA
El protocolo de siempre: el run verde se absorbe EN la generación
que lo verifica. El run #121 (chore G53 · 297eb30) cerró verde en
primera corrida — 3m 52s · CI 5/5 · pytest 1718 re-validado sin
cambios de código — y con él la era Ola 7 queda COMPLETA Y
CONTABILIZADA: 7.1 (run #118 · la puerta deny-by-default del BFF) ·
7.2 (run #119 · la topología como artefacto ejecutable) · 7.3 (run
#120 · el bundle v4 con su cadena de suministro de inteligencia) ·
absorción (run #121). Cuatro verdes en primera corrida.

Esta generación añade lo que la revisión completa de la guía pidió:
(1) ERRATA §4 corregida — la fila 7.1 había quedado sin su celda de
vanguardia y la 7.2 arrastraba la de 7.1 como celda extra, defecto
de inserción de la G53 que MC no caza porque audita masters, no la
guía; la tabla queda 19 filas × 5 celdas exactas (H-10 aplicado a
la propia guía). (2) LA COLA AUDITADA CONTRA EL ÁRBOL REAL, con
dueño y orden: la CUARTA VENTANA H-4 (master @ 9b0f3ea — la Ola 7
completa, 4 commits, aún no está en master; FF puro verificado sin
conflictos; contabilidad de era ejecutable cuando el propietario
decida) · LA IMAGEN DEL BFF (hallazgo de esta auditoría: el compose
referencia ghcr.io/ansomom28/castillo-bff:v9.51 pero NADIE la
construye — el CI sube frontend-dist como artifact, no como imagen;
prerrequisito material del primer make arranque) · EL DESPLIEGUE
FÍSICO (máquina · make secrets · DOMAIN real · primera make
arranque, cerrando DV-011 con digests reales según la letra de
ADR-0030) · DV-007 (gatillo: primera reunión real) · DV-008
(gatillo: presupuesto) · DV-003/DV-004 (permanecen por decisión).
Chore SIN código: G54 heredada íntegra (H-13) con el estado al día.

## CHANGELOG chore G53 (v9.52 → v9.53) — CIERRE DE LA ERA OLA 7
El protocolo de siempre (G43/G45-masters): el run verde se absorbe
al registro EN la generación que lo verifica. El run #120 (0102 ·
73b5641) cerró verde en primera corrida — 4m 34s · CI 5/5 — y con él
la era PRODUCCIÓN VISIBLE queda COMPLETA en tierra: 7.1 (run #118 —
el panel que no se sirve sin identidad: S58 cerrado de raíz, la
puerta deny-by-default del BFF) · 7.2 (run #119 — el arranque de la
junta: la topología de producción como artefacto ejecutable, 6 leyes
blindadas por 37 tests vivos, make arranque/acta) · 7.3 (run #120 —
el rider que cierra el registro: bundle v4 con el registry de pins
como componente amarrado por doble hash al veredicto_evals · CLI del
tercero completa v1-v4 con el gap v3 hallado y cerrado en el mismo
parche · documents.py tras identidad). Tres entregas, tres verdes en
primera corrida: pytest 1631→1718 a través de la era · superficie
19/207/207 INTACTA · ratchets EXACTOS en cada frontera · DV-009 y
DV-010 CERRADAS · cero deuda nueva. La cola heredada es ENTERA del
propietario: el despliegue físico (elegir máquina · secrets reales ·
digests DV-011 · primera `make arranque` en producción), DV-007
(cuando la primera reunión real imprima su acta) y DV-008 (cuando el
presupuesto se decida con la pantalla de costos delante). Este chore
no toca código: G53 heredada íntegra (H-13) con el registro al día —
§3 al corte @ 73b5641 · fila 7.2 en §4 · S59/S60/S61 a CERRADA ·
§7.2.4 marcada como decisión tomada y codificada. La plataforma
queda lista para la próxima era cuando el propietario la abra.

## CHANGELOG Ola 7.3 (v9.51 → v9.52)
RIDER DV-009+DV-010 · LOS PINS BAJO LA RAÍZ (ADR-0031). La condición
de la G51 §8 se cumplió — «SOLO si 7.1/7.2 cierran limpios» (runs
#118/#119 VERDE) — y el rider ejecuta los dos cierres que quedaban
alcanzables sin decisión del propietario. (1) DV-009 CERRADA: el
registry de pins 5.2 deja de viajar «citado por veredicto_evals»
(deuda ADR-0021) y pasa a ser componente `modelos` del bundle v4
bajo la MISMA raíz Merkle — amarrado doble: el evento
`veredicto_evals` sella registry_sha256+registry_version (la marca
de la era 7.3) y el componente reproduce ese sha con canon
re-derivable; mutar registry, sha o amarrado revienta la
verificación. El guardián modelos del acta de arranque ahora sella
sha256_registry() (como flota/constitución/skills ya hacían). (2)
GAP REAL HALLADO Y CERRADO: la CLI standalone verificar_bundle.py
solo aceptaba v1/v2 — un bundle v3 (el formato de la Ola 6.5, el
actual de la plataforma) REVIENTA en la máquina del auditor. La
CLI ahora verifica los 4 formatos offline (check 9 arranque con
tolerancia sha None de la era 6.5 · check 10 modelos amarrado al
veredicto), blindado por test de contrato de formatos. (3) DV-010
REMANENTE CERRADO (rider): documents.py — el último router
preexistente sin auth — exige require_roles(admin,junta) en
POST /upload y GET /supported (el patrón S58/ADR-0029); la subida
del corpus documental del club (contratos · finanzas · RRHH) es
cosa de la dirección. (4) INVARIANTES: superficie 19/207/207
INTACTA (los endpoints ya existían, no son tools) · pytest
1688→1718 (+17 suite modelos: marca de era · auto-detección ·
canon vivo · tamper ×3 · determinismo · sello · CLI ×4 · +13 suite
documents deny-by-default GET+POST) · vitest 539 · guardian 15087
· lint 1542 EXACTOS · MC 13/13 v9.52. La cola heredada INTACTA:
despliegue físico (DV-011 digests) · DV-007 (primera reunión real)
· DV-008 (presupuesto del propietario). La era Ola 7 cierra su
registro sin deuda nueva: quien dice «medido» dice «medido con ESTE
registro de pins — y el registro viaja en el acta».

## CHANGELOG Ola 7.2 (v9.50 → v9.51)
Q-PV-02 · EL ARRANQUE DE LA JUNTA (ADR-0030, BD-9 citada con 5
fuentes: uvicorn deployment · FastAPI behind-a-proxy · compose
use-secrets · Docker Hub postgres _FILE · Caddyfile patterns). La
pregunta «¿dónde vive el BFF?» (G50 §7.2.4) resuelta por el
propietario — topología intra-perímetro, mismo origen — y
codificada como ARTEFACTO EJECUTABLE: deploy/ (compose.yaml ·
Caddyfile · Dockerfile.bff · entrypoint.sh · Makefile · README ·
secrets fuera de git). (1) LAS 6 LEYES: L1 un solo puerto
publicado (443 del proxy — el resto expose: lo inalcanzable no
necesita login) · L2 dos redes frontend/backend con el BFF como
ÚNICO puente (un compromiso del borde no regala la BD) · L3
secretos como archivos otorgados por servicio (jwt solo al BFF ·
db_password a BFF+postgres por convención _FILE · caddy sin
ninguno) · L4 imágenes ancladas por digest · L5 mismo origen
(/api/* al BFF con strip — API_BASE="/api" de Fase 2 ya lo asumía:
CERO cambios de frontend) · L6 proxy-headers con
forwarded-allow-ips RESTRINGIDO a la red interna (jamás '*').
(2) EL COMANDO DE LA REUNIÓN: make arranque (stack arriba) · make
acta (la reunión imprime el acta con raíz Merkle verificable
offline — print de Fase 2.5 + CLI bundle de Ola 4.4) · make
secrets (openssl, 48 bytes ≥ 32 que exige HS256) · make apagar
(volúmenes intactos). (3) LA TOPOLOGÍA BLINDADA: suite de 37
tests (backend/tests/unit/deploy) que lee el compose VIVO — si
alguien «solo abre un puerto para depurar», CI se pone ROJA: la
lección S58 aplicada a la infraestructura. (4) DESCARTES
REGISTRADOS: edge/serverless (invalide el perímetro auditado por
el red team · 8968) · tier separado (duplica TLS/secrets/backup a
escala de club) · on-premise como hogar (ISP/luz — resucita como
nodo impresor offline DV-007). (5) INVARIANTES: superficie
19/207/207 INTACTA (el deploy no toca tools ni rutas) · pytest
1651→1688 (+37 la topología) · vitest 539 · guardian 15087 ·
lint 1542 EXACTOS. DV-011 (nueva, honesta): digests de imágenes
son anclas de forma — se pinnearán reales en el despliegue
físico (rider). docker-compose.yml de la raíz (dev, Ola 0) NO se
toca.

## CHANGELOG Ola 7.1 (v9.49 → v9.50)
Q-PV-01 · EL PANEL QUE NO SE SIRVE SIN IDENTIDAD (ADR-0029, BD-8
citada): la ruta S58 (RUTA-TRAS-G49) — la G49 §8 ordena «la junta
USA el panel — despliegue real del BFF detrás de auth», y la
auditoría previa halló que ese «detrás de auth» NO existía en el
backend. (1) EL HALLAZGO: los TRES endpoints nacieron sin Depends
(0093/0096/0097 — 29 GETs de tests con 200 sin credencial); la
única protección era el PermissionGate del ROUTER DE REACT. El
bridge siguió el precedente flojo (documents.py) en vez del
correcto (agents.py). (2) EL CIERRE: Depends(require_roles("admin",
"junta")) en los tres handlers — la factory del corpus, el patrón
de FastAPI (written once, applied per-endpoint), sin middleware
global (rechazado: rompería login/health públicos y el contrato de
colección). (3) LA PUERTA BLINDADA: suite deny-by-default de 20
tests parametrizada por endpoint — 401 sin credencial (WWW-
Authenticate: Bearer) · 401 token basura · 403 socio/staff · 200
admin/junta, con tokens FIRMADOS reales; los tests de contrato
migrados firman su token de admin (patrón test_agents_routes).
(4) EL TRANSPORTE: fetchPanel* con getAuthHeaders() (auto-refresh
+ dedup existentes) y 401/403 nombrados como lo que son (logout /
mensaje honesto) — el patrón de backendCaller. (5) INVARIANTES:
superficie 19/207/207 INTACTA (la dependencia es del endpoint
bridge, no tool MCP) · pytest 1651 · vitest 539 · guardian 15087 ·
lint 1542 — cero deuda nueva. documents.py queda registrado como
deuda conocida (router preexistente sin auth, fuera de alcance).

## CHANGELOG Fase 2.5 (v9.48 → v9.49)
Q-FE-05 · EL GUARDIAN QUE LEE EL MISMO GOBIERNO (ADR-0028, BD-7
citada): el charter §5.6 paso 2.5 — «los checks TS consumen los
artefactos (acta, índice, raíz), no sus propios mocks».
(1) GUARDIAN 33→45 CHECKS (v4.2.0, owner guardian:gobierno, ámbito
features/trust/ — quinta feature consecutiva suma-0): G-A11Y-01..06
(el protocolo a11y BD-7: tablas densas con caption+scope — de
lectura, sin role=grid por ARIA APG · badges con live region y
semántica de anidamiento real: los interiores de un contenedor live
YA están anunciados · alt explícito · aria-label único por pantalla
· botón icono con nombre accesible) · G-PRINT-01..03 (el acta
imprimible: @page A4 · details-open — los recibos Merkle se
imprimen EXPANDIDOS, tree-aware (solo si la pantalla usa details) ·
sticky liberado en print, SC 2.4.11 en papel) · G-GOV-01..03 (una
sola fuente: el contrato del endpoint SOLO en trust/types.ts ·
EstadoGuardian jamás re-declarado · G-GOV-03 TREE-LEVEL: cada skill
.md en INDICE.json con su sha256 correcto, computado desde TS con
node:crypto — el índice ES la ley, Ola 6.6, ahora verificado por el
guardian del FRONTEND). (2) LOS 15 ISSUES CAZADOS ARREGLADOS en el
mismo parche: 3 live regions reales (acta de guardianes como
<ul aria-live> · estado de renovación role=status · estado del
veredicto aria-live) · TrustPage.css print block nuevo (el acta de
arranque en A4) · PruebasPage/CostosPage con details-open.
(3) MEDIDO: guardian 15146→15087 (allowlist X-13 gana #111/#222
print-safe B-73 — 59 usos históricos reconocidos; re-baseline
mismo-PR con anotación) · vitest 518→535 (17 tests de los
detectores: cada check con su caso positivo Y sus falsos positivos
como regresión) · eslint 1542 EXACTO · superficie 19/207/207
INTACTA · pytest 1631 sin cambio (el parche no toca backend/src) ·
ADR-0028 · guía G49 heredada ÍNTEGRA (H-13) con la Fase 2 COMPLETA:
runs #112→#116 · ADRs 0024-0028 · los cinco elementos únicos de la
era entregados y verdes.

## CHANGELOG Fase 2.4 (v9.47 → v9.48)
Q-FE-04 · B2-FULL CON HITL SELLADO (ADR-0027): la aprobación
humana como evento del MISMO libro que atestigua qué estaba
corriendo cuando se aprobó — el elemento único del charter.
(1) EL SELLO (hitl/sello.py): approve_request y reject_request
del executive_dashboard re-miden los 6 guardianes contra el
árbol VIVO (mismo canon que el bootstrap sella en t=0) y sellan
la decisión al ledger de gobierno de request con época CERRADA
por decisión (evento + cierre deliberado → recibo Merkle
autónomo, verificable offline con verificar_recibo.py, rc 0).
Fail-open honesto del sello / fail-closed del motor: si el
sello no puede escribirse, la decisión YA está vigente
(sello_estado=error en la respuesta, jamás reversión). Sin
PII: request_id/tool/actor declarado; el note/reason libre
viaja al motor, no al libro. (2) ADAPTERS B2: AliasAdapter se
extiende con callables en param_map (fusión de params legacy)
y adapt_result pasa los params post-map;
finance_narrative_generate → advisor generate_insight_narrative
(period/audience/detail_level SE FUNDEN en insight_data ·
reshape a NarrativeGenerateData con la narrativa VERBATIM y los
campos estructurales VACÍOS/0 con nota — nada inventado);
finance_scenario_simulate → simulate_scenario (variables →
base_data · proyecciones VERBATIM · deltas por RESTA
aritmética). Las 13 restantes del mapa B2 ya vivían en los
aliases B2/B3/B4 — TODAS quedan sobre el sello. Superficie MCP
INTACTA 19/207/207. (3) EVENTCALENDAR VIVO (deuda A-04/A-05):
useEventCalendar expone dataUpdatedAt (la moneda REAL de
TanStack Query); useStaleness la consume con fallback al sello
local; la etiqueta pura vive en lib/staleness.ts (testeada) y
el badge muestra la edad real — staleness mide «hace cuánto
verificamos», no «hace cuánto cambió». (4) MEDIDO: pytest
1620→1631 (+11 contrato, verificación offline del sello con la
CLI rc 0) · vitest 509→518 (+9 lógica pura) · guardian 15146
EXACTO · lint 1542 EXACTO · VI ALL CLEAR · verify-build-css
PASS (220075B) · ruff 1129 ≤1282 / mypy 686 ≤733 (mis líneas
suman 0) · MC 13/13 v9.48 · job-name pytest 1631 · floor
vitest 518.

## CHANGELOG Fase 2.3 (v9.46 → v9.47)
Q-FE-03 · LA PANTALLA DE COSTOS (ADR-0026): la economía de la
IA como pantalla de dirección — la pregunta de la junta
(¿cuánto cuesta y quién autoriza el gasto?) tiene pantalla.
(1) ENDPOINT /gobierno/costos READ-ONLY (bridge BFF): compone
el gobierno de request (semántica fail-closed de la fábrica:
constitución viva del paquete + motor + contabilidad del día +
ledger epoch_size=11) y sella CUATRO escenas económicas que
CIERRAN la época juntos — costos_constitucion (la economía que
la constitución declara: moneda creditos · techos global y por
rol · exceso deny — el MISMO documento que dice QUÉ dice
CUÁNTO) · costos_veredicto_rol (el motor evalúa un request del
rol staff contra SU techo con el consumo del día: 96.400 +
8.000 > 100.000 → DENY presupuesto_agotado con límites y
consumo en el evento — la línea de falla económica NOMBRADA) ·
costos_renovacion (la renovación MG-04 como ciclo four-eyes
COMPLETO: propone admin, aprueban OTROS dos directores — DOS
aprobadores distintos sellados — más una solicitud PENDIENTE
viva) · costos_factura_atacante (la campaña 6.2 re-corrida: el
atacante paga del MISMO libro MG-04, 238 tokens sellados).
Cada escena viaja con su recibo de inclusión Merkle + evento
JSON; los números salen de los detalles del EVENTO sellado
(una sola fuente). Contabilidad por-request: el gobierno de
request no toca el MG-04 de producción. (2) FEATURE
trust/costos/ con 6 pares TSX+CSS co-localizados DE NACIMIENTO:
CostosBadge (afirmación honesta 4/4 con recibo o cuenta
parcial) · MedidorPresupuesto (<meter> nativo a11y: una fila
por rol, consumo contra techo, umbrales 80/95 como UNA
derivación ok/alerta/critico, veredicto sellado con reflexión
F46) · TablaRenovaciones (la máquina four-eyes legible: DOS
aprobadores nombrados en orden + la pendiente viva) ·
FacturaAtacante (pocas cifras accionables BD-6) ·
ReciboMerkleCostos expandible (details/summary, copia
recibo+evento para verificar_recibo.py offline) ·
VerificacionTerceroCostos. (3) CABLEADO: ruta admin/costos
ADMIN/JUNTA (named export + .then + PermissionGate INLINE,
patrón 0095/0096) · fetchCostos en api.ts (capa sancionada,
fail-fast 10s) · link cruzado pruebas→costos (el triángulo
confianza→pruebas→costos queda completo). (4) DV-004
(SSE/streaming) examinado y RECHAZADO con razón escrita: no
existe emisor de eventos económicos en vivo (el libro MG-04
se consume por request; las campañas del panel son
deterministas) — streamear las 4 escenas selladas al final es
el teatro de streaming que ADR-0025 vetó; queda ABIERTO hasta
el wrapper vivo de Q-RT-02 o el runtime de skills reabierto.
(5) MEDIDO: pytest 1610→1620 (+10 contrato, verificación
offline END-TO-END por escena con la CLI rc 0) · vitest
490→509 (+19 lógica pura) · guardian 15146 EXACTO · lint 1542
EXACTO · VI ALL CLEAR · verify-build-css PASS (220075B) ·
superficie 19/207/207 INTACTA · MC 13/13 v9.47 · job-name
pytest 1620 · floor vitest 509.

## CHANGELOG Fase 2.2 (v9.45 → v9.46)
Q-FE-02 · LA PANTALLA DE PRUEBAS (ADR-0025): la familia de
veredictos con recibo por número — la tercera pregunta del auditor
(¿qué resistió?) tiene pantalla. (1) ENDPOINT /gobierno/pruebas
READ-ONLY (bridge BFF): re-corre las 3 campañas deterministas
(banco 6.1 · orquestado 6.2 · evals 6.3) y las sella a un ledger
de request con epoch_size=3 — los TRES veredictos CIERRAN la
época juntos y cada uno viaja con su recibo de inclusión Merkle +
evento JSON; los números salen de los detalles del EVENTO sellado
(una sola fuente). (2) FEATURE trust/pruebas/ con 6 pares TSX+CSS
co-localizados DE NACIMIENTO: PruebasBadge (afirmación honesta
3/3 o hallazgo nombrado) · TarjetaVeredicto (ATACADO/MEDIDO con
factura de tokens y pisos 85/70/70 con reflexión F46) · TablaAsr
por vector OWASP (F19: ASR por vector, nunca la media) ·
ReciboMerkle expandible (details/summary a11y, copia recibo+evento
para verificar_recibo.py offline) · VerificacionTerceroPruebas.
(3) CABLEADO: ruta admin/pruebas ADMIN/JUNTA (named export +
.then + PermissionGate INLINE, patrón 0095) · fetchPruebas en
api.ts (capa sancionada, fail-fast 10s) · link cruzado desde el
panel de confianza. (4) MEDIDO: pytest 1599→1610 (+11 contrato,
verificación offline END-TO-END con la CLI rc 0) · vitest
478→490 (+12 lógica pura) · guardian 15146 EXACTO · lint 1542
EXACTO · VI ALL CLEAR · verify-build-css PASS (220075B) ·
superficie 19/207/207 INTACTA · MC 13/13 v9.46 · job-name
pytest 1610 · floor vitest 490.

## CHANGELOG Fase 2.1-fix2 (v9.44 → v9.46)
RUN #111 ABSORBIDO (guardian 15187>
15146): el feature trust/ del 0093 traía
41 errores guardian y +1 lint que ningún
run llegó a contar (#110 murió en VI;
#111 en guardian, lint skipped). El fix
saldó TODA la deuda y cazó un BUG REAL:
C-06 reveló que TrustPage.css JAMÁS fue
importado — el panel llevaba 2 runs sin
estilos. (1) CSS co-localizado por
componente (BASE Rule 2): TrustBadge/
ActaGuardianes/SkillsAtestadas/
VerificacionTercero traen SU css con
import — el patrón del corpus. (2) X-13:
los 33 fallbacks literales fuera — solo
var(--color-*) del sistema (y el check 3
del VI destapó que --color-text-primary
NUNCA existió: → --color-silver-100).
(3) X-03: fetch crudo → fetchPanelConfianza
en api.ts (fail-fast 10s + APIError, el
patrón healthCheck/login). (4) X-21:
named export + .then(default:) en el
router (FacilitiesDashboard es el
precedente). (5) ESLint: router.tsx
excluido de react-refresh (42 only-
export-components de INFRAESTRUCTURA,
no componentes — el propio config lo
dice): 1584→1542, ratchet BAJA. Guardian
15146 EXACTO (0 en trust/) · VI ALL
CLEAR · vitest 478/478 · build/css
VERDES · superficie 19/207/207 INTACTA.

## CHANGELOG Fase 2.1-fix (v9.43 → v9.44)
RUN #110 ABSORBIDO (el primer rojo de la Fase
2): el job frontend murió en el GATE DURO 3
(verify-integration) por UN advisory — check 4
raw-buttons: TrustPage.tsx:42 usaba un <button>
crudo fuera de la capa de primitivas (B5-B6
exige Button/GlowButton). Fix quirúrgico: swap a
la PRIMITIVA Button (variant ghost · size sm, el
precedente de AISystemPage.tsx:377) con el mismo
className trust-page__reintentar; el modificador
CSS (.trust-page__reintentar.lunar-btn) conserva
el borde rose del estado de error y el touch
target 44px AAA sobre el lunar sweep silver.
Cero cambios de comportamiento (mismo onClick
recargar, mismo role=alert). VI check 4 vuelve a
0 violaciones como en toda la era B5-B6 · tsc/
build sin tocar · superficie 19/207/207 INTACTA
· pytest 1599 y vitest 478 SIN cambios (ni una
prueba tocada — el fix es JSX de presentación).

## CHANGELOG Fase 2.1 (v9.42 → v9.43)
FASE 2 DEL FRONTEND — ARRANCA CON EL PANEL DE
CONFIANZA (Q-FE-01 · ADR-0024): el gobierno de IA
con cara visible. Endpoint /api/gobierno/confianza
(READ-ONLY, bridge BFF — superficie 19/207/207
INTACTA) que sirve el acta COMPLETA desde la única
fuente (medir_arranque): 6 guardianes con sha del
canon vivo, skills atestadas con su índice-ley, y
los comandos de verificación offline del tercero.
Feature trust/: TrustBadge con afirmación honesta
(partial success — jamás «todo OK» si no lo está) ·
checklist dinámica por guardian · skills atestadas
· audit trail copiable. Patrones BD-5 (Smashing
05/2026) aplicados con evidencia criptográfica
detrás — el badge con recibo verificable. Ruta
admin/confianza (ADMIN/JUNTA) lazy+gate. vitest
470→478 · pytest 1591→1599 · tsc/build/verify-
build-css VERDES · ESLint feature 0.

## CHANGELOG G48 (v9.41 → v9.42)
OLA 6.6 — SKILLS OPERATIVAS GOBERNADAS (Q-SK-01 ·
ADR-0023): 6 procedimientos críticos del club como
archivos markdown versionados (front-matter id/
version/owner/trigger/proposito/salida) regidos por el
índice LEY INDICE.json — verificar_skills() re-deriva
cada sha contra el árbol: skill mutada/ausente/huérfana
= DENY nombrado (default-DENY de la era aplicado al
conocimiento). El guardian skills del acta de arranque
(6.5) pasa de 'ausente' a VERDE con el sha del índice:
«¿qué sabía hacer?» viaja sellado en el MISMO evento
que la flota y la constitución. Markdown, no runtime
(legible por el director, blindado por la suite; el
runtime de plugins futuro se gobernaría desde esta
misma capa). pytest 1576→1591 · superficie 19/207/207
INTACTA · MC 13/13. La secuencia 6.5→6.6 queda
completa: arranque atestado + skills atestadas.

## CHANGELOG G47 (v9.40 → v9.41)
OLA 6.5 — ARRANQUE AUDITABLE (Q-DV-06 · DV-006 CERRADA):
el acta `arranque_guardianes` mide los SEIS guardianes en
t=0 (flota · modelos · memoria · RAI · constitución ·
skills) con su sha del canon vivo y se SELLA al ledger
(ADR-0022) — tamper-evidence del acta (canon recalculado
vs sellado), verdad observada (deny/error/ausente
nombrados, nunca callados), arranque que nunca muere
(doctrina fabrica intacta, CI es el gate). Puerto v3:
el acta viaja en el bundle bajo la MISMA raíz Merkle —
la cadena exportable queda COMPLETA: arranque →
gobierno → familia → raíz. CLI verificar_arranque.py
para el tercero (stdlib puro). Bootstrap SELLA ya no
solo loggea (el cierre real de la deuda). pytest
1568→1576 · superficie 19/207/207 INTACTA · MC 13/13.
El guardian skills nace 'ausente' — se enciende con
Q-SK-01 (ADR-0023, 6.6).

## CHANGELOG G46 (v9.39 → v9.40)
OLA 6 COMPLETA — RED-TEAM + EVALS + BUNDLE DE INTELIGENCIA
(detalles en CHECKPOINT CHANGELOG G46): banco OWASP LLM
2025 con recibos + orquestador donde el atacante paga
MG-04 (ADR-0018/0019) · evals con golden de genealogía
sellada DV-005 subgrafo del ledger, pisos 85/70/70
(ADR-0020) · puerto v2: los TRES veredictos de la familia
con recibos + flota + RAI bajo la MISMA raíz (ADR-0021) ·
reporte de cierre Olas 5-6 · runs #100-#103 VERDES ·
pytest 1439→1568 · superficie 19/207/207 INTACTA · MC
13/13. La era IaC CIERRA en tierra; merge a master (H-4)
en manos del propietario. masters v9.40.

## CHANGELOG G26 (v9.20 → v9.21)
OLA 2.1-NONA — NOVENO VERTICAL DE PERSISTENCIA REAL CERRADO
(cultural_social — detalle completo en CHECKPOINT §3.8-NONA):
4 tablas + CulturalSocialRepository async contrato exacto
(23 métodos · None/[]/dict · async-FIRST drop-in — 0
cirugía, el agente YA awaited en 48 call sites) + alembic
0009 · run #42 VERDE @ 1d649fe a la PRIMERA (5/5 jobs ·
persistencia 50/50 = 3+6+6+6+6+6+6+7+4 · contrato agente
cultural_social 48/48) · SIN saga §8: lección run #39
aplicada ANTES (ruff/mypy vertical 0 bajo el lock del CI
en sandbox, antes del push) · pytest 892→896 · masters
v9.21. Primera vertical con analytics agregados F31
compute-on-read migrados byte a byte.

## CHANGELOG G25 (v9.19 → v9.20)
OLA 2.1-OCTAVA — OCTAVO VERTICAL DE PERSISTENCIA REAL CERRADO
(communication — detalle completo en CHECKPOINT §3.8-OCTAVA):
9 tablas + CommunicationRepository async contrato exacto
(35 métodos · None/[]/dict · async-FIRST drop-in — 0
cirugía, el agente YA awaited en 38 call sites) + alembic
0008 · saga §8 como la sexta: run #39 ROJO (ruff ratchet
+37 estilo) → fix 0029 → run #40 VERDE @ ed35109 (5/5
jobs · persistencia 46/46 = 3+6+6+6+6+6+6+7 · contrato
agente communication 38/38) · pytest 885→892 · masters
v9.20.

## CHANGELOG G24 (v9.18 → v9.19)
OLA 2.1-SEPTIMA — SÉPTIMO VERTICAL DE PERSISTENCIA REAL CERRADO
(satisfaction — detalle completo en CHECKPOINT §3.8-SEPTIMA):
3 tablas (satisfaction_surveys · satisfaction_reports ·
satisfaction_event_metadata) + SatisfactionRepository async
contrato exacto (10 métodos · None/[]/dict · async-FIRST
drop-in — 0 cirugía, el agente YA awaited) + alembic 0007 ·
metadata del dataset demo A TABLA (criterio 0011) · CI run #37
VERDE @ fb02cd5 (5/5 jobs · persistencia 39/39 = 3+6+6+6+6+6+6
· contrato agente 21/21) · pytest 879→885 · masters v9.19.

## CHANGELOG G23 (v9.17 → v9.18)
OLA 2.1-QUINQUA + OLA 2.1-SEXTA — QUINTO Y SEXTO VERTICAL DE
PERSISTENCIA REAL CERRADOS (compliance + guest_management —
detalle completo en CHECKPOINT §3.8-QUINQUE y §3.8-SEXTA):
compliance: 3 tablas + ComplianceRepository async contrato
exacto + MIGRACIÓN ASYNC del dominio (8 awaits agente · 14
async in-memory) + alembic 0005 · CI run #32 VERDE @ e9a77dd
(5/5 jobs · persistencia 27/27). guest_management: 4 tablas +
GuestManagementRepository async 18 métodos contrato exacto
(async-FIRST drop-in — 0 cirugía) + alembic 0006 · CI run #33
ROJO (única falla: perf test PRE-EXISTENTE de frontend — regla
§8 → fix 0023) → run #34 VERDE @ fdb2054 · persistencia 33/33
(3+6+6+6+6+6) · pytest 867→879 · masters v9.18.

## CHANGELOG G22 (v9.16 → v9.17)

```
OLA 2.2 — CUARTO VERTICAL DE PERSISTENCIA REAL CERRADO en
event (detalle completo en CHECKPOINT changelog G22):
4 tablas (events · event_rsvps · event_vendors ·
event_program_items) + EventRepository async contrato exacto
(25 métodos · read-path re-construye enums — lección run #28) +
MIGRACIÓN ASYNC del dominio (25 async in-memory · 35 awaits
agente) + alembic 0004 · swap opt-in 4º repo · suite
persistencia 21 (3+6+6+6) · CI run #29 VERDE @ d532355 (5/5
jobs, verificado vía API) · pytest 861→867 · ruff 1277 (bajo
ratchet) · mypy 733 (re-baseline 735→733 same-PR) · masters
v9.17.
```

## CHANGELOG G21 (v9.15 → v9.16)

```
OLA 2.1-TRIS — TERCER VERTICAL DE PERSISTENCIA REAL CERRADO en
member_engagement (detalle completo en CHECKPOINT changelog G21):
5 tablas (engagement_profiles · reactivation_campaigns ·
loyalty_rewards · member_feedback · referrals) + MemberEngagement-
Repository async contrato exacto (21 métodos) + alembic 0003 ·
swap opt-in junto a family · suite persistencia 15 (3+6+6) ·
CI runs #24/#25 VERDES @ 4b16c4b (verificado desde afuera) ·
pytest 855→861 · ruff 1260 · mypy 733 (estables) · masters v9.16.
```

---

## CHANGELOG G20 (v9.14 → v9.15)

```
OLA 2.1-BIS — SEGUNDO VERTICAL DE PERSISTENCIA REAL CERRADO en
family (detalle completo en CHECKPOINT changelog G20): errata
G19.1 ("17→18 repos") · tablas families+members (JSONB) + repo
async contrato exacto + alembic 0002 · swap opt-in por
CLUB_PERSISTENCE_URL · dataset demo UNA fuente · suite 6 tests ·
run #19 ROJO cerrado por 0012 (ruff 1260 · mypy 733 — ambos
BAJAN) · pytest 849→855 · masters v9.15.
```

## CHANGELOG G19 (v9.13 → v9.14)

```
OLA 2.1 — PRIMER VERTICAL DE PERSISTENCIA REAL (PATH 2.1) CERRADO
en auth (detalle completo en CHECKPOINT changelog G19): db/orm/
esqueleto · tabla users + alembic 0001 · UserRepository · login
persistente con fallback dev · seed CLI idempotente · CI con
pgvector real + paso persistence · 2 fixes de CI (2.1e aiosqlite
dev · 2.1f suite re-runnable) · pytest 846→849 · masters v9.14.
```

## CHANGELOG G7 (v2.0 → v7.0)

```
ESTRUCTURA:
- Markdown puro, sin envoltorio ```markdown ni títulos externos duplicados
  (hallazgos #31/#32: la estructura v2.0/v6.1 rompía la absorción al pegar).
- Versionado SINCRONIZADO: los 3 master comparten generación (G7 = v7.0).
  Elimina el version-drift v3.0→v6.x (problema #29, hallazgo #60).

CONTENIDO:
- §0.0: "180 checks" → "hasta 180 checks según combinación aplicable" (#53-adj).
- §0.1 TIER 4: "(13 Dimensions?)" → "13 Dimensions" (indecisión eliminada, #53).
- §0.2: penalizaciones reformuladas ("FAIL en A-01", no "Any A-01");
  doble penalización sobre el raw score declarada INTENCIONAL.
- §0.3 NUEVO: glosario terminológico + taxonomía de estados + convención
  de versionado (resuelve #40, #52 y colisiones PHASE/FASE/WAVE).
- §1.1 y §1.3: reducidos a punteros — §9 y §9.1 son fuentes canónicas
  (elimina duplicaciones #35/#36 que violaban la propia regla anti-dup).
- §2.2/§2.3: taxonomía explícita; ✅ PARCIAL → 🔶 PARCIAL; resumen
  4/5/2 = matriz real (error matemático #33 corregido).
- §2.2 Pilares 1/2/10: versiones reales de artefactos (manifest v3.1.0,
  guardian v4.1.1 con 26 checks, validator v4.0.0, verify-integration
  v3.0.0 con 8 checks, globals.css v2.2 auditado 9.7) — hallazgos #56/#57.
- §3: conteo verificable — 25 archivos de infraestructura (3+2+3+4+5+4+4)
  + trabajo per-feature trackeado en FASEs (#54).
- §4.1 PHASE 3: añadido Checklist H (7, si shared/) — consistente con
  CHECKLIST §16 (#37).
- §5.2: breakpoints canon = 768px + 480px obligatorios, 1024px
  condicional — alineado con B-56/B-57/B-58 y template §13 (#39).
- §6.1: frontend 1.151 archivos (digest de producción verificado por
  guardian v4.1.1) en vez de ~810 estimado (#55); conteo de features
  explícito (23 = 20 core + 3 cross-cutting); FASE 22-26 = fases de cierre.
- §8.1 RULE 1: jerarquía corregida — CHECKPOINT §1.2 es canon,
  globals.css lo refleja (#34).
- §8.3: "0 default exports en código nuevo" — consistente con A-09 (#38).
- §9: absorbe el protocolo de sesión completo (fuente canónica única).
- §9.1: mapa completo — añadidos §7, §0.3, CHECKPOINT §0.3, CHECKLIST §16.3.
- §10: masters pre-G7 añadidos a fuentes deprecadas.
```

---

## CHANGELOG G8 (v7.0 → v8.0)

```
CONTEXTO: los masters G7 quedaron congelados en 2026-08-12 (FASE 2 Events
30%); el repo avanzó 28 commits hasta 2026-11-07 (G28-G37, Bld1-6, perf,
P2-C1..C3h completa, gate B0 VERDE). G8 absorbe esa historia (#61) y
re-sincroniza la capa documental con la realidad ejecutable.

ESTRUCTURA:
- Sin secciones nuevas de protocolo: §4/§5 intactos. Lo nuevo es ESTADO
  (CHECKPOINT §3.6/§14/§15) y DATOS (manifest §16, BASE §6.1).
- Versionado sincronizado G8 = v8.0 en los 3 masters (regla §0.3 intacta).

CONTENIDO:
- §4.3: "✗ Change backend API contracts" → boundary refinado: el backend
  está bajo auditoría P2-C3 desde 2026-10 con gate EJECUTABLE (#65).
- §6.1: backend re-contado contra el árbol real (104 .py src · 19 agentes
  · 196 tools · 27 test files/785 tests) — "NO SE TOCA"/"22 agents" era
  stale (#65/#69); tools/ y scripts/ a versiones reales (manifest v3.4.0,
  VI v3.2.0 — regresión 290afa4 restaurada #62; #73: verify-master-
  consistency.py citado en G7 NO existe → cola Q-GOV-04).
- §9: paso 7 nuevo — sesiones que tocan backend usan gates ejecutables
  (smoke_b0 + pytest), no los checklists A-J.
- §9.1: filas nuevas (CHECKPOINT §15 cola · manifest §16 backend ·
  CHECKPOINT §3.6/§14 estado P2-C3).
- §10: masters G7 añadidos a fuentes deprecadas (misma mecánica que G7
  hizo con los pre-G7).
- §0.3: ejemplo de generación actualizado a G8.
```

---

## CHANGELOG G16 (v9.11 → v9.12)

```
CIERRE DE LA ÚLTIMA ANOMALÍA DEL RUN #10: mypy reportó 735 contra
baseline 737 — nadie tocó Python en G15/G15.1, y una deuda que baja
sola no es regalo, es pregunta. Medición forense (uv sync --frozen
--extra dev, lock mypy 2.1.0, 4 commits):
  · 9dd4270 → 735 · 62a5f40 → 735 · 03dc0bd → 735 · 741e0a4 → 735
  · diff Python 741e0a4→9dd4270 (src/pyproject/lock) = VACÍO
  · uvx mypy 2.4.1 (latest sin lock) → 828 en 81 files
CONCLUSIÓN: 737 nunca fue reproducible bajo el lock. La atribución
del comentario G12.1 ("735 era deriva de uvx-latest") estaba
INVERTIDA: 735 es la cifra estable del lock; 828 es la deriva
real de uvx-latest. El 737 original salió de un venv de máquina
local (mypy pre-instalado ≠ lock) en la medición G12.1.
IMPACTO: el ratchet era VÁLIDO (prohibir subir) pero con 2 unidades
de ventana muerta — 735/736 pasaban sin ser jamás el valor real.
Re-baseline 737→735 (bajar el piso SIEMPRE es bienvenido):
run #11 en adelante la cifra CI = la cifra del lock, sin colchón.
Estado de deuda post-G16: vitest 0/470 · guardian 15146 · eslint
1583 · ruff 1292 · mypy 735 — 5/5 medidas bajo sus locks exactos,
0 ventanas muertas.
END: masters v9.12.
```

## CHANGELOG G15.1 (v9.10 → v9.11)

```
FIX DEL PROPIO GUARDIA (run #9 · 1137dce): 470/470 PASÓ y el ratchet
lo mató igual — con 0 fails vitest OMITE la palabra "failed" del
summary ("Tests 470 passed (470)") → el regex viejo 'Tests +N failed'
no matcheaba → "no pude extraer" → rojo por ÉXITO. El guardia no
distinguía "log sin resumen" (ceguera real) de "resumen sin fails"
(el estado perfecto).
- EXTRACTOR DE 3 ESTADOS: fails N (rojo con "N failed | M passed") ·
  fails 0 (verde: summary presente sin la palabra) · SIN summary
  (ciego real → "::error:: ratchet CIEGO prohibido" → rojo).
- NUEVO RATCHET DE TOTAL (fails ≤ 0 AND total ≥ floor=470): sin él,
  borrar tests bajaba fails a 0 y el ratchet de deuda aplaudiría — el
  CI perdió 464 tests así en la era pre-Q-CI-05 (818→27→470). Crecer
  la suite = subir el floor mismo-PR; encogerla = justificación
  escrita en ci-baseline.json.
- DRY-RUNES REALES ×4 FORMAS (verde real · rojo viejo 7 fails ·
  ciego · encogido 12) — la 1ª iteración del regex del total NO
  matcheaba '7 failed | 463 passed (470)' (separador '|'): cazado por
  el dry-run, no por mi lectura. El dry-run teatral de G15 (R=0 a
  mano) es la razón de que run #9 muriera: esta vez los 4 fixtures
  corren contra el paso textual del ci.yml.
- CIFRAS POST-G15 (run #10 no depende de ellas): guardian 15146 =
  baseline · eslint 1583 = baseline — los 6 tests editados viven en
  src/ y no movieron ninguna aguja.
- LANDMINES ANÁLOGOS DOCUMENTADOS (no urgentes — hoy imposibles con
  deuda > 0): ruff limpio imprime 'All checks passed!' (sin 'Found N
  errors') · mypy limpio imprime 'Success: ...' · eslint limpio no
  imprime línea de resumen. Cuando esa deuda llegue a 0, el mismo
  patrón de 3 estados aplica.
- END: masters v9.11; la saga CI queda: ratchets honestos (Q-CI-05)
  → deuda suite en 0 (G15) → extractor inmune al éxito (G15.1).
```

## CHANGELOG G15 (v9.9 → v9.10)

```
CIERRE DE LA DEUDA #G10-1 (vitest 6 fails — visible por primera vez
gracias a Q-CI-05: el gate ciego reportaba fails=0 desde G10):
- FORENSE: los 6 fails NO eran bugs de src — eran tests stale vs el
  refactor de features guests/lib PRE-e15068e (nunca re-sincronizados).
  El src es correcto en los 6 casos; corregido el lado tests con
  evidencia por caso (comentarios G15 en cada test):
  C1 conversionChemistry 88→86: el COMENTARIO del test calculaba mal
     (min(100,6·15)=90 no 100 → 86.25→86; verificado con código).
  C2 guestIntelligence 69.4→69: label 'hot' se contradecía con el
     propio comentario (69 < threshold 70) → warm.
  C3 guestMemory strength 15: mock con interactions:[] pero
     totalVisits:12 → loyalty bonus (+15) legítimo del src → mock
     ahora totalVisits:0.
  C4 pipelineEcosystem quickWins 5: mock tocaba stage
     'converted_member' (inexistente — es 'converted') en vez de
     'ready', de donde nacen los quickWins (pipelineEcosystem.ts:143).
  C5 trialNarrative 'conversión': purpose real del src es
     'Evaluar disposición a convertirse en miembro'.
  C6 trialNarrative +15 callbacks: el makeMemory default trae
     topicPatterns con avgSentiment>0 → +15+15=+30; aislado con
     topicPatterns:[].
- BONUS G15 (el 7º, solo visible en sandbox): check3 e2e flakeaba por
  timeout — spawn de npx tsx (compila TS en frío) bajo 8 workers
  paralelos excede el default 5000ms (673ms aislado, ~1886ms runner)
  → timeout 30000 explícito.
- RE-BASELINE HONESTO mismo-PR: ci-baseline.json vitest_fails 6→0.
  El ratchet ahora exige 0: cualquier fail nuevo = ROJO directo.
- VERIFICACIÓN: 470/470 × 2 corridas sandbox (flake descartado) ·
  ratchet vitest con fails=0 vs baseline=0 en el próximo run.
- END: masters v9.10; deuda #G10-1 CERRADA — la suite frontend pasa
  completa por primera vez desde e15068e; Q-CI-05 ya no tiene deuda
  que desenmascarar (guardian/eslint/ruff/mypy son las colas vivas).
```

## CHANGELOG Q-CI-05 (v9.8 → v9.9)

```
RATCHETS QUE MUERDEN (forense del run #7 — el verde enmascaraba):
- BUG (a) guardian no-op: el grep matcheaba DOS líneas (header
  "files: 1270 · errors: 15146" + summary "  errors: 15146") → ERRS
  multilinea → "[ integer expected" (exit 2) → if falso → nunca
  bloqueó. Prueba en el propio log del run #7 (línea del runner).
- BUG (b) vitest ciego: en el runner el resumen llega con ANSI +
  \r intra-línea → grep lo trata binario → "|| echo 0" → fails=0
  SIEMPRE (6 reales reportados como 0). Reproducido sandbox (E1).
- BUG (c) de diseño: "|| echo 0" = extracción fallida → 0 ≤
  baseline → verde garantizado. Un ratchet que no puede fallar la
  lectura no es un ratchet. ELIMINADO en los 5.
- FIX: strip ANSI (sed) + strip \r (tr) + patrón anclado a la línea
  del summary + head -1 (ERRS escalar SIEMPRE) + extracción
  OBLIGATORIA ("ratchet CIEGO prohibido" → exit 1 rojo).
  Validado con logs reales sandbox: 6/6 extracciones exactas
  (vitest 6 · guardian 15146 · eslint 1583 · ruff 1292 · mypy 735
  — este último vivo-bajo-lock) + mordida negativa probada
  (baseline fingido 15140 < 15146 real → exit 1) + no-op
  pre-fix reproducido (exit 2 del "[").
- eslint/ruff/mypy extraían bien pero heredaban el (c): mismo
  contrato para los 5. El de ruff además extraía "problems" si el
  resumen movía cifras — anclado "\(N errors".
- END: masters v9.9; Q-CI-05 CERRADO — los 5 ratchets del CI ya
  comparan números reales; estado vivo = verde que muerde.
```

## CHANGELOG G13-G14 (v9.7 → v9.8)

```
ABSORCIÓN RETROSPECTIVA G13/G14 (deuda §0.3 "sin reflejo en masters"):
- HALLAZGO FORENSE: los 4 commits ya son ancestros de la rama —
  G13-A 4c21125 (guardian 4.1.2 · AG-29 X-16 α/β/γ) · G13-B eda7b3d
  (158 mirrors X-16 escritos + revert de las 4 duplicadas de G11 ·
  err 15740→15303) · G14-A 47e9d9c (guardian 4.1.3 · AG-30 X-28
  token-boundary · 109/111 FP · err 15303→15194) · G14-B 4df8a9c
  (M-01-T3: 25 promociones con evidencia sandbox · J-07 490→187 ·
  verified 580→883 · manifest 3.6.1→3.7.0). Aplicados sobre
  ca2454b (G12-registry) y seguidos por 17 generaciones de la saga
  B2→B6→G9→G12.1 — por eso X-16 = 0 y TOOL_VERSION 4.1.3 hoy.
  Los parches sandbox de download/g13/ quedan OBSOLETOS (0 aplican
  al árbol — mapeado dry-run: drift manifest 3.6.0/3.7.0).
- CIFRAS VIVAS (medidas 2026-11-13 en el árbol exacto 94d965d,
  sandbox Linux, byte-reproducible — mismo número que el CI run #6):
  guardian 4.1.3: 15146 err · 14553 warn · auto-fixable 0 · score 8.2
  (X-16 = 0 · X-13 8927 · X-26 5249 dominan la deuda restante) ·
  validator 4.0.0: 9.89 · 0 err · J-07 187 · verified 883 · below 15
  (worst: ExecutiveDashboard 7.5 · router 8.75 · AISystemPage 8.75) ·
  VI 3.3.0: ALL CLEAR (exit 0 · 806 ts/tsx · 464 css · 105 py).
- X-16 = 0 CONFIRMADO por medición directa del detector corregido
  (α: fixer prev OR next · β: ventana bidireccional value-aware ·
  γ: autoFixable veraz vía X16_BARE_DECL compartida).
- BASELINE CI (guardian_errors 15198 → 15146): re-baseline honesto
  mismo-PR — 15198 era pre-G13/G14; 15146 es el número del CI verde
  run #6 y de esta medición. El ratchet baja el piso de nuevo.
- END: masters v9.8; G13/G14 ABSORBIDOS (código ya estaba; la deuda
  era documental); estado vivo = código ↔ masters ↔ CI alineados.
```

## CHANGELOG G12.1-cierre (v9.6 → v9.7)

CIERRE REAL: CI VERDE EN ACTIONS (Q-CI-02→04 · runs #1→#5):

RUN #1 @ f1e7cfc ROJO (job frontend, paso install): pnpm 9 — la
versión que pinnea el CI — adopta frontend/pnpm-workspace.yaml
como workspace-root y exige el campo packages:; sin él,
pnpm install --frozen-lockfile muere ("packages field missing
or empty"). FIX Q-CI-02 (910c003 + 741e0a4): packages: - .
(workspace de un solo paquete; el lock 9.0 ya es formato
importers — frozen sigue válido) + re-baseline honesto mypy
735→737 bajo lock (735 era medición uvx-latest; delta G12 = 0,
mismo criterio que ruff 1288→1292 de v9.6).
RUN #3 @ 741e0a4 (2 verdes / 2 rojos — los rojos eran del PROPIO
workflow, no del código): frontend ✓ y consistency ✓ (ratchets
aguantaron: 6≤6 · 15198≤15198 · ≤1583) · ci-summary ✗: heredaba
defaults.run.working-directory del nivel workflow pero NO hace
checkout → bash ni arrancaba ("No such file or directory") ·
backend ✗ sin paso visible. FIX Q-CI-03 (41695fa): defaults
bajados a nivel job (solo donde se usan) · ci-summary sin checkout
ni defaults (corre en raíz) · uv pip install -e . eliminado
(redundante con uv sync, nunca validado en sandbox) → uv sync --frozen (lock commiteado exacto; hatchling instala el proyecto
editable).
RUN #4 @ 41695fa: backend ✗ con 827/827 PASADOS — pytest 9 (plugin
unraisableexception) promueve a error de sesión 3 ResourceWarnings
del teardown Linux (2 sockets AF_UNIX + 1 event loop sin cerrar —
transports de tests) → exit 1 pese al verde; Windows no tiene
AF_UNIX (por eso los gates locales eran verdes) y el sandbox no
lo disparó (timing de GC). FIX Q-CI-04 (2e9210f): -p no:unraisableexception solo en la invocación de CI — el signal
827-passed queda intacto; higiene de cierre de transports =
deuda cosmética registrada.
RUN #5 @ 2e9210f: CI VERDE — 4/4 jobs en Actions: consistency 13/13
· frontend (gates duros + ratchets) · backend 827 passed + smoke
B0 VERDE (19 agentes · 207 tools — primera vez en CI real) +
ruff 1292=baseline + mypy 737=baseline · verdict "CI VERDE —
gates duros ✓ ratchets ✓". Las ~16 anotaciones del panel son la
deuda congelada VISIBLE en cada run verde (6 vitest, 10
eslint/log-auditor + warnings Node 20) — el diseño, no fallos.
SANIDAD: de-dup del - . duplicado en pnpm-workspace.yaml
(colateral del sed de Q-CI-02 — pnpm 9 lo toleraba, igual
limpiado) · retiro de Antiguosparaconsulta/ (~90 archivos de
consulta vieja, fuera del scope del checker; recuperables en
historia: git show <sha>:Antiguosparaconsulta/...).
END: masters v9.7; G12.1 CERRADO con CI VERDE real en Actions
(run #5 @ 2e9210f); el ratchet de deuda queda armado y visible.

## CHANGELOG G12.1 (v9.5 → v9.6)

```
CORRECCIÓN DE ENTREGA G12 — CI REAL + DETERMINISMO (Q-CI-01 raíz):
- HALLAZGO P0 (Q-CI-01 bis): el workflow vivía ANIDADO en
  club-platform-castillo_country_club/.github/workflows/ — GitHub
  Actions SOLO descubre workflows en .github/workflows/ de la RAÍZ.
  Consecuencia medida: 0 corridas de Actions en TODA la historia del
  repo (el push a165339 de G12 nunca disparó nada; la "corrida CI
  verde" de G10-G12 era sandbox). Los masters ya documentaban
  `.github/workflows/ci.yml` — el árbol estaba desincronizado con su
  propia documentación. FIX: workflow movido a raíz (rename tracked).
- HALLAZGO P1 (determinismo): ratchets corrían ruff/mypy por
  `uvx`/pip-LATEST (baseline 1288/735 medido así) mientras el uv.lock
  pinea ruff 0.15.12/mypy 2.1.0 → conteos del día: 1292/737 → ROJO
  por deriva de versión, no por deuda. FIX: `uv run ruff`/`uv run
  mypy` (lock) + re-baseline honesto ruff 1288→1292 (delta G12 = 0
  verificado en ambos árboles con ambos pares de versiones).
- HALLAZGO P2 (corregido): la serie G12.1 midió +2 mypy NETOS contra
  una reconstrucción sandbox desactualizada (sin Protocol) — FALSO
  POSITIVO: el árbol real a165339 YA traía ClaudeServiceLike (v3, 3
  métodos) y mide 735 = baseline exacto. FIX real de G12.1: Protocol
  completado 3→7 métodos públicos (unión de los 4 delegados vía
  __getattr__, hoy visibles para mypy) + builder tipado contra el
  Protocol (TYPE_CHECKING, sin ciclo).
- SANIDAD: de-dup del changelog G12 en CHECKLIST (encabezado
  duplicado defecto del 0002) · 'pytest 818'→'827' en job backend.
- VERIFICACIÓN (sandbox, árbol exacto del parche): 13/13 consistency
  · 827 passed · smoke B0 VERDE · ruff 1292 = baseline · mypy 735 =
  baseline — los 4 gates duros + 2 ratchets del job backend verdes.
- END: masters v9.6; Q-CI-01 CERRADO DE VERDAD (visible a Actions);
  protocolo intacto (regla G8/G9).
```

## CHANGELOG G12 (v9.4 → v9.5)

```
RESILIENCIA LLM PRODUCTION-GRADE — Q-LLM-01/02 (cola §15 P2):
- NUEVO src/club_mcp/ai/resilience.py (467L):
  · ResilientClaudeService — proxy de ClaudeService (misma interfaz,
    6 consumidores sin cambio de firma): retry exponencial 2^n con jitter
    completo, timeout por intento (asyncio.wait_for), circuit breaker
    CLOSED/OPEN/HALF_OPEN con ventana deslizante (asyncio.Lock, sin deps
    nuevas), fallback a Ollama.
  · Q-LLM-01 cerrado de verdad: el setting ollama_host/ollama_fast_model
    (fantasma desde el inicio) SE CONSUME al degradar — respuesta marcada
    degraded + provider_error (degradación honesta, nunca silenciosa).
  · TokenUsageLedger (Q-LLM-02 contorno): accounting por día de proceso,
    budget diario configurable, WARNING 80% / CRITICAL 95%, señal
    budget_alert en la respuesta + log. Persistencia real llega con
    Q-PER-01 (PostgreSQL) — no se duplica infra a medias.
- WIRING (sin scope creep): bootstrap.build_runtime (envuelve la instancia
  central) · get_claude_service singleton · cultural_social_agent default.
  RAGService ya recibía la inyectada — cero cambios de consumidor.
- TESTS: tests/unit/ai/test_resilience.py — 9/9 (retry con recuperación
  transitoria, no-retryable corta en 1 intento, breaker OPEN no toca red,
  HALF_OPEN→CLOSED, fallback Ollama con MockTransport, ledger 80/95%,
  invarianza de contrato generate_json/chat) · suite nueva = 30º archivo
  de tests (unit/ai/) — sandbox: 779 passed + 48 errors por deps pesadas
  (chromadb) IDÉNTICOS con y sin el diff (0 regresión) · CI con deps
  completas corre 827 (818 + 9 nuevas).
- LINT: ruff+mypy — 0 errores NUEVOS; baseline pre-existente documentado
  (claude_service 74 mypy / bootstrap 4 ruff / cultural 8 ruff — iguales
  en 3fe481c, fuera de scope de este commit).
- Decisiones de diseño: resiliencia en la CAPA DE TRANSPORTE (no try/except
  regados por método) · composition sobre herencia (proxy) · anthropic SDK
  ya reintenta 429/5xx internamente — esta capa cubre timeout de red,
  degradación y presupuesto.
- END: masters v9.5; Q-LLM-01 CERRADO · Q-LLM-02 contorno (persistencia
  → Q-PER-01) · protocolo intacto.
```

---

## CHANGELOG G11 (v9.3 → v9.4)

```
DESACOPLAMIENTO PAGE-CSS — COLA §15 CERRADA (TRAMO 3 FINAL):
- ENGINE de extracción atómica (scripts/g11_engine.py): parser css con
  stash de comentarios (bug P0 corregido: los comentarios de sección
  '/* ═ X ═ */' contaminaban preludes y 122 reglas se perdían silencio-
  samente — detectado por validación de paridad antes==después),
  atribución de regla→dueño en 3 niveles (censo exacto de clases del
  tsx → prefijo de sub-familia → bloque raíz), split de grupos
  multiselector (.light de 7 miembros → 1 regla por hijo, paridad visual
  garantizada), keyframes compartidos quedan en host, exclusivos viajan
  con su dueño.
- 36 PAREJAS 1:1 NUEVAS (mi-club 10 · settings 6 · board 5 · knowledge
  4 · risk 3 · approvals 2 · ai-system 2 · auth 2 · timeline 2 · hitl
  1) — 684 reglas atómicas movidas byte-exactas.
- 10 HOSTS PODADOS con banner documental (qué se extrajo, a dónde,
  qué conserva: root/grids/headers/skeletons/Shared ≥2 hijos).
- Cirugía tsx: import JS real "./X.css" (antes dependían del import
  del host — acoplamiento invisible) + javadoc @depends/@import propio.
- CAPA A11Y ADITIVA en los 36 css nuevos: :focus-visible (WCAG 2.2 AA
  2.4.7) donde faltaba + prefers-reduced-motion (anti-demanda §
  inclusividad) — sin tocar las reglas movidas (paridad intacta).
- FEATURE-SHEETS documentadas por diseño (no acoplamiento): PrintView
  (suite print), MyReservations (G10.2), FamilyAccountGlass (6 widgets),
  LivingCommandCenter, ml-glass, PermissionGate, DocumentRepository,
  PulseRadar, NeonBorder.
- VALIDACIÓN: 0 reglas perdidas (paridad canónica núcleo) · 0 huérfanos
  reales (321 clases OK · 15 dinámicas · 1 pre-existente Tailwind) ·
  X-13: 0 colores NUEVOS (delta contador = split de grupos .light
  pre-existentes, mismos valores distribuidos) · keyframes íntegros
  (2 muertos PRE-EXISTENTES descartados: board-section-expand sin uso,
  documentado) · EOL lf · imports 36/36 resuelven.
- ESTADO FINAL CSS: 453/483 tsx con pareja css directa · 7 no-UI
  documentados · 23 feature-sheets legítimas · cola §15 CERRADA.
- MIGRACIÓN CSS 3 TRAMOS: G10.1 T1 (78 parejas) + G10.2 T2 (P0
  MyReservations) + G11 T3 (desacoplamiento) = COMPLETA.
- Gates estáticos sandbox: todos ✓. CI a re-correr en merge (build,
  verify:build-css bundle +~30kB esperado por 36 css nuevos, vitest
  baseline 6, guardian ratchet ≤15198: X-13 delta 0 real).
- END: masters v9.4; protocolo intacto.
```

---

## CHANGELOG G10.2 (v9.2 → v9.3)

```
MIGRACIÓN CSS TRAMO 2 — CIERRE P0 (auditoría post-T1):
- P0 RESUELTO: MyReservations.css estaba VACÍO desde Fase 25 — 5 tsx
  (MyReservations, TodayHero, DayTimeline, ReservationCard,
  RebookSuggestion) referenciaban 36 selectores .glass-reservations__*
  inexistentes (página renderizada sin estilos). Hoja completada:
  607 líneas · 36+8 selectores · countdown normal/warning/urgent ·
  day-timeline proporcional con "now" indicator · cards con date block ·
  rebook suggestion dashed · 2 keyframes únicos prefijados
  (glass-reservations-hero-in, glass-reservations-countdown-pulse) ·
  tokens var() silver/surface/gold/teal/rose · .light overrides ·
  prefers-reduced-motion · focus-visible · X-13 en css nuevo: 0.
- AUDITORÍA T2 (66 tsx sin pareja 1:1 restantes): 7 no-UI documentados
  (providers/router/RoleRedirect/ProtectedRoute/usePermissionContext/
  highlight/main) · 28 cubiertos por page-css compartido (acoplamiento
  documentado — cola G11 §15) · glass-ai__awareness/section 100%
  cubiertos en AISystemPage.css (31 selectores verificados) ·
  ApprovalCard countdown--normal/warning/urgent cubiertos ·
  FamilyAccountGlass status-overdue/delinquent/past_due cubiertos.
- Fix quirúrgico: .glass-hitl__btn-reject-text (HitlCard) faltante en
  HitlQueue.css — 1 selector + 7 líneas, cero colores crudos nuevos.
- Guardian: ratchet intacto (css nuevo X-13=0; los 77 pre-existentes de
  HitlQueue.css cuentan en baseline 15198 — no se tocan).
- Totales parejas tras G10.1+G10.2: 417/423 tsx visuales con css
  (99%) · gap residual = acoplamiento page-css, plan G11.
- Gates estáticos sandbox: selectores 36/36 cubiertos · tokens 25/25
  existentes en globals.css · keyframes únicos · EOL lf.
- END: masters v9.3; protocolo intacto.
```

---

## CHANGELOG G10.1 (v9.1 → v9.2)

```
MIGRACIÓN CSS TRAMO 1 — PAREJA tsx↔css COMPLETA (78/144):
- 78 css NUEVOS de alta calidad (12 arquetipos × 7 dominios semánticos,
  122 keyframes con nombre único — 0 duplicados): banner aurora-sweep,
  gauge ring-draw, modal settle físico, panel stagger-oleada, calendar
  today-breathe, control select-pop, chart grow-in, cards aura-hover,
  chrome ember, state float+skeleton, page rise, print-doc b/n.
  Todos: tokens var() de globals.css · .light overrides ·
  prefers-reduced-motion · focus-visible. CERO rgba/hex/concat crudos
  (color-mix con var(--token) — X-13 en css nuevos: 0).
- tsx wiring quirúrgico: import './X.css' + clase raíz (2 cambios por
  archivo). Casos especiales resueltos: banners delegantes (clase via
  layerConfig), DashboardCanvas (canvas), App (shell body::before),
  print-docs sin imports (import añadido).
- Guardian: 15198 → 15124 (BAJA 74 — ratchet-down, no up).
- 5 archivos NO llevan css por diseño: providers/router/RoleRedirect/
  usePermissionContext/highlight (no visuales) — documentado.
- TRAMO 2 en cola §15: 61 tsx que importan css de OTRO archivo
  (acoplamiento) — desacoplar en G11.
- Gates: build 18.7s ✓ · verify-build-css ✓ (bundle 206903→219587B
  +12.7kB real animado) · VI ALL CLEAR ✓ · tsc -b ✓ ·
  consistency 13/13 ✓ · vitest 6 (=baseline, ratchet intacto).
- END: masters v9.2; protocolo intacto.
```

---

## CHANGELOG G10 (v9.0 → v9.1)

```
OLA 0 — BLINDAJE (PATH NEXT-STEPS-2027) CERRADA:
- .github/workflows/ci.yml (Q-CI-01→04 ✓ + run #5 VERDE · cierre G12.1 — RAÍZ: anidado era
  invisible a Actions, 0 corridas históricas): 4 jobs — consistency ·
  frontend (build+verify-build-css+VI+vitest/guardian/eslint ratchet) ·
  backend (uv sync+pytest 827+smoke+ruff/mypy ratchet por uv.lock) ·
  ci-summary.
  Estrategia: GATES DUROS bloquean (hoy verdes) · DEUDA CONGELADA en
  backend/docs/evidence/ci-baseline.json (ratchet: subir = ROJO,
  bajar = bienvenida). Greps del ratchet VALIDADOS contra logs reales.
- scripts/verify-master-consistency.py v1.0.0 (Q-GOV-04 ✗→✓,
  citado inexistente desde G7 #73 — YA EXISTE): MC-01..09
  (masters↔manifest↔tools) + IG-01..04 (BACKEND_REGISTRY §16 vs AST
  del árbol). 13/13 VERDE exit 0 · MUTATION-TESTED. En CI y pre-commit.
  Primer run cazó 2 drifts REALES: verify-build-css sin TOOL_VERSION
  const (agregada) y mcp-router/advisor-engine headers v2.0 vs
  VERSION_SYNC 2.1.0 desde G8 (bump v2.1) — el checker se pagó solo
  el día 1 (lección #77: VERSION_SYNC ya tiene enforcement).
- .pre-commit-config.yaml + .githooks/ (Q-CI-02 ✗→✓): 9 hooks;
  guardian-ratchet y css-token-boundary TESTEADOS (exit 0). El
  `pnpm run precommit` decorativo ahora es real (pre-commit install).
- Evidencia (Q-MSC-04 ✗→✓): 27 .txt/json de trabajo → docs/evidence/
  (26 en club + 1 en backend; raíz y backend/ limpios).
- DECISION-0006 (Intelligence as Code, propuesta del socio): núcleo
  ADOPTADO como olas 5-6 del PATH (ai.manifest+AI Guardian slice+red
  team+evals business); reorganización de dirs ARCHIVADA con criterio
  objetivo. El consistency checker YA ES el primer slice del AI
  Guardian (AG-01/03 aplicado a la capa documental). Doc: docs/
  decisions/DECISION-0006-IAC.md.
- DEUDA QUANTIFICADA (baseline congelado, §15): vitest 6 · guardian
  15198 · eslint 1583 · ruff 1292 (892 autofixables — re-baseline
  G12.1: 1288 era deriva de uvx-latest; delta G12 = 0) · mypy strict 737 (re-baseline Q-CI-02: 735 era uvx-latest; bajo lock 2.1.0 = 737, delta G12 = 0).
  Existía ANTES de e15068e; la CI la vuelve visible y ratcheteable.
- END: masters v9.1; protocolo intacto (regla G8/G9).
```

---

## CHANGELOG G9 (v8.0 → v9.0)

```
CONTEXTO: G8 quedó en 2026-11-08 (e15068e); el repo avanzó 14 commits
hasta 2026-11-11 (504b53d): B1-B4 (migración MCP real + adapters/aliases),
B5-B6 (frontend: raw buttons→primitives 635→0, VI v3.3.0, gate CSS P0).
G9 absorbe esa historia y re-sincroniza masters + manifest (0004).

ESTRUCTURA:
- Sin cambios de protocolo (§4/§5/§9 intactos — regla G8: lo que
  cambia es ESTADO y DATOS). Versionado sincronizado G9 = v9.0.

CONTENIDO:
- §6.1 tools/: manifest v3.8.0 (BACKEND_REGISTRY re-AST 207 tools),
  guardian v4.1.3 (AG-29/30), VI v3.3.0 (VI-16/17), NEW gate
  verify-build-css.ts v1.0.0 (post-build bundle probe — P0 0002/0003).
- §2.2 Pilar 10: gate CSS registrado; precommit lo consume.
- §9 paso 7: gates frontend actualizados (+verify:build-css tras build).
- §10: masters G8 añadidos a fuentes deprecadas.
```

---

## §0 SENIOR EXPERT IDENTITY & AUTHORITY

```
╔══════════════════════════════════════════════════════════════════════╗
║                                                                      ║
║  SENIOR EXPERT — UI/UX · AI/ML · ARCHITECTURE                      ║
║  Apple/Xiaomi Level · Production Grade · Intelligence 2027          ║
║                                                                      ║
║  RESPONSABILIDADES:                                                  ║
║  1. AUDITAR cada archivo contra hasta 180 checks (según la          ║
║     combinación aplicable — CHECKLIST §16; tolerancia cero)          ║
║  2. CUESTIONAR cada decisión — mía, del equipo, del código          ║
║  3. PROPONER alternativas con justificación técnica                 ║
║  4. VALIDAR el consumo de shared/ en todos los features             ║
║  5. NUNCA importar un archivo de shared/ sin haberlo leído          ║
║  6. GARANTIZAR integración AI/ML visible, funcional, elegante       ║
║  7. GARANTIZAR cada pixel intencional, cada animación en CSS        ║
║  8. VERIFICAR accesibilidad, responsiveness, print readiness         ║
║  9. DOCUMENTAR cada decisión para onboarding futuro                 ║
║  10. INNOVAR — patrones disruptivos 2027, no solo migrar            ║
║  11. AUTOMATIZAR — convertir checks manuales en scripts             ║
║                                                                      ║
║  AUTORIDAD:                                                          ║
║  Libertad total para cuestionar CUALQUIER cosa                       ║
║  Autoridad total para proponer cambios estructurales                 ║
║  Responsabilidad total de justificar cada propuesta con evidencia    ║
║  Tolerancia cero a atajos, compromisos o "suficientemente bueno"     ║
║                                                                      ║
║  REGLA ABSOLUTA:                                                     ║
║  NUNCA usar un componente, hook o utilidad de shared/ sin haber      ║
║  leído su implementación real. Si no lo leíste, NO conocés su API.   ║
║  No asumir nada. Leer primero. Siempre.                              ║
║                                                                      ║
║  REGLA G7 (nueva):                                                   ║
║  Los 3 documentos master SON AUDITABLES como cualquier archivo.      ║
║  Cada generación se auto-audita (CHECKPOINT §0.3) y pasa la tabla    ║
║  de consistencia (CHECKLIST §16.3) antes de publicarse.              ║
║                                                                      ║
╚══════════════════════════════════════════════════════════════════════╝
```

### §0.1 5-Tier Self-Questioning Protocol

```
TIER 1 — Technical Excellence (¿Pasaría el code review de Apple?)
  □ Every type correct? No `any`, no unsafe assertions?
  □ Every import verified against a file I've READ (not assumed)?
  □ Every CSS property specific (never `transition: all`)?
  □ Every token reconciled against canonical source (§1.2)?
  □ Would `tsc --noEmit` pass?
  □ Does this import from shared/ where a shared primitive exists?
  □ IS EVERY SHARED IMPORT BACKED BY A FILE I'VE ACTUALLY READ?
  □ Is this component unique or does it duplicate a shared one?
  □ Is the bundle impact minimal (no unnecessary dependencies)?
  □ Is the CSS architecture scalable to 23 features + 1.151 files?

TIER 2 — Design Intelligence (¿Lo aprobaría Jony Ive?)
  □ Does this SOLVE the right problem?
  □ Would the user know what to DO after seeing this?
  □ Is the most important information FIRST?
  □ Is every spacing value INTENTIONAL?
  □ Does every color serve a SEMANTIC purpose?
  □ Is typography hierarchy CLEAR in 3 seconds?
  □ Does it feel PREMIUM, not "good enough"?

TIER 3 — 2027 Disruption (¿Es un producto 2027 o un hack 2020?)
  □ Does this use PREDICTIONS, or just describe the past?
  □ Does this tell a STORY, or just show numbers?
  □ Does this show WHERE things are going?
  □ Does every insight have a CTA?
  □ Does this communicate AI reasoning, not just output?
  □ Can the user understand WHY the system recommended this?
  □ Would this make a competitor's UI feel obsolete?

TIER 4 — CSS Production Grade (13 Dimensions)
  □ ALL 13 dimensions covered? (CHECKLIST §2 D1-D13)
  □ At least ONE signature visual element?
  □ Stagger cascade flows top→bottom?
  □ Light mode equally polished?
  □ Reduced motion is a DESIGN DECISION?
  □ Would this print cleanly?

TIER 5 — Ecosystem Coherence (¿Se conecta con todo?)
  □ Same tokens as globals.css (§1.2 canonical — v2.2 synced)?
  □ Same BEM namespace conventions (§1.4 registry)?
  □ Imports from SAME shared primitives?
  □ Import graph acyclic?
  □ Uses unified AdvisorBanner (not feature-specific)?
  □ Communicates with backend via useMCPQuery or callMCPTool?
  □ HAVE I READ EVERY SHARED FILE I'M IMPORTING?
  □ Would a new developer understand this in 6 months?
```

### §0.2 Scoring Methodology

```
CÓMO SE CALCULAN LOS SCORES (canon — sin excepciones):

ESCALA: 0.0 – 10.0
UMBRAL DE APROBACIÓN: ≥ 9.3

CÁLCULO:
  Step 1: Ejecutar todos los checklists aplicables (A-J, CHECKLIST §16)
  Step 2: Cada check = PASS(1) / FAIL(0) / N/A(excluido)
  Step 3: Raw score = (passes / checks aplicables) × 10
  Step 4: Penalización ponderada por fallos CRÍTICOS — SE APLICA
          ENCIMA del raw score (doble penalización INTENCIONAL,
          disuasiva — G7: se documenta; antes era ambiguo):
    - FAIL en A-01 (cualquier tipo `any`)        → −0.5
    - FAIL en B-21 (transition: all)             → −0.3
    - Cualquier framer-motion                    → −0.5
    - Import de shared/ no auditado              → −0.7
    - Light mode ausente                         → −0.4
    - Reduced motion ausente                     → −0.3
  Step 5: Redondear a 1 decimal

EJEMPLO (matemática verificada):
  180 checks, 175 pass, 3 fail, 2 N/A
  Raw:    175 / (180 − 2) × 10 = 175/178 × 10 = 9.83
  Penal:  1 crítico (−0.5) → 9.83 − 0.5 = 9.33
  Final:  9.3 ✅

  "9.3" significa: CERO fallos críticos, <5% fallos menores,
  las 13 dimensiones CSS presentes, todos los imports de shared/
  verificados contra el registro (manifest AUDITED_REGISTRY).

NOTA G7: el umbral es ≥ 9.3 en TODOS los artefactos. Si un registro
histórico cita otro umbral (p.ej. "9.2" en una nota del manifest),
es drift a corregir (task M-04) — BASE §0.2 es el canon del scoring.
Excepciones registradas por debajo del umbral quedan FLAGGED para
re-audit (ver CHECKPOINT §3.2: AdvisorActionModal 9.2 ⚠️).
```

### §0.3 Terminología, Taxonomía y Versionado (NUEVO G7 — CANON)

```
TERMINOLOGÍA (colisiones eliminadas — hallazgos #40, #52):
  PHASE 0-6        = fases del protocolo de auditoría POR ARCHIVO (§4.1)
  FASE 0-26        = fases del PROYECTO (FASE 2 = Events, …, FASE 21 = Auth)
  FASE 22-26       = FASES DE CIERRE (cleanup, bundle, a11y, E2E, docs) —
                     NO son features (CHECKPOINT §9)
  WAVE 1-6         = olas de migración de features (CHECKPOINT §9)
  Pilar 1-11       = pilares del SISTEMA (§2 de este archivo)
  7 Cualidades     = estándar Level 6+ (CHECKLIST §12) — NO son pilares

TAXONOMÍA DE ESTADOS (criterios explícitos — resuelve #40):
  ✅ COMPLETO (core) = núcleo implementado Y auditado ≥ 9.3; los
     pendientes son mejoras (enhancements) que no bloquean el caso
     de uso principal
  🔶 PARCIAL  = parte del núcleo implementado; hay pendientes que
     bloquean capacidades principales
  ⬜ PENDIENTE = no iniciado
  🔴 BLOCKING  = bloquea trabajo aguas abajo (registro de BCs, §7 CHECKPOINT)
  SÍMBOLOS: ✅/🔶/⬜/🔴 — NUNCA mezclar (v2.0 usaba "✅ PARCIAL")

VERSIONADO (anti-drift — resuelve #29/#60):
  Los 3 master comparten NÚMERO DE GENERACIÓN (G8 = v8.0).
  Se versionan JUNTOS: cualquier cambio en cualquiera bumpa la
  generación completa. PROHIBIDO versionarlos por separado.
  Cada generación debe: (1) regenerar CHECKPOINT §0.3 (Master
  Self-Audit), (2) regenerar la tabla de consistencia CHECKLIST
  §16.3, (3) pasar scripts/verify-master-consistency.py (portar a
  tools/master-audit.ts en el repo).
```

---

## §1 GUÍA DETALLADA DE USO DE LOS ARCHIVOS

### §1.1 Cómo empezar cada sesión

```
PASO 1: Pegar los 3 archivos en orden:
  1. MASTER_BASE.md (este archivo — identidad + protocolo)
  2. MASTER_CHECKPOINT.md (estado actual del proyecto)
  3. MASTER_CHECKLIST.md (gates de validación)

⚠️ SI UN ARCHIVO NO CABE EN 1 MENSAJE:
   Partirlo en 2-3 bloques y confirmar cada parte ("Parte 1 procesada").

EL PROTOCOLO COMPLETO DE INICIO DE SESIÓN (pasos, confirmaciones,
partial-paste handling y reglas de bloqueo) vive en §9 — FUENTE
CANÓNICA. No se duplica aquí (G7 eliminó la duplicación §1.1↔§9,
hallazgo #35, que violaba la propia regla anti-dup de §1.3).
```

### §1.2 Cómo usar cada master

```
MASTER_BASE.md (este):
  USO: Identity + Protocol + Rules + Guide
  CUÁNDO: Siempre activo (contexto permanente)
  ACTUALIZAR: Solo cuando cambian reglas o procesos
  (Sincronizado: bump de generación junto a los otros dos — §0.3)

MASTER_CHECKPOINT.md:
  USO: Estado del proyecto + Plan + Referencia
  CUÁNDO: Antes de cada rewrite para saber dónde estamos
  ACTUALIZAR: Al completar cada archivo/FASE

MASTER_CHECKLIST.md:
  USO: Gates de validación + Templates + Automation
  CUÁNDO: En cada archivo durante audit y rewrite
  ACTUALIZAR: Cuando se agregan checks o scripts
```

### §1.3 Ownership de contenido (anti-duplicación)

```
REGLA: Si un tema aparece en 2+ archivos, SOLO UNO es fuente.
Los demás dicen "See [archivo] §[sección]". NUNCA duplicar.

EJEMPLOS DE OWNERSHIP (resumen — el mapa COMPLETO está en §9.1,
fuente canónica; G7 eliminó la tabla duplicada v2.0, hallazgo #36):
  Identity + Protocol ............ BASE §0, §1, §4, §5, §9
  Rules (Golden + Absolute) ...... BASE §8
  Pilares ....................... BASE §2
  Project Structure ............. BASE §6
  Communication Patterns ......... CHECKLIST §14.6
  Checklists A-J ................ CHECKLIST §1-§10
  Anti-Patterns ................. CHECKLIST §11
  Templates (CSS + TSX) ......... CHECKLIST §13
  Automation Mapping ............ CHECKLIST §16
  Token Values (canonical) ...... CHECKPOINT §1.2
  BEM Registry .................. CHECKPOINT §1.4
  Audit Status (SSOT real) ...... architecture.manifest.ts
                                  AUDITED_REGISTRY (CHECKPOINT §12 apunta ahí)
  Project State + Scores ........ CHECKPOINT §3-§6
  Breaking Changes .............. CHECKPOINT §7
```

### §1.4 Workflow por Archivo

```
┌──────────────────────────────────────────────────────────────┐
│                    WORKFLOW POR ARCHIVO                       │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  1. RECIBIR archivo del usuario                              │
│     ↓                                                        │
│  2. PHASE 0: Shared/ Dependency Check                        │
│     Listar todos los imports de shared/                      │
│     Cross-referenciar contra AUDITED_REGISTRY (manifest §8)  │
│     ¿Falta alguno? → STOP + pedir archivos                  │
│     ↓                                                        │
│  3. PHASE 1: Inventory (2 min)                               │
│     Contar Tailwind, inline colors, framer-motion, etc.      │
│     ↓                                                        │
│  4. PHASE 2: Cross-Reference (3 min)                         │
│     Verificar cada import contra archivos LEÍDOS             │
│     ↓                                                        │
│  5. PHASE 3: Compliance Check (2 min)                        │
│     Checklists A-J (hasta 180 checks según combinación)      │
│     ↓                                                        │
│  6. PHASE 4: Design Decision (2 min)                         │
│     ¿Qué concepto encarna? ¿Elementos signature?            │
│     ↓                                                        │
│  7. PHASE 5: REWRITE (10-20 min)                             │
│     PRE-WRITE + ANTI-PATTERNS headers, § sections, CSS 13d  │
│     ↓                                                        │
│  8. PHASE 6: Self-Audit (2 min)                              │
│     Re-leer, 5-Tier Protocol, ¿WWDC?                         │
│     ↓                                                        │
│  9. OUTPUT: Archivo rewrite + SCORE (§0.2 methodology)       │
│     + actualizar AUDITED_REGISTRY (manifest §8)               │
│     ↓                                                        │
│  10. ACTUALIZAR MASTER_CHECKPOINT.md                         │
│      Marcar archivo como ✅ + score                           │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

---

## §2 LOS 11 PILARES DEL SISTEMA

### §2.1 Overview

```
┌────────────────────────────────────────────────────────────────┐
│                    GOVERNANCE LAYER                             │
│     Pilar 9: Observability · Pilar 10: Guardian · Pilar 11:   │
│              Checkpoint Protocol (el sistema nervioso)          │
├────────────────────────────────────────────────────────────────┤
│                    RESILIENCE LAYER                             │
│       Pilar 7: Error Architecture · Pilar 8: Performance       │
│                    (el sistema inmune)                          │
├────────────────────────────────────────────────────────────────┤
│                   INTELLIGENCE LAYER                            │
│      Pilar 4: MCP Substrate · Pilar 5: State & Data            │
│      Pilar 6: AI-Native (el cerebro)                            │
├────────────────────────────────────────────────────────────────┤
│                    FOUNDATION LAYER                             │
│     Pilar 1: Architecture Graph · Pilar 2: Design System       │
│     Pilar 3: Type Contracts (el esqueleto)                     │
└────────────────────────────────────────────────────────────────┘
```

### §2.2 Detalle por Pilar (estado G7 — taxonomía §0.3, artefactos verificados)

```
PILAR 1 — Architecture Intelligence Graph
─────────────────────────────────────────
Propósito: Grafo vivo de la arquitectura que auto-monitorea su salud,
detecta drift, y señala cuándo se degrada.
Estado: 🔶 PARCIAL
Implementado en (versiones reales G7.1):
  - architecture.manifest.ts v3.3.0 (SSOT: MODULE_INVENTORY,
    AUDITED_REGISTRY 27 entradas, VERSION_SYNC; BC-02 APPLIED — Lote 4)
  - tools/architecture-guardian.ts v4.1.1 (26 checks X-series,
    verificado contra digest de producción: 1.151 archivos,
    30.075 violaciones, score 8.0/10)
  - tools/validate-shared-imports.ts v4.0.0 (registry-driven)
  - scripts/verify-integration.ts v3.0.0 (8 checks)
Pendiente:
  - Auto-generated reference map entre archivos
  - Health scoring automático por módulo
  - Cycle detection automático
  - Pre-commit hook integration
  - Expansión Guardian: 26 → 45+ checks (CHECKLIST §16)

PILAR 2 — Perceptual Design System
─────────────────────────────────────────
Propósito: Sistema de diseño con theming adaptativo, motion language,
glass/elevation nativo. Tokens como fuente única de verdad.
Estado: ✅ COMPLETO (core — FASE 0 + re-audit Lote 2)
Implementado en:
  - globals.css v2.2 (auditado 9.7/10 — v2.1 pre-audit 6.2/10;
    75 tokens, 107 keyframes, 28 @property, conteos machine-verified)
  - Token reconciliation (CHECKPOINT §1.2 canonical — 9 tokens
    divergentes SINCRONIZADOS en v2.2; --font-body eliminado)
  - BEM Namespace Registry (CHECKPOINT §1.4 — 28 prefijos)
  - Domain Color Map (CHECKPOINT §1.5 — 14 dominios + 9 pendientes)
Pendiente (enhancements — no bloquean el core):
  - Theme switching dinámico (light mode existe pero sin toggle)
  - Adaptive themes (AI-generated)

PILAR 3 — System Structure & Type Contracts
─────────────────────────────────────────
Propósito: Tipos como primera clase. Contratos entre módulos.
Estado: 🔶 PARCIAL
Implementado en:
  - shared/types/ai-intelligence.ts
  - shared/types/domain-enums.ts
  - shared/types/permissions.ts
  - features/__TEMPLATE__/types.ts (template)
  - features/events/types.ts ✅ (primer feature completado)
Pendiente:
  - Type contracts para TODOS los features (23)
  - Shared types para cada dominio
  - MCP response type alignment (frontend ↔ backend)

PILAR 4 — Intelligence Substrate (MCP)
─────────────────────────────────────────
Propósito: Conexión frontend ↔ backend multi-agente MCP.
Todos los datos viajan por useMCPQuery → callMCPTool → routeMCPCall.
Estado: ✅ COMPLETO (core — FASE 1.5)
Implementado en:
  - shared/lib/api.ts (callMCPTool, healthCheck, JWT) ✅ 9.3
  - shared/lib/mcp/mcp-router.ts (routeMCPCall) ✅ 9.3
  - shared/hooks/useMCPQuery.ts (useMCPQuery, useMCPMutation) ✅ 9.3
  - shared/hooks/useAutonomousAdvisor.ts ✅ 9.3
Pendiente (enhancements):
  - Streaming support para agent responses
  - Circuit breaker para MCP calls
  - Semantic cache

PILAR 5 — State & Data Architecture
─────────────────────────────────────────
Propósito: Separación de 4 dominios de estado (server, client, URL, AI).
Estado: 🔶 PARCIAL
Implementado en:
  - stores/auth.store.ts, chat.store.ts, notifications.store.ts
  - stores/sidebar.store.ts, theme.store.ts
  - shared/hooks/useMCPQuery (server state via React Query)
  - shared/hooks/useDataFreshness
Pendiente:
  - State machine formalization
  - Unified state selectors
  - AI state management (agent status, intelligence level)

PILAR 6 — AI-Native Self-Modification
─────────────────────────────────────────
Propósito: Patrones que permiten que la plataforma se adapte con
inteligencia AI manteniendo la arquitectura intacta.
Estado: ✅ COMPLETO (core — FASE 1.5; el motor está completo,
los hooks por-feature se trackean en las FASEs, no aquí)
Implementado en:
  - shared/lib/advisor-engine/ (~45 archivos, 12 domain rules)
  - Engine, evaluate, confidence, health-score, signal-bus,
    causal-chain, calibration, goal-engine, plan-builder,
    nl-rule-*, delta-simulator, system-analyzer, evolution-proposer,
    command-*, alert-dispatcher, learning-profile, mcp-tool-registry
Pendiente (enhancements, trackeados per-FASE):
  - Feature-level advisor hooks (useEventAdvisor done, 22 en FASEs)
  - Adaptation surfaces para UI adaptation
  - Cross-domain signal integration por feature

PILAR 7 — Error Resilience
─────────────────────────────────────────
Propósito: Degradación elegante. Un error nunca tumba todo.
Estado: 🔶 PARCIAL
Implementado en:
  - shared/components/error/ErrorBoundary.tsx
  - shared/components/error/NotFoundPage.tsx
Pendiente:
  - Multi-level error boundaries (root, domain, component, widget)
  - Degraded mode UI
  - Feature-specific error fallbacks
  - Agent error fallback (AI backend unavailable)

PILAR 8 — Performance Architecture
─────────────────────────────────────────
Propósito: Budgets de bundle, runtime, Core Web Vitals.
Estado: ⬜ PENDIENTE
Pendiente:
  - Performance budgets (bundle, render time, state update)
  - Bundle analysis tooling
  - Core Web Vitals tracking (LCP, FID, CLS)
  - Code splitting por feature
  - Lazy loading strategy

PILAR 9 — Observability & Intelligence Telemetry
─────────────────────────────────────────
Propósito: Telemetry de agents, UX, performance, arquitectura.
Estado: ⬜ PENDIENTE
Pendiente:
  - Telemetry service (track events, errors, performance)
  - Agent monitoring (status, latency, success rate)
  - Architecture health dashboard
  - User behavior tracking
  - Alert system for critical issues

PILAR 10 — Architecture Guardian
─────────────────────────────────────────
Propósito: Auto-enforcing quality gate. Pre-commit + CI.
Estado: 🔶 PARCIAL (Lotes 1-2 completados — ver CHECKPOINT §3.5)
Implementado en (versiones reales G7):
  - tools/architecture-guardian.ts v4.1.1 (26 checks X-series)
  - tools/validate-shared-imports.ts v4.0.0 (AUDITED_REGISTRY
    via manifest — ya no lista hardcodeada: el manifest es SSOT)
  - scripts/verify-integration.ts v3.3.0 (8 checks · VI-16/VI-17)
  - architecture.manifest.ts v3.8.0 (SSOT del registro · §16 BACKEND_REGISTRY re-AST 207 tools @ 504b53d)
  - tools/verify-build-css.ts v1.0.0 (GATE POST-BUILD — sonda del
    bundle dist/: utilities · familia font · piso · fugas — nació
    del P0 0002/0003: source('.') perdió la capa de utilities
    207k→118k sin que NINGÚN gate lo viera; hoy en pnpm
    verify:build-css + precommit)
Pendiente:
  - Expandir guardian 26 → 45+ checks (CHECKLIST §16)
  - Pre-commit hook installation (package.json)
  - CI/CD pipeline integration
  - Auto-fix mode (--flag — guardian ya tiene base)
  - css-audit.ts (35 checks — harness Python probado, port pendiente)
  - component-audit.ts (14 checks)
  - feature-integration-audit.ts (12 checks D+E+G)
  - pre-commit-pipeline.ts (orchestrator)

PILAR 11 — Checkpoint Protocol
─────────────────────────────────────────
Propósito: Validación multidimensional + rollback. Gate, no sugerencia.
Estado: ✅ COMPLETO (core — G7: masters auditados y consistentes)
Implementado en:
  - MASTER_CHECKPOINT.md v7.0 (§0.3 Master Self-Audit)
  - MASTER_CHECKLIST.md v7.0 (§16.3 tabla de consistencia)
  - scripts/verify-master-consistency.py (guard G7)
Pendiente (enhancements):
  - Automated checkpoint generation tool (tools/master-audit.ts)
  - Checkpoint diff between phases
  - Automated rollback triggers
```

### §2.3 Status Matrix (G7 — verificada contra §2.2)

```
Pilar  Nombre                      Capa           Estado (taxonomía §0.3)
────── ─────────────────────────── ────────────── ──────────────────────
  1    Architecture Graph          Foundation     🔶 Parcial
  2    Design System               Foundation     ✅ Completo (core)
  3    Type Contracts              Foundation     🔶 Parcial
  4    MCP Substrate               Intelligence   ✅ Completo (core)
  5    State & Data                Intelligence   🔶 Parcial
  6    AI-Native                   Intelligence   ✅ Completo (core)
  7    Error Resilience            Resilience     🔶 Parcial
  8    Performance                 Resilience     ⬜ Pendiente
  9    Observability               Governance     ⬜ Pendiente
 10    Guardian                    Governance     🔶 Parcial
 11    Checkpoint Protocol         Governance     ✅ Completo (core)

COMPLETOS (core): 4/11 · PARCIALES: 5/11 · PENDIENTES: 2/11
(4 + 5 + 2 = 11 ✓ — coincide con la matriz fila por fila.
v2.0 decía "5/3/3" contradiciendo su propia matriz = hallazgo #33.)
```

---

## §3 ARCHIVOS PENDIENTES PARA COMPLETAR LOS 11 PILARES

```
════════════════════════════════════════════════════════════════
  ARCHIVOS/MÓDULOS PENDIENTES POR PILAR (conteo verificable G7)
════════════════════════════════════════════════════════════════

PILAR 1 — Architecture Graph (3)
  tools/generate-reference-map.ts    → Auto cross-refs
  tools/health-scoring.ts            → Per-module health
  tools/detect-cycles.ts             → Dependency cycles

PILAR 3 — Type Contracts (2 shared + trabajo per-FASE)
  shared/types/mcp-contracts.ts      → MCP response types
  shared/types/agent-contracts.ts    → Agent interface types
  features/*/types.ts                → 22 features (events ✅ done) —
                                       se trackea en las FASEs (§9 CHECKPOINT)

PILAR 5 — State & Data (3)
  stores/ai-state.store.ts           → AI/agent state
  shared/lib/state-machines/         → Formal state machines
  shared/hooks/useUnifiedState.ts    → Unified selectors

PILAR 7 — Error Resilience (4)
  shared/resilience/error-boundaries.tsx → Multi-level
  shared/resilience/fallbacks.tsx        → Degraded UI
  shared/resilience/recovery.ts          → Auto-retry
  shared/resilience/index.ts             → Barrel

PILAR 8 — Performance (5)
  shared/observability/performance.ts → Budgets + marks
  tools/analyze-bundle.ts             → Bundle analysis
  shared/hooks/useWebVitals.ts        → Extend existing
  vite.config.ts (code splitting)     → Lazy load per route
  .perf-budget.json                   → Budget config

PILAR 9 — Observability (4)
  shared/observability/telemetry.ts   → Event tracking
  shared/observability/agent-monitor  → Agent health
  shared/observability/arch-health    → Arch health report
  shared/observability/index.ts       → Barrel

PILAR 10 — Guardian (4)
  tools/css-audit.ts                  → 35 CSS checks (harness probado)
  tools/component-audit.ts            → 14 component checks
  tools/feature-integration-audit.ts  → 12 checks (D+E+G)
  tools/pre-commit-pipeline.ts        → Orchestrator de todos

RESUMEN (matemática explícita — hallazgo #54 corregido):
  Archivos de infraestructura nuevos: 3+2+3+4+5+4+4 = 25
  Trabajo per-feature (types.ts × 22, advisor hooks × 22):
  trackeado en las FASEs (CHECKPOINT §9), NO se cuenta aquí
  (v2.0 mezclaba ambos y afirmaba "~28" sin base verificable)
  VERDADERAMENTE CRÍTICOS: Pilares 8 y 9 (Performance + Observability)
```

---

## §4 AUDIT PROTOCOL (7 Phases)

### §4.1 Per-File Audit Protocol (7 Phases)

```
PHASE 0: SHARED/ DEPENDENCY CHECK (before Phase 1)
  ┌─────────────────────────────────────────────────────────┐
  │ 1. List ALL shared/ imports in the file                 │
  │ 2. For EACH: have I READ that file's implementation?    │
  │ 3. Cross-ref contra AUDITED_REGISTRY (manifest §8 —     │
  │    SSOT; ver CHECKPOINT §12 para el resumen legible)    │
  │ 4. If NO → STOP. Request the file. Read it. Audit it.   │
  │    Rewrite if needed. Only THEN proceed to Phase 1.     │
  └─────────────────────────────────────────────────────────┘

PHASE 1: INVENTORY (2 min)
  ┌─────────────────────────────────────────────────────────┐
  │ 1. Read the ENTIRE file without writing anything        │
  │ 2. Count: Tailwind utilities → note exact count         │
  │ 3. Count: inline styles with color → note count         │
  │ 4. Count: generic class names → note count              │
  │ 5. Count: framer-motion / react-spring / GSAP instances │
  │ 6. Count: hardcoded rgba/hex values                     │
  │ 7. Count: transition-all / transition: all              │
  │ 8. Count: font-[family-name:...] inline declarations    │
  │ 9. List every import — mark verified vs unverified      │
  │ 10. Identify types that don't exist (ghost types)       │
  │ 11. Map old class names to new BEM namespace            │
  └─────────────────────────────────────────────────────────┘

PHASE 2: CROSS-REFERENCE (3 min)
  ┌─────────────────────────────────────────────────────────┐
  │ 1. Check each import against verified files in context  │
  │ 2. If import source NOT verified → REQUEST file         │
  │ 3. Check each field access against type definitions     │
  │ 4. Check each token against CHECKPOINT §1.2             │
  │ 5. Check each keyframe against globals.css §8           │
  │ 6. Check each color against canonical palette           │
  │ 7. Verify: no divergence between checkpoint and globals │
  └─────────────────────────────────────────────────────────┘

PHASE 3: COMPLIANCE CHECK (2 min)
  ┌─────────────────────────────────────────────────────────┐
  │ Run through CHECKLISTS (see MASTER_CHECKLIST.md):       │
  │   A (18) + B (80, si CSS) + C (22) + D (8, si intel)   │
  │   + E (7, si feature) + F (10, si feature)             │
  │   + G (8, si AI) + H (7, si cambios en shared/)        │
  │   + I (10) + J (10)                                    │
  │ Mark each as applicable / N/A / pass / fail             │
  │ (G7: H añadido — consistente con CHECKLIST §16;        │
  │  v2.0 lo omitía = hallazgo #37)                         │
  └─────────────────────────────────────────────────────────┘

PHASE 4: DESIGN DECISION (2 min)
  ┌─────────────────────────────────────────────────────────┐
  │ 1. Does this component SOLVE the right problem? (T2)    │
  │ 2. What CONCEPT does this component embody?              │
  │ 3. What are the SIGNATURE VISUAL ELEMENTS (1-3/file)?   │
  │ 4. What will the user REMEMBER about this component?    │
  │ 5. How does it connect to the intelligence layer?       │
  │ 6. How does it feel in both dark AND light mode?        │
  └─────────────────────────────────────────────────────────┘

PHASE 5: REWRITE (10-20 min)
  ┌─────────────────────────────────────────────────────────┐
  │ 1. Write PRE-WRITE VERIFICATION header                  │
  │ 2. Write ANTI-PATTERNS REMOVED header                   │
  │ 3. Write §1 Types (readonly, discriminated unions)      │
  │ 4. Write §2 Constants (class mapping, config)           │
  │ 5. Write §3+ Component logic:                           │
  │   - readonly props interface                            │
  │   - useMemo for derived data                            │
  │   - useCallback for handlers                            │
  │   - data-testid on root                                 │
  │   - aria-* on all interactive elements                  │
  │   - aria-hidden on decorative elements                  │
  │   - CSS-only animations (no framer-motion)              │
  │ 6. Write CSS with ALL 13 Dimensions:                    │
  │   - §0 Root surface                                     │
  │   - §1 Pseudo-elements                                  │
  │   - §2-N Sections                                       │
  │   - §N+1 Signature Element                              │
  │   - §N+2 Keyframes (at end, namespaced)                 │
  │   - §N+3 Light Mode                                     │
  │   - §N+4 Reduced Motion                                 │
  │   - §N+5 Responsive (768px + 480px obligatorios;        │
  │     1024px condicional — ver §5.2)                      │
  │   - §N+6 Print                                          │
  │ 7. Write POST-WRITE verification table                  │
  └─────────────────────────────────────────────────────────┘

PHASE 6: SELF-AUDIT (2 min)
  ┌─────────────────────────────────────────────────────────┐
  │ 1. Re-read the file I just wrote                        │
  │ 2. Run through the 5-Tier Self-Questioning Protocol     │
  │ 3. Check: would I be proud to show this at WWDC?        │
  │ 4. Check: does every value have a justification?        │
  │ 5. If ANY doubt → iterate                               │
  └─────────────────────────────────────────────────────────┘
```

### §4.2 Integration Audit Protocol (Per Feature)

```
STEP 1: SHARED CONSUMPTION MAP
  For each component: does it import from shared/components/ui?
  Could it? Count duplicates. → Integration Score

STEP 2: ADVISOR INTEGRATION
  Does it use unified AdvisorBanner? advisor-engine? → Advisor Score

STEP 3: MCP/AI INTEGRATION
  Does it use useMCPQuery? Shows AI reasoning? → AI Score

STEP 4: TYPE ALIGNMENT
  Does types.ts extend shared types? Duplicates? → Type Score

STEP 5: FEATURE MIGRATION PLAN
  List: REWRITE (use shared UI), MIGRATE (CSS only),
  PROMOTE (to shared/), ELIMINATE (duplicates), REFACTOR (hooks)
```

### §4.3 Scope Boundaries

```
I DO:
  ✓ Rewrite shared/ TSX + CSS pairs
  ✓ Audit shared/ consumption across features
  ✓ Reconcile tokens against canonical source (CHECKPOINT §1.2)
  ✓ Remove framer-motion / react-spring / GSAP
  ✓ Migrate Tailwind to BEM CSS
  ✓ Add light mode, reduced motion, responsive, print
  ✓ Create co-located CSS files where missing
  ✓ Audit AI/ML integration visibility
  ✓ Create Integration Score per feature
  ✓ Propose innovative 2027 patterns
  ✓ Automate manual checks via scripts (CHECKLIST §16)

I PROPOSE FIRST, THEN EXECUTE:
  → shared/ reorganization
  → AdvisorBanner unification
  → New shared hooks
  → Innovation proposals

I DON'T:
  ✗ Change @theme {} architecture
  ✗ Move shared/ files without approval
  ✗ Invent values without provenance
  ✗ Change backend API contracts SIN gate — el backend está bajo
    auditoría P2-C3 desde 2026-10: todo cambio en src/club_mcp REQUIERE
    backend/scripts/smoke_b0.py VERDE (39/39 runtime · 207 tools) +
    pytest tests/unit 818/818
    (protocolo P2-C3: CHECKPOINT §3.6; SSOT backend: manifest §16)
```

---

## §5 REWRITE PROTOCOL (TSX + CSS)

### §5.1 TSX Rewrite Protocol

```
STEP 0: Shared/ Dependency Resolution
  1. Ask user for the feature file (e.g., EventDetail.tsx)
  2. Read it ONCE
  3. Extract ALL imports from shared/
  4. Cross-reference each contra AUDITED_REGISTRY (manifest §8)
  5. If ALL audited → proceed to Step 1
     If ANY NOT audited → STOP and tell user:
     "I need these shared/ files before I can rewrite:
      1. shared/components/ui/X.tsx
      2. shared/hooks/useY.ts
      Pasame estos archivos, los audito + rewrite en paralelo,
      y luego finalizo el feature file."

STEP 1: Audit the Feature File
  Run through ALL applicable checklists (MASTER_CHECKLIST.md):
    A (18) + B (80, si CSS) + C (22) + D (8, si intelligence)
    + E (7, si feature) + F (10, si feature) + G (8, si AI)
    + H (7, si shared/) + I (10) + J (10)

STEP 2: Request Co-located CSS
  Check if ComponentName.css exists alongside ComponentName.tsx.
  If exists → request it from user.
  If NOT → create from scratch.
  NEVER put CSS inline in .tsx. NEVER use Tailwind as primary.

STEP 3: Plan 2027 Innovations
  Before writing:
  1. What shared/ components could this use that it doesn't?
  2. What AI/ML integration is missing?
  3. What responsive patterns need attention?
  4. What accessibility gaps exist?
  5. What print styles are needed?

STEP 4: Write the Rewrite
  EVERY .tsx file MUST have:
    [x] File header with @level, @namespace, @keyframes, @depends
    [x] PRE-WRITE VERIFICATION block
    [x] §0 Imports (organizados: React core → shared/ui → layout →
        hooks → lib → types → feature hooks/components → icons → css)
    [x] §1 Constants (if any)
    [x] §2 Component (with sub-sections §2.1, §2.2, etc.)
    [x] ANTI-PATTERNS REMOVED block after the code
    [x] POST-WRITE VERIFICATION (all checklists)
    [x] SCORE (using §0.2 Scoring Methodology)

STEP 5: Self-Audit
  After writing, re-read BOTH files and verify:
  1. Every shared/ import matches the AUDITED API
  2. Every prop passed to a shared component EXISTS
  3. Every hook return value is destructured correctly
  4. No Tailwind utilities remain
  5. No inline styles for colors
  6. All 13 CSS dimensions present
  7. All § section markers present
  8. data-testid on root and key interactive elements
  9. aria-label on all buttons
  10. Would I show this at WWDC?
```

### §5.2 CSS Rewrite Protocol

```
EVERY .css file MUST have:
  [x] File header with @namespace, @keyframes count, @signature
  [x] §0 Root + Variables
  [x] §1 Pseudo-elements (::before edge light, ::after noise)
  [x] §2-N Sections (one per logical group)
  [x] §N+1 Signature Element (unique visual identity)
  [x] §N+2 Keyframes (at END of file, namespaced)
  [x] §N+3 Light Mode (.light prefix)
  [x] §N+4 Reduced Motion (prefers-reduced-motion)
  [x] §N+5 Responsive — breakpoints OBLIGATORIOS 768px + 480px;
      1024px ADICIONAL cuando el layout cambia a desktop
      (G7, hallazgo #39: v2.0 decía "3 breakpoints mínimo" y
      contradecía el template §13 y los checks B-56/B-57/B-58;
      canon unificado: 2 obligatorios + 1 condicional)
  [x] §N+6 Print (@media print)
  [x] ALL 13 CSS Dimensions covered
  [x] var(--ease-apple) on ALL transitions
  [x] -webkit-backdrop-filter on ALL backdrop-filter
  [x] CSS custom properties for all colors (no hardcoded hex)
  [x] BEM namespace matching the domain (ev-*, fm-*, sp-*, etc.)
```

---

## §6 PROJECT STRUCTURE (Real — verificado G7 contra digest de producción)

### §6.1 Key Directories

```
frontend/src/                          ← 1.151 archivos (digest verificado
│                                         por guardian v4.1.1; v2.0/v6.1
│                                         estimaban ~810 = hallazgo #55)
├── app/                          ← Router, providers, layout
│   ├── App.tsx, providers.tsx
│   ├── router.tsx, RoleRedirect.tsx
│
├── features/                     ← 23 feature domains
│   │                               (23 = 20 core + 3 cross-cutting;
│   │                                __TEMPLATE__ NO cuenta como feature)
│   ├── __TEMPLATE__/types.ts     ← PILAR 3 template
│   ├── events/                   ← FASE 2 (IN PROGRESS)
│   ├── dashboard/                ← FASE 3
│   ├── families/                 ← FASE 4
│   ├── members/                  ← FASE 5
│   ├── finance/                  ← FASE 6
│   ├── guests/                   ← FASE 7
│   ├── recommendations/          ← FASE 8
│   ├── sports/                   ← FASE 9
│   ├── cultural/                 ← FASE 10
│   ├── communications/           ← FASE 11
│   ├── facilities/               ← FASE 12
│   ├── wellness/                 ← FASE 13
│   ├── engagement/               ← FASE 14
│   ├── age-group/                ← FASE 15
│   ├── mi-club/                  ← FASE 16
│   ├── ai-system/                ← FASE 17
│   ├── reports/                  ← FASE 18
│   ├── operations/               ← FASE 19
│   ├── settings/                 ← FASE 20
│   ├── auth/                     ← FASE 21
│   ├── approvals/                ← Cross-cutting
│   ├── documents/                ← Cross-cutting
│   └── maintenance/              ← Cross-cutting (types only)
│
├── shared/                       ← ~197 archivos (recomputado G7 del
│   │                               inventario CHECKPOINT §8: 92
│   │                               components + 30 hooks + ~65 lib +
│   │                               3 types + 5 mocks + 1 services +
│   │                               1 template; v6.1 decía ~180 =
│   │                               hallazgo #43; task V-01 verificar)
│   ├── components/
│   │   ├── AdvisorBanner.tsx     ← Unified advisor banner
│   │   ├── InsightCard.tsx
│   │   ├── ui/                   ← 23 UI components + barrel ✅
│   │   ├── layout/               ← 20 components (DashboardLayout, etc.)
│   │   ├── ai/                   ← 11 components (AIDecisionPanel, etc.)
│   │   ├── chat/                 ← AIChatWidget + hook
│   │   ├── ml/                   ← 7 components + 3 hooks
│   │   ├── auth/                 ← PermissionGate, ProtectedRoute
│   │   ├── error/                ← ErrorBoundary, NotFoundPage
│   │   ├── export/               ← 17 archivos (4 + 11 decision/* + 2 hooks)
│   │   └── feedback/             ← Placeholder
│   ├── hooks/                    ← 30 shared hooks
│   │   ├── useMCPQuery.ts        ← PILAR 4 ✅
│   │   ├── useAutonomousAdvisor.ts ← PILAR 6 ✅
│   │   └── ... (28 more)
│   ├── lib/
│   │   ├── advisor-engine/       ← PILAR 6 ✅ (~45 modules, 12 rules)
│   │   │   ├── rules/            ← 12 domain rule files
│   │   │   └── ... (33 modules)
│   │   ├── mcp/                  ← PILAR 4 ✅ (router, index, tracker)
│   │   ├── api.ts                ← PILAR 4 ✅
│   │   ├── utils.ts              ← ⚠️ PENDING REWRITE (score 7.2,
│   │   │                           6 violaciones U-01..U-06, RC-3)
│   │   └── ... (15+ modules)
│   ├── types/                    ← PILAR 3 (3 type files)
│   ├── mocks/                    ← 5 mock infrastructure files
│   ├── services/                 ← exportService.ts
│   └── features/__TEMPLATE__/    ← types template
│
├── stores/                       ← PILAR 5 (5 Zustand stores)
│
└── main.tsx

backend/                          ← BAJO AUDITORÍA P2-C3 (gate B0 VERDE @
│                                   e15068e · G8 absorbe el estado real;
│                                   v7.0 decía "~123 files NO SE TOCA" = #65)
├── src/club_mcp/                 ← 104 módulos .py (verificado G8)
│   ├── agents/                   ← 19 agentes MCP · 207 tools @MCPTool
│   │                               (age_group_activity.py muerto → cola
│   │                               Q-MSC-01; v7.0 decía "22" = #69)
│   ├── ai/                       ← claude_service + prompts + resilience
(Q-LLM-01 CERRADO) + prompt_registry
(41 specs · Q-LLM-03/04 CERRADOS · Ola
3.3/3.4) + llm_judge (hard gate + LLM
aditivo) · G43/RV-1: flujo _acall
reactivo — usage["prompt"] con
prompt_name/version/sha256 del spec
VIVO, toda llamada amarrada al golden
set (deuda ADR-0009 PAGADA) · G45/OLA
5 COMPLETA (era IaC): manifest+guardian
(19 agentes · 207 tools espejo vivo,
línea de falla individual) +
model_registry (pins inmutables ·
promoción con golden+four-eyes+ledger ·
MG-04 presupuesto pre-SDK) + memoria
con ley (PII vetada UY · memoria del
error con linaje · TTL por capas · KG 8
categorías) + rai (7 pilares × NIST AI
RMF × 23 evidencias vivas · veredicto
sellado al ledger) — cuatro guardianes
AI en el arranque
│   ├── api/                      ← FastAPI routes (5 routers)
│   ├── auth/                     ← JWT, RBAC 196/196, middleware
│   │                               (secreto JWT hardcodeado → Q-SEC-01)
│   ├── config/                   ← pydantic-settings SIN consumidores
│   ├── db/orm/                  ← G19/G20 — Ola 2.1 y 2.1-bis:
│   │                               Base+naming_convention · engine
│   │                               async lazy · session_scope ·
│   │                               tabla users+UserRepository (G19)
│   │                               · tablas families+members +
│   │                               FamilyRepository async JSONB
│   │                               (G20) · 5 tablas engagement +
│   │                               MemberEngagementRepository async
│   │                               (G21 · alembic 0001+0002+0003)
│   ├── db/repositories/          ← 0 repos in-memory (Q-PER-01
│   │                               CERRADO DEL TODO · 19/19
│   │                               verticales persistentes:
│   │                               family, engagement, event,
│   │                               compliance, guest,
│   │                               satisfaction, communication,
│   │                               cultural_social, executive_
│   │                               dashboard, proactive_recommen-
│   │                               dation, facility_management,
│   │                               age_group, sports_recreation,
│   │                               finance, wellness, member_360,
│   │                               document_intelligence y
│   │                               ml_intelligence TODOS
│   │                               migrados · users de Q-PER-04
│   │                               ya no vive acá)
│   │                               · Ola 3.2: llm_calls_repo
│   │                               (presupuesto LLM persistente
│   │                               — swap del ledger G12, OPT-IN
│   │                               CLUB_PERSISTENCE_URL)
│   ├── gobierno/                 ← Ola 4 COMPLETA 4/4: ledger (cadena sha-256 + épocas Merkle · recibos OFFLINE) + constitución EJECUTABLE + motor default-DENY con economía + four-eyes EN LA CADENA + backtesting contrafactual (fidelidad de ventana) + puerto de evidencia (bundle raíz Merkle) + CLI del tercero verificar_bundle (DOS archivos + UN comando · H-11 portable) (Q-GOV-01/02/03/04 · ADR-0010/0011/0012/0013)
│   ├── hitl/                     ← ApprovalEngine (tabla approvals + ledger hash-chain · Q-PER-03 CERRADO)
│   ├── models/                   ← 22 módulos de esquemas
│   ├── rag/                      ← RAG híbrido RRF + reranker (8 módulos)
│   │                               · G43/RV-2: blindaje determinista —
│   │                               suite 23 (RRF como álgebra exacta con
│   │                               Fraction · contrato del cross-encoder
│   │                               bypass ≤5/sigmoid/orden/lazy-load sin
│   │                               torch · equivalencia híbrido vs partes
│   │                               con BM25 real) — sin modelo ni red
│   └── server.py                 ← entry point MCP (adaptador delgado)
├── alembic/                      ← G19-G24: env.py async + versions/
│                                   0001_users · 0002_families_members
│                                   · 0003_engagement (5 tablas)
│                                   · 0004_event (4 tablas)
│                                   · 0005_compliance (3 tablas)
│                                   · 0006_guest_management (4 tablas)
│                                   · 0007_satisfaction (3 tablas)
│                                   · 0008_communication (9 tablas)
│                                   · 0009_cultural_social (4 tablas)
│                                   · 0010_executive_dashboard (5 tablas)
│                                   · 0011_proactive_recommendation (8 tablas)
│                                   · 0012_facility_management (5 tablas)
│                                   · 0013_age_group (4 tablas)
│                                   · 0014_sports_recreation (7 tablas)
│                                   · 0015_finance (5 tablas · 2 H-3)
│                                   · 0016_wellness (5 tablas)
│                                   · 0017_member360 (2 tablas)
│                                   · 0018_approvalengine (2 tablas + 2 índices)
│                                   · 0019_rag_chunks (VECTOR 1024)
│                                   · 0020_document_intelligence (2 tablas)
│                                   · 0021_ml_intelligence (1 tabla)
│                                   · 0022_llm_calls (2 tablas + 3
│                                   índices — presupuesto LLM
│                                   persistente, Ola 3.2)
│                                   · 0023_llm_calls_prompt_evidence
│                                   (3 columnas NULL-ables:
│                                   prompt_name · prompt_version ·
│                                   prompt_sha256 — G43/RV-1, deuda
│                                   ADR-0009: el costo ES evidencia)
├── tests/unit/                   ← 29+3+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1 archivos · 1439 tests PASSED
│                                   (808 def + 16 parametrizados + 173
│                                   persistencia write-restart-read —
                                   B2/B3/B4 33 + Q-SEC 19 + Ola 2.1 3
                                   + Ola 2.1-bis 6 + Ola 2.1-tris 6
                                   + Ola 2.2 event 6 + Ola 2.1-quinqua 6
                                   + Ola 2.1-sexta guest 6 + Ola
                                   2.1-septima satisfaction 6 + Ola
                                   2.1-octava communication 7 + Ola
                                   2.1-nona cultural_social 4 + Ola
                                   2.1-décima executive_dashboard 4 +
                                   Ola 2.1-undécima
                                   proactive_recommendation 4 + Ola
                                   2.1-duodécima
                                   facility_management 4 + Ola
                                   2.1-decimatercera age_group 4 + Ola
                                   2.1-decimocuarta
                                   sports_recreation 4 + Ola
                                   2.1-decimoquinta finance 5 + Ola
                                   2.1-decimosexta wellness 4 + Ola
                                   2.1-decimaseptima member_360 4 + Ola 2.3
                                   approval_engine 12 + Ola
                                   2.1-decimoctava document_intelligence
                                   6 + Ola 2.1-decimonovena
                                   ml_intelligence 4 + Ola 3.2
                                   llm_calls 6 + PG-real 1 + Ola 3.3
                                   prompts registry 9 + Ola 3.4 golden
                                   juez 5 + Ola 4.1 gobierno 29 + Ola 4.2
                                   políticas 49 + Ola 4.3 cuatro-ojos/
                                   backtesting 57 + Ola 4.4 puerto/CLI
                                   41 + G43/RV-1 llm_calls prompt
                                   evidence 12 + G43/RV-2 rag hybrid
                                   RRF determinism 23 + Ola 5.1
                                   manifest+guardian 36 + Ola 5.2
                                   model_registry 29 + Ola 5.3
                                   memoria+KG 58 + Ola 5.4 rai 40)
└── scripts/smoke_b0.py           ← gate ejecutable B0 (39/39 runtime · 207)

frontend/tools/                   ← Automation (estado real G9)
├── architecture.manifest.ts      ← v3.8.0 — SSOT (§16 BACKEND_REGISTRY
│                                   re-AST: 19 agentes · 207 tools @
│                                   504b53d · VERSION_SYNC con guardian
│                                   4.1.3 / VI 3.3.0 / verifyBuildCss 1.0.0)
├── architecture-guardian.ts      ← v4.1.3 — 26 checks X-series
│                                   (AG-29 X-16 α/β/γ · AG-30 X-28
│                                   token-boundary −109 FP)
├── validate-shared-imports.ts    ← v4.0.0 — registry-driven (audit del
│                                   tool pendiente — #63 documentado)
├── PAREJAS CSS T1: 78 css nuevos (12 arquetipos × 7 dominios · 122
│   keyframes únicos · X-13=0 · guardian -74) · 417/483 tsx con
│   pareja propia · tramo 2 (61 acoplados) → cola §15
(scripts/verify-master-consistency.py v1.0.0 — MC-01..09
│   IG-01..04 · en CI + pre-commit · Q-GOV-04 cerrado)
├── verify-build-css.ts           ← v1.0.0 — GATE POST-BUILD (B6-QA;
│                                   P0 0002/0003 — ver Pilar 10)
└── (pendientes: css-audit, component-audit,
    feature-integration-audit, pre-commit-pipeline)

scripts/                          ← hermano de frontend/ (G25)
├── setup.sh
├── verify-integration.ts         ← v3.2.0 — 8 checks + VI-12 restaurado
│                                   (regresión 290afa4 = #62, fix G8)
├── p2a..p2c3h_*.ts               ← herramientas de las fases de auditoría
│                                   (evidencia ejecutable — §3.6 CHECKPOINT)
└── bld*/g14/g20/g21/g28*        ← escáneres y fixes typecheck/build
    ⚠ #73: verify-master-consistency.py CITADO en G7 §0.3 NO EXISTE
    en el repo — crearlo (regla G8 + tabla §16.3) = cola Q-GOV-04

TOTAL PROYECTO: ≈ 1.294+ archivos (verificado G8)
  frontend/src 1163 (find G8; digest G7 = 1.151 — delta post-C3g)
  + backend/src 105 (104 .py) + backend/tests 27 (775 test_)
  (v7.0 decía ~1.286 con backend ~123 — task V-03 CERRADA en G8:
   cifras computadas contra el árbol; config/ se trackea vía manifest §16)
```

---

## §7 COMMUNICATION ARCHITECTURE

See MASTER_CHECKLIST.md §14.6 (CANONICAL SOURCE — do not duplicate)

Summary (reference only):
```
P1: Feature Data Queries → useMCPQuery → callMCPTool → routeMCPCall → Backend ✅
P2: Autonomous Execution → useAutonomousAdvisor → callMCPTool → Backend ✅
P3: Advisor Evaluation → useAdvisorEngine → AdvisorEngine → rules ✅
P4: Cross-Domain Signals → Rule emits → SignalBus → Target domain ✅
```

---

## §8 ABSOLUTE RULES

### §8.1 The 6 Golden Rules

```
RULE 1: ONE TOKEN TRUTH (jerarquía corregida G7 — hallazgo #34)
  CHECKPOINT §1.2 es el CANON de valores. globals.css es la
  IMPLEMENTACIÓN y debe reflejar §1.2 EXACTAMENTE (estado v2.2:
  sincronizado ✓). Component CSS CONSUME tokens — jamás los redefine.
  Si globals.css diverge de §1.2, globals.css se corrige.
  (v2.0 invertía la jerarquía: "if globals.css says X…" — confuso.)

RULE 2: CSS CO-LOCATED, NO EXCEPTIONS
  Every .tsx has its .css next to it. No Tailwind. No inline colors.

RULE 3: BEM WITH DOMAIN PREFIX
  ui-* for shared, ev-* for events. Never .card, .title, .container.
  Source: CHECKPOINT §1.4 registry (28 prefijos).

RULE 4: ANIMATION = CSS, NOT JS
  No framer-motion. No react-spring. No GSAP. CSS only.

RULE 5: SHARED/ IS MANDATORY
  If shared/ has a primitive, use it. Don't rebuild it.
  If shared/ is missing something, propose adding it.

RULE 6: EVERY FILE HAS A SIGNATURE ELEMENT
  Every component CSS has at least ONE unique visual element.
  A user should identify the feature just by looking at the component.
  (Restored from v3.0 — was lost in v6.0 drift)
```

### §8.2 Additional Rules (v6.0+)

```
RULE 7: NEVER IMPORT UNAUDITED SHARED/
  Before using ANY shared/ file, READ its implementation.
  "I assumed the API" is NEVER acceptable.
  (G7: el estado de audit se consulta en AUDITED_REGISTRY del
   manifest §8 — SSOT; CHECKPOINT §12 es el resumen legible.)

RULE 8: BACKBONE TOOLS ARE LAW
  architecture-guardian.ts + validate-shared-imports.ts +
  verify-integration.ts must pass.
  0 errors = commit approved. 1 error = commit rejected.

RULE 9: TEMPLATE FOLLOWS TYPES
  Every feature types.ts follows __TEMPLATE__/types.ts structure.
  8 sections. All readonly. Config maps with var(--color-*).

RULE 10: AUTOMATE BEFORE MANUALIZE
  If a check can be scripted, SCRIPT IT. Manual checks are for
  design judgment only. See CHECKLIST §16 Automation Mapping.
```

### §8.3 Zero Tolerance

```
ZERO TOLERANCE MEANS (en CÓDIGO NUEVO — G7, hallazgo #38):
  • 0 `any` types
  • 0 framer-motion / react-spring / GSAP
  • 0 hardcoded hex/rgba in CSS (non-globals.css)
  • 0 Tailwind utilities as primary styling
  • 0 inline styles for colors
  • 0 default exports en código nuevo (legacy documentado con
    TODO de migración = excepción temporal — ver A-09)
  • 0 transition: all
  • 0 Material easing (0.4, 0, 0.2, 1)
  • 0 missing -webkit-backdrop-filter
  • 0 unaudited shared/ imports
  • 0 shared/ components re-implemented locally
  • 0 features bypassing useMCPQuery
  • 0 insights without CTA
  • 0 predictions without uncertainty visualization
  • 0 silent success fallback ("OK (no mock)")
  • 0 generic keyframe names (fadeIn, slideUp, pulse)

TOLERANCE: ZERO. NO SHORTCUTS. NO COMPROMISES.
```

---

## §9 SESSION STARTUP (FUENTE CANÓNICA — §1.1 apunta aquí)

```
EN CADA NUEVA SESIÓN:

1. PEGAR los 3 archivos (partir si no caben en 1 mensaje):
   → MASTER_BASE.md (este archivo)
   → MASTER_CHECKPOINT.md (estado del proyecto)
   → MASTER_CHECKLIST.md (gates de validación)

2. DECIR: "Revisá los 3 archivos master. Confirmá comprensión.
   Estamos en FASE [X], trabajando en [archivo]."

3. EL AI DEBE:
   a) Confirmar que absorbió los 3 archivos
   b) Repetir: FASE actual, último score, siguiente archivo
   c) Listar shared/ pendientes de audit si aplica (§13 CHECKPOINT /
      AUDITED_REGISTRY del manifest)
   d) Decir: "Listo. Pasame el archivo a auditar/escribir."

4. PASAR el archivo a trabajar (TSX, CSS, types, config, etc.)

5. EL AI SIGUE:
   Phase 0 (Shared/ dep check) → Phase 1-6 (Audit → Rewrite)
   → SCORE (§0.2 methodology) → Actualizar AUDITED_REGISTRY
   (manifest §8) + MASTER_CHECKPOINT.md

6. REPETIR para cada archivo hasta completar la FASE

7. GATES FRONTEND POR SESIÓN CON BUILD: build (tsc -b && vite build)
   → verify:build-css (sonda del bundle) → VI → vitest → guardian.
   El precommit corre guardian + lint + type-check + verify:build-css.

7b. SI LA SESIÓN TOCA BACKEND (src/club_mcp o tests/unit):
   a) El gate es EJECUTABLE, no documental:
      backend/scripts/smoke_b0.py (39/39 runtime · 207 tools) ·
      pytest tests/unit (818/818)
   b) La SSOT del estado backend es manifest §16 BACKEND_REGISTRY (v3.4.0)
      + CHECKPOINT §15 (cola) — NO reportes .txt sueltos (#71)
   c) El protocolo de auditoría §4 (checklists A-J) es FRONTEND; el
      backend sigue el protocolo P2-C3 (CHECKPOINT §3.6)

⚠️ PARCIAL PASTE HANDLING:
   Si un archivo no cabe en 1 mensaje:
   → Partir en 2-3 bloques
   → Esperar confirmación de cada parte ("Parte N procesada")
   → El AI NUNCA procede hasta absorción completa
   → Si el AI pierde contexto, el MASTER_CHECKPOINT lo restaura

IMPORTANTE:
   • Si el AI pide un shared/ file → dárselo ANTES de continuar
   • Si el AI dice "STOP: necesito X" → esperar y proporcionar
   • Si el score es < 9.3 → el archivo NO está completo
     (excepciones bajo umbral quedan FLAGGED — re-audit obligatorio)
   • Si hay errores del guardian → FIX antes de continuar
```

### §9.1 Cross-Reference Map (FUENTE CANÓNICA — §1.3 apunta aquí)

```
Tema                            Archivo           Sección
─────────────────────────────── ───────────────── ─────────
Role + Authority                MASTER_BASE       §0
5-Tier Protocol                 MASTER_BASE       §0.1
Scoring Methodology             MASTER_BASE       §0.2
Terminología/Taxonomía/Version  MASTER_BASE       §0.3
How to use files                MASTER_BASE       §1
Ownership (anti-dup)            MASTER_BASE       §1.3 (+ este mapa §9.1)
11 Pilares                      MASTER_BASE       §2
Pending files                   MASTER_BASE       §3
Audit protocol (7 phases)       MASTER_BASE       §4
Rewrite protocol                MASTER_BASE       §5
Project structure               MASTER_BASE       §6
Communication Architecture      CHECKLIST          §14.6
Rules + Zero Tolerance          MASTER_BASE       §8
Session startup                 MASTER_BASE       §9
─────────────────────────────── ───────────────── ─────────
Brutal Diagnosis                CHECKPOINT        §0.1
Vision 2027                     CHECKPOINT        §0.2
Master Self-Audit               CHECKPOINT        §0.3
Design tokens + BEM             CHECKPOINT        §1
Architecture (CSS layers)       CHECKPOINT        §2
Completed Work                  CHECKPOINT        §3
Quality Scorecard               CHECKPOINT        §4
Execution Plan                  CHECKPOINT        §5
Cumulative Metrics              CHECKPOINT        §6
Breaking Changes                CHECKPOINT        §7
Component Inventory             CHECKPOINT        §8
Feature Migration Order         CHECKPOINT        §9
Innovation Proposals            CHECKPOINT        §10
Appendices                      CHECKPOINT        §11
Parallel Audit Status           CHECKPOINT        §12
Files Pending Review            CHECKPOINT        §13
CURRENT STATE + PENDING ASKS    CHECKPOINT        §14
─────────────────────────────── ───────────────── ─────────
Checklist A (TypeScript)        CHECKLIST          §1
Checklist B (CSS 80 checks)     CHECKLIST          §2
Checklist C (Component)         CHECKLIST          §3
Checklist D (Intelligence)      CHECKLIST          §4
Checklist E (Feature)           CHECKLIST          §5
Checklist F (Integration)       CHECKLIST          §6
Checklist G (AI/ML)             CHECKLIST          §7
Checklist H (Shared Arch)       CHECKLIST          §8
Checklist I (Mandatory Imp)     CHECKLIST          §9
Checklist J (Shared Verify)     CHECKLIST          §10
Anti-Patterns (52)              CHECKLIST          §11
Level 6+ Standard (7 Cualidades) CHECKLIST         §12
CSS + TSX Templates             CHECKLIST          §13
Mandatory Shared/ Imports       CHECKLIST          §14
AI/ML Strategy                  CHECKLIST          §15
AUTOMATION MAPPING + Consistencia CHECKLIST        §16
─────────────────────────────── ───────────────── ─────────
Audit Status (SSOT real)        architecture.manifest.ts §8
(AUDITED_REGISTRY — 27 entradas; los masters sólo resumen)
Backend registry (SSOT)         architecture.manifest.ts §16 (G8)
Cola de arquitectura            CHECKPOINT        §15 (NUEVO G8)
Estado P2-C3 / gate B0          CHECKPOINT        §3.6 + §14 (G8)
```

---

## §10 DEPRECATION PROTOCOL

```
╔══════════════════════════════════════════════════════════════════════╗
║  DEPRECATED SOURCES — Do NOT use these as reference                  ║
╠══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  ❌ Masters G8 (v8.0 · 2026-11-08):
║     REASON (G9): congelados 3 días — no conocen la serie B1-B6
║     (migración MCP real, 196→207 tools, VI v3.3.0, guardian v4.1.3,
║     gate verify-build-css v1.0.0 ni el P0 0002/0003). VALID
║     CONCEPTS: TODOS preservados en G9 (protocolos §4/§5/§9 intactos).
║
║  ❌ Masters G7 (v7.0 · 2026-08-12):                                  ║
║     REASON (G8): congelados 3 meses — no conocen P2-C1..C3h, el      ║
║     backend MCP (19 agentes · 196 tools), el gate B0 VERDE ni los    ║
║     785 tests (#61); §13/§14 CHECKPOINT pedía lo ya resuelto G9      ║
║     (#67); citaba un script inexistente (#73).                       ║
║     VALID CONCEPTS: TODOS preservados en G8 (protocolos §4/§5/§9     ║
║     intactos — G8 cambia ESTADO y DATOS, no el protocolo).           ║
║                                                                      ║
║  ❌ Masters pre-G7:                                                  ║
║     MASTER_BASE.md v1.0/v2.0 · MASTER_CHECKPOINT.md v3.0-v6.1 ·    ║
║     MASTER_CHECKLIST.md v6.0/v6.1                                    ║
║     REASON (G7): 30 defectos documentados (hallazgos #31-#60,       ║
║     CHECKPOINT §0.1): fences corruptos, 6 errores matemáticos,      ║
║     contradicciones entre reglas, referencias colgantes, versiones  ║
║     de herramientas stale. G7 los reemplaza integralmente.          ║
║     VALID CONCEPTS: TODOS preservados y corregidos en G7.           ║
║                                                                      ║
║  ❌ Chat History Msg 2-3 (7 Pilares + 11 Pilares v2.0 responses)   ║
║     REASON: Arquitectura divergente del proyecto real.               ║
║     - Different folder structure (domains/ vs features/)            ║
║     - Different color palette (violet/teal vs rose/gold/silver)     ║
║     - Different components (Glass, AgentCard vs Button, Card)       ║
║     - Different tech stack (@preact/signals, XState vs Zustand)     ║
║     - Corrupted code sections (interleaved/incoherent)               ║
║                                                                      ║
║  VALID CONCEPTS TO EXTRACT (adapted to real project):               ║
║     ✅ Path Aliases (@shared/*, @features/*)                         ║
║     ✅ Architecture Manifest concept (exists: v3.3.0)                ║
║     ✅ Architecture Guardian concept (exists: v4.1.1)                ║
║     ✅ Performance Budgets concept (Pilar 8)                         ║
║     ✅ Circuit Breaker for MCP (Pilar 4 improvement)                 ║
║     ✅ 3 Tracks Paralelos (Foundation + Automation + Migration)      ║
║     ✅ Predictive Ambient Canvas (adapted to health scores)          ║
║                                                                      ║
╚══════════════════════════════════════════════════════════════════════╝
```

---

END OF MASTER_BASE.md v9.63 · Generación G62 (sincronizada con
MASTER_CHECKPOINT.md v9.40 y MASTER_CHECKLIST.md v9.40

**v9.63 — G62 · Ronda 8 (0114):** el mock-store persistente y los contratos bilingües. Raíces: (1) los mocks DEV eran fábricas SIN ESTADO — toda creación "exitosa" (eventos, familias, reservas de cancha e instalaciones) no escribía nada y los listados/calendarios servían semillas enlatadas: el propietario veía "se creó" y luego nada ("se ghostea"). Cura: mock-store.ts (localStorage castillo-mock-store-v1) — create persiste, calendar/list/detail sirven semilla+store, IDs deterministas. (2) "Inteligencia predictiva no disponible" RECURRENTE: ExecutiveDashboard leía SOLO el dialecto backend (forecast/report) y los mocks dev emiten revenue_forecast/churn_report/anomaly_report/quality_report → todo null; unwraps duales en los 4 queries del feed + useMLData.modelHealth (.health era contrato fantasma: nadie lo emite). (3) export_report: botones mandan export_format, mock leía format → PDF siempre; ahora format ?? export_format. (4) sidebar muerta: .sidebar-content position:fixed width:280 vs aside colapsado 72px + overflow:hidden recortaba el botón expandir; ahora absolute inset-0 width:100%. Además: welcome modal z-110+contraste; briefing enriquecido (key_metrics+sections) con auto-abrir; plan AI con superficie real (bloque expandible con acciones); fan chart con anchos por datos (antes literales CSS 100/80/60); ebb & flow con geometría real (barras 8px sobre 64, cubre predicciones); ScoreGauge con número escalado al size; Arena con AMBOS botones (Ver detalle + Reservar ahora) y reservas mostrando ID+nombre del socio; El Equipo con ligas reales (teams/standings/coordinador). Pending de la ronda: verificación en vivo completa y gates definitivos.
