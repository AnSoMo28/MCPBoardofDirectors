# ADR-0029 · El panel que no se sirve sin identidad — deny-by-default en el borde del BFF

- **Estado**: Aceptado (Ola 7.1 · Q-PV-01 — Producción Visible)
- **Fecha**: 2026-12-04
- **Contexto**: Fase 2 completa en master tras la tercera ventana H-4 (run #117
  verde, BASE v9.49, pytest 1631) · la decisión de ruta S58 (RUTA-TRAS-G49.md):
  la G49 §8 ordena «la junta USA el panel — despliegue real del BFF detrás de
  auth», y la auditoría previa halló que ese "detrás de auth" NO existía en el
  backend.
- **Búsqueda dirigida BD-8** (ejecutada al INICIO de la sesión de diseño, como
  manda el charter — identidad de fuentes verificada antes de ficharlas, H-12):
  - **OWASP API Security Top 10 · API8:2023 Security Misconfiguration** —
    https://api-security.owasp.org/editions/2023/en/0xa8-security-misconfiguration —
    el vector: endpoints y protecciones desprotegidas; la mitigación: un entorno
    «properly locked down» con hardening repetible. Un endpoint de gobierno
    servido sin identidad es misconfiguration + broken function level
    authorization (API5) combinados.
  - **FastAPI · Get Current User (dependency injection)** —
    https://fastapi.tiangolo.com/tutorial/security/get-current-user/ —
    el patrón canónico: la dependencia de seguridad «written once», aplicada
    por-endpoint («thousands of endpoints using the same security system»).
    La aplicación GLOBAL existe pero la doc ubica el control selectivo en el
    endpoint — exactamente el patrón del corpus (`agents.py:33`).
  - **FastAPI · Global Dependencies** (página hermana, consultada para el
    rechazo de alternativas): middleware/router-level existe; no se adopta
    (ver Alternativas).

## El hallazgo (la motivación, con evidencia)

Los TRES endpoints del puente de gobierno (`/api/gobierno/confianza` · `/pruebas`
· `/costos`) nacieron en la Fase 2 **sin auth en el backend**: 0 `Depends` en
los parches 0093/0096/0097; los tests los golpeaban sin credencial (29 GETs
con 200). La única protección era el `PermissionGate` ADMIN/JUNTA **del router
de React** — que ordena la UX, no defiende el recurso: un `curl` al puerto del
BFF se llevaba el acta de arranque, los ASR del red-team y la economía
completa de la IA del club. Reproducido en vivo contra el árbol @ 9b0f3ea
(3/3 endpoints → 200 sin credencial) antes de tocar una línea — la regla de la
casa: cada afirmación se demuestra ejecutando.

No era un agujero explotado (todo corre en localhost) sino **deuda estructural
entre la intención y la implementación**: el masters v9.43 decía «ruta
admin/confianza ADMIN/JUNTA» y la G49 §8 pedía «detrás de auth» — pero el
backend nunca lo implementó. El bridge siguió el precedente flojo
(`documents.py`, también sin auth) en vez del correcto (`agents.py`).

## Decisión

1. **Los tres endpoints quedan tras `Depends(require_roles("admin", "junta"))`**
   — la factory existente de `auth/middleware.py:47`, el patrón del corpus
   (`agents.py`/`auth.py`), sin middleware nuevo ni re-arquitectura. La
   dependencia se escribe UNA vez (`_gobierno`) y se aplica por-endpoint,
   como manda la doc de FastAPI.
2. **La matriz deny-by-default queda blindada por suite** (20 tests):
   401 sin credencial (con `WWW-Authenticate: Bearer`) · 401 token basura ·
   403 socio/staff (auténtico pero fuera de los destinatarios) · 200 admin/junta
   — parametrizada por endpoint, con tokens FIRMADOS reales
   (`create_token_pair`), nunca strings mágicos.
3. **Los tests de contrato existentes se autentican** (29 GETs migrados):
   cada suite de panel firma un token de admin con el patrón del corpus
   (`test_agents_routes.py`). El contenido detrás de la puerta sigue
   blindado por las suites de cada panel; la puerta, por la nueva.
4. **El transporte del frontend adjunta identidad**: los tres `fetchPanel*`
   de `api.ts` pasan de fetch crudo a `getAuthHeaders()` (la mecánica
   existente: auto-refresh + dedup). Los 401/403 se nombran como lo que son
   (sesión expirada → logout; permisos → mensaje honesto ADMIN/JUNTA) — el
   patrón de `backendCaller`, no uno nuevo.
5. **CI**: job-name `backend (pytest 1631 …)` → `pytest 1651` (1631 + 20 de
   la suite nueva). Ningún ratchet se toca: guardian 15087 exacto (el cambio
   es backend + transporte; 0 deuda frontend nueva), lint 1542 exacto,
   vitest 539 exacto.

## Por qué roles y no permisos

El panel de gobierno es un recurso **de dirección**: JUNTA es su destinatario
(la pantalla existe PARA la junta) y ADMIN su operador. `require_roles` expresa
eso directamente; usar `require_permission` obligaría a inventar un permiso
nuevo para decir lo mismo. La factory de roles ya existe — se hereda.

## Alternativas rechazadas

- **Middleware global de auth** (aplicar a toda la app): el corpus controla
  por `Depends` en cada router; un middleware global cambiaría el contrato de
  los endpoints públicos existentes (`/api/auth/login`, `/api/health`) y
  rompería la suite de colección (los tests de login golpean sin token por
  diseño). La doc de FastAPI ubica el control selectivo en el endpoint.
- **Proteger en el edge/proxy (BearerForward / nginx)**: movería la autorización
  a configuración de despliegue — invisible para el árbol, invisible para la
  suite, y la lección de Ola 1 (Q-SEC-01: production sin secretos lo RECHAZA
  en el árbol) es que las invariantes viven donde el CI las mide.
- **`require_permission` con un permiso nuevo `gobierno:leer`**: más indirección
  para el mismo efecto; no hay granularidad futura que la justifique (los tres
  endpoints comparten destinatario).

## Consecuencias

- **El 401 del extraño es el primer check del panel** — la pantalla que
  DEMUESTRA el gobierno queda tras el MISMO RBAC que lo gobierna. La
  identidad exigida al lector es parte de la evidencia: un trust-dashboard
  que se sirve sin identidad se desmiente a sí mismo.
- **La superficie MCP queda intacta** (19/207/207): la dependencia vive en el
  endpoint bridge, no en tool alguna — el invariante de era se preserva.
- **pytest 1631 → 1651** (+20: la suite de la puerta). vitest 539 intacto:
  los tests del panel son de lógica pura (fixtures), no de transporte — el
  hook sigue consumiendo `fetchPanelConfianza`, cuyo contrato externo no cambió.
- **`documents.py` queda como deuda conocida** (router preexistente sin auth,
  fuera del alcance de esta ola): se registra para el radar, no se arregla
  de contrabando — la disciplina de la casa es un parche, una tesis.
- **Camino abierto**: con el borde cerrado, la Ola 7.2 (Q-PV-02) puede
  desplegar el BFF de verdad — el arranque de la junta.
