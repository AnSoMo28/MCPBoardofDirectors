# deploy/ — EL ARRANQUE DE LA JUNTA (Ola 7.2 · Q-PV-02 · ADR-0030)

La topología de producción como código. **El BFF vive adentro de la
casa, detrás de una sola puerta 443; el núcleo vive donde ni la
puerta lo alcanza.**

```
Internet ──:443──▶ caddy ──▶ bff (FastAPI) ──▶ postgres + ollama*
                    │ /          │ /api/*          (red backend,
                    ▼            ▼                  sin salida)
              frontend/dist   red backend
              (SPA del CI)
```

## El comando de la reunión

```bash
make -f deploy/Makefile secrets    # UNA VEZ por máquina: genera
                                   # deploy/secrets/ (nunca en git)
make -f deploy/Makefile arranque   # el stack arriba + estado
make -f deploy/Makefile acta       # cómo imprimir el acta (raíz
                                   # Merkle verificable offline)
make -f deploy/Makefile apagar     # abajo, volúmenes intactos
```

Con dominio real: `make -f deploy/Makefile arranque DOMAIN=panel.club.co.cr`
(Caddy tramita HTTPS automáticamente — ACME/Let's Encrypt).

## Reglas de la casa (blindadas por tests — 37 en CI)

| Ley | Qué exige | Dónde se blinda |
|---|---|---|
| L1 | Un solo `ports:` — 443 del proxy | `test_deploy_compose.py::TestL1*` |
| L2 | Redes `frontend`/`backend`, bff único puente | `TestL2*` |
| L3 | Secretos por `secrets:`, jamás env vars | `TestL3*` |
| L4 | Imágenes con digest/versión, nunca latest | `TestL4*` |
| L5 | Caddyfile: `/api/*`→bff (stripped) + SPA try_files | `TestL5*` |
| L6 | proxy-headers con confianza restringida | `TestL6*` |

Si cambiás algo "solo para depurar" (abrir un puerto, poner password
en environment), la suite se pone ROJA en CI — esa es la intención.

## Los secretos

`deploy/secrets/` está en `.gitignore` — **el literal JAMÁS entra al
repo** (la ley de Ola 1, Q-SEC-01, operacionalizada):

- `jwt_secret_key.txt` — firma HS256 del RBAC (48 bytes aleatorios)
- `db_password.txt` — asyncpg/postgres (24 bytes)

Rotación: generar de nuevo con `make -f deploy/Makefile secrets`,
`docker compose -f deploy/compose.yaml up -d --force-recreate bff`.
OJO: `POSTGRES_PASSWORD_FILE` solo aplica con datadir VACÍO (doc de
la imagen oficial) — rotar la contraseña de una BD existente es
`ALTER USER` dentro de postgres, no regenerar el archivo.

## Backup y restauración (la promesa 2027-2030)

- **Nocturno** (lo monta el host, no el compose):
  `docker compose -f deploy/compose.yaml exec postgres pg_dump -U club_user club_db | cifrar > backup-$(date +%F).sql.enc`
- **Simulacro trimestral** (`make -f deploy/Makefile simulacro`):
  restaurar el último dump en un compose de staging y verificar el
  acta con la CLI bundle offline. Una restauración probada vale más
  que mil backups.

## Dónde vive esto (G50 §7.2.4 — decisión del propietario)

El compose es agnóstico al destino: host del club, VPS o nube —
mudarse es mudar este directorio + los volúmenes. La decisión de
dónde queda registrada en ADR-0030 (opción A aprobada; B/C/D
descartadas con razones).
