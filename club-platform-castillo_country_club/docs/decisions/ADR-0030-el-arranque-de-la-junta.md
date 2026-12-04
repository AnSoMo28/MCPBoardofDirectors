# ADR-0030 · El arranque de la junta — el BFF vive adentro de la casa, detrás de una sola puerta 443

- **Estado**: Aceptado (Ola 7.2 · Q-PV-02 — Producción Visible)
- **Fecha**: 2026-12-04
- **Contexto**: Ola 7.1 cerró el hallazgo S58 (run #118 VERDE — el
  borde del BFF exige identidad, pytest 1651, BASE v9.50). Quedaba la
  pregunta que la G50 §7.2.4 dejó al propietario: **¿dónde vive el BFF?**
  El propietario la resolvió con la recomendación técnica de la sesión
  previa y aprobó explícitamente: topología **intra-perímetro, mismo
  origen** — esta decisión quedó registrada en la conversación de
  aprobación y se codifica acá como artefacto ejecutable.
- **Búsqueda dirigida BD-9** (ejecutada al INICIO de la sesión, como
  manda el charter — identidad de fuentes verificada antes de fichar,
  H-12):
  - **Uvicorn · Deployment** — https://uvicorn.dev/deployment —
    producción detrás de un proxy que amortigua clientes lentos y
    sirve estáticos; los `X-Forwarded-*` solo se confían si se
    declara QUIÉN puede ponerlos: *"as anyone can set these headers
    you must configure which clients you will trust"*. `*` es
    únicamente para cuando solo el proxy habla con la app — nuestra
    topología exacta, y aún así declaramos la red interna, no `*`.
  - **FastAPI · Behind a Proxy** —
    https://fastapi.tiangolo.com/advanced/behind-a-proxy — el
    default es deny-by-default literal: *"as the server doesn't know
    it is behind a trusted proxy, it won't interpret those headers"*.
    Se habilita con `--proxy-headers` + `--forwarded-allow-ips`.
  - **Docker Compose · Use Secrets** —
    https://docs.docker.com/compose/how-tos/use-secrets/ — los
    secretos se montan como archivos en `/run/secrets/`, otorgados
    **por servicio** (*"Services can only access secrets when
    explicitly granted"*); las env vars son el enemigo declarado:
    *"often available to all processes, and can be difficult to
    track access"*, filtradas a logs de depuración sin aviso.
  - **Docker Hub · imagen oficial postgres** —
    https://hub.docker.com/_/postgres — la convención `_FILE`
    (*"add `_FILE` to the name of the variable"*): la contraseña se
    lee de archivo, nunca de env var en claro.
  - **Caddy · Caddyfile Patterns** —
    https://caddyserver.com/docs/caddyfile/patterns — el patrón
    canónico SPA + API en un sitio: `handle_path` para el prefijo
    (con strip) + `try_files {path} /index.html` para el routing de
    cliente; HTTPS automático vía ACME sin cron de certbot.

## La decisión (las 6 leyes del despliegue)

El compose de producción (`deploy/compose.yaml`) ES la decisión — no
la documenta: la **ejecuta**. Y la suite `test_deploy_compose.py`
(37 tests) la blinda: quien "solo abre un puerto para depurar"
revienta CI, no la reunión.

1. **L1 · Un solo puerto publicado: 443 del proxy.** Ningún otro
   servicio usa `ports:` — solo `expose`. La mejor defensa del núcleo
   no es autenticación: es que no tiene ruta (la lección de S58
   llevada a la topología). El BFF, postgres y ollama son
   inalcanzables desde Internet por construcción, no por permiso.
2. **L2 · Dos redes, un solo puente.** `frontend` (caddy↔bff) y
   `backend` (bff↔postgres/ollama). Caddy no tiene tarjeta en
   `backend`: un compromiso del borde no regala la BD. El BFF es el
   ÚNICO servicio en ambas — la segmentación es estructural.
3. **L3 · Secretos como archivos, otorgados por servicio.**
   `jwt_secret_key` solo al BFF; `db_password` al BFF y postgres
   (convención `POSTGRES_PASSWORD_FILE`); caddy NO recibe nada. El
   entrypoint los lee de `/run/secrets/` y los inyecta solo al
   proceso — nunca al environment del contenedor. `make secrets` los
   genera con openssl (48 bytes ≥ 32 que exige HS256, RFC 7518 §3.2
   — el mismo estándar que settings.py valida desde Q-SEC-01).
4. **L4 · Imágenes ancladas por digest.** La misma disciplina de los
   pins md5 de los parches, aplicada a contenedores. Nada `:latest`.
5. **L5 · Mismo origen.** El panel se sirve de `/` y la API de
   `/api/*` bajo el MISMO dominio — `API_BASE="/api"` (api.ts,
   Fase 2) ya lo asumía: cero cambios de frontend, cero CORS de
   terceros. `handle_path /api/*` hace el strip; el router de FastAPI
   monta sus rutas con prefix `/api` — el proxy no re-agrega nada.
6. **L6 · Confianza declarada, no regalada.** uvicorn con
   `--proxy-headers` y `--forwarded-allow-ips` restringido a la red
   interna del compose — jamás `*` (uvicorn deployment doc).

**El arranque de la junta** (el entregable de la ola): `make arranque`
sube el stack, `make acta` dice exactamente cómo imprimir el acta
con raíz Merkle verificable offline (print stylesheets de Fase 2.5 —
los recibos se EXPANDEN solos; verificación offline con la CLI bundle
de la Ola 4.4). La junta no opera DevOps; la junta opera su reunión.

## Por qué intra-perímetro y no edge/serverless (los descartes)

- **B. BFF en el edge (Workers/Vercel)** — RECHAZADO. Invalide el
  perímetro que el red team auditó: obligaría a exponer o tunelar el
  núcleo (nueva superficie — exactamente el pecado de S58), reparte
  secretos por edges extranjeros, cruza datos de socios frontera
  (Ley 8968, CR) y ancla la plataforma a un proveedor hasta 2030.
  Solo tendría sentido en una federación multi-país — no lo somos.
- **C. BFF en host separado (tier propio)** — RECHAZADO. Duplica
  cadenas TLS, secretos, backups y monitoreo para cero beneficio a
  la escala del club (población conocida de junta/admin/socios). El
  aislamiento que busca se obtiene DENTRO del compose con las dos
  redes (L2).
- **D. On-premise en la oficina del club** — RECHAZADO como hogar
  principal: disponibilidad atada al ISP y a la luz de la oficina,
  y la junta accede remota (ese es el punto del panel). RESUCITA
  como candidato a **nodo impresor offline** del bundle (DV-007):
  la oficina imprime el acta verificada sin abrir el perímetro.

La clave de la elección A: **el red team y la Ola 7.1 pagaron por
cerrar preguntas sobre ESTA topología** — mismo origen, un borde, el
RBAC del corpus en el borde del BFF. La opción A preserva esa
inversión; B/C/D la invalidan parcial o totalmente y reabren lo
cerrado. Y es reversible sin reescribir nada: el compose es la
unidad de mudanza (host del club · VPS · nube — G50 §7.2.4); si
algún día se exige, un overlay WireGuard/Tailscale por delante es
aditivo, no una migración.

## Alternativas de mecanismo (dentro de la decisión A)

- **nginx + certbot**: igual de válido técnicamente, pero el cron de
  renovación ACME es exactamente el tipo de estado que un compose
  agnóstico al destino no debe arrastrar. Caddy lo hace en-proceso
  (`caddy_data` persiste los certificados).
- **Servir la SPA desde uvicorn (StaticFiles)**: acopla el build del
  frontend al proceso del backend y mezcla responsabilidades del
  borde; el patrón canónico (Caddy patterns) separa estático/API en
  el borde. El dist del CI ya existe como artifact.
- **Base de datos gestionada (RDS &c.)**: válido y compatible —
  quitaría el servicio postgres del compose y apuntaría
  `CLUB_DB_HOST` afuera; se deja como evolución, no como deuda: hoy
  no hay decisión de presupuesto (G50 §7.2.4) y el agnosticismo L5
  lo permite después sin tocar código.

## Consecuencias

- **La superficie MCP queda intacta** (19/207/207): el deploy no
  toca tools — `api.py`/routes sin cambios; el invariante de era se
  preserva.
- **pytest 1651 → 1688** (+37: la suite de topología — L1..L6 +
  arranque). Los ratchets de frontend EXACTOS: vitest 539 ·
  guardian 15087 · lint 1542 — cero deuda nueva en frontera alguna.
- **El `docker-compose.yml` de la raíz NO se toca**: es el entorno
  de DEV de otra era (Ola 0); convive con `deploy/compose.yaml`
  (producción). Un parche, una tesis: el compose de dev es
  presupuesto de otra discusión.
- **BD-9 CERRADA**: las 5 fuentes citadas arriba alimentaron las 6
  leyes — la búsqueda dirigida del charter queda ejecutada y
  trazada.
- **Deuda nueva (DV-011, honesta)**: los digests de las imágenes son
  anclas de EJEMPLO verificables en forma pero no resolubles hasta
  que existan la imagen del BFF (registry) y el inventario de
  digests reales del host de destino. El APLICAR-0101 lo declara:
  el compose es CORRECTO en topología; los digests se pinnearán en
  el primer despliegue real (un `docker compose pull` + update de
  pin, registrado como rider de la ola de despliegue físico).
- **Backup y restauración**: el backup nocturno (cron del host +
  pg_dump cifrado fuera del host) y el simulacro trimestral
  (`make simulacro`) quedan ESCRITOS como promesa operativa; la
  promesa 2027-2030 no es un archivo — es una restauración probada.
- **El siguiente paso natural** (fuera de esta ola): el despliegue
  físico real — decidir host (§7.2.4), generar secretos, pinnear
  digests, primera `make arranque` en producción, y DV-007 (bundle
  offline consumido por la primera reunión real con acta impresa).
