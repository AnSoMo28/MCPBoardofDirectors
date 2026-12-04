# ══════════════════════════════════════════════════════════════════
# deploy/Makefile — EL ARRANQUE DE LA JUNTA (Ola 7.2 · Q-PV-02)
#
# «un gobierno de IA que arranca con un comando — compose up y la
#  reunión mensual imprime un acta con raíz Merkle verificable
#  offline» (G50 §8 · charter S60).
#
# La junta NO opera DevOps — la junta opera su reunión. Tres verbes:
#   make arranque   → el stack completo arriba + salud del borde
#   make acta       → la URL del panel del gobierno lista para
#                     imprimir (Fase 2.5: los recibos EXPANDIDOS)
#   make apagar     → bajar sin perder nada (volúmenes intactos)
# ══════════════════════════════════════════════════════════════════

COMPOSE := docker compose -f deploy/compose.yaml
DOMAIN  ?= localhost

.PHONY: arranque acta apagar estado simulacro secrets

# ── EL COMANDO de la reunión ──────────────────────────────────────
arranque:
	$(COMPOSE) up -d
	@echo ""
	@echo "════ EL CASTILLO ESTÁ EN PIE ════"
	@$(MAKE) --no-print-directory estado

# La reunión imprime el acta: el panel de confianza con el print
# stylesheet de la Fase 2.5 (recibos Merkle EXPANDIDOS — nada que
# tape el acta). Un comando, una URL, una impresora.
acta:
	@echo ""
	@echo "═══ ACTA DE LA REUNIÓN ═══"
	@echo "  1. Abre:  https://$(DOMAIN)/"
	@echo "  2. Login con tu cuenta de junta/admin"
	@echo "  3. Panel de CONFIANZA → Imprimir (Ctrl+P)"
	@echo "     · los recibos Merkle se EXPANDEN solos (@media print)"
	@echo "     · raíz verificable offline con la CLI bundle (Ola 4.4)"
	@echo ""

apagar:
	$(COMPOSE) down
	@echo "stack abajo · volúmenes intactos (pgdata · ollama · caddy)"

estado:
	@$(COMPOSE) ps
	@echo ""
	@echo "borde:   https://$(DOMAIN)/ (443 — único puerto)"
	@echo "salud:   https://$(DOMAIN)/api/health (público por diseño)"

# El simulacro trimestral de restauración (ADR-0030 §consecuencias):
# la promesa 2027-2030 no es un archivo de backup — es una
# restauración PROBADA. Este target no la ejecuta: la RECORDARÁ
# (el backup nocturno lo monta el host, cron + pg_dump cifrado).
simulacro:
	@echo "simulacro de restauración — ver deploy/README.md §backup"
	@echo "1. pg_restore del último dump nocturno a un compose STAGING"
	@echo "2. verify-bundle offline sobre el acta exportada"
	@echo "3. la junta firma el resultado en el acta siguiente"

# Genera secretos FRESCOS en deploy/secrets/ (nunca en git) —
# openssl rand: la misma entropía que exige HS256 (RFC 7518 §3.2:
# >=32 bytes; settings.py ya lo valida en production).
secrets:
	@mkdir -p deploy/secrets
	@umask 377 && openssl rand -base64 48 > deploy/secrets/jwt_secret_key.txt
	@umask 377 && openssl rand -base64 24 > deploy/secrets/db_password.txt
	@echo "secretos generados (0600 · deploy/secrets/ — NO tocar git)"
	@git check-ignore -q deploy/secrets/jwt_secret_key.txt \
		&& echo "✓ git-ignored" \
		|| echo "⚠ REVISAR: deploy/secrets NO está en .gitignore"
