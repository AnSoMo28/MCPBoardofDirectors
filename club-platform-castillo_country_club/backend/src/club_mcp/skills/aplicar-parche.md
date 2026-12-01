---
id: aplicar-parche
version: 1
owner: platform
trigger: "Cuando llega un parche APLICAR-NNNN.sh de una ola (guía consolidada vigente)"
proposito: Aplicar un parche de ola sobre audit/p2c3 con verificación total y CI verde
salida: "Parche aplicado, pusheado, run de CI VERDE, acta en el worklog"
---

# SKILL · Aplicar parche de ola (APLICAR-NNNN.sh)

## Precondiciones (estado A — abortar si algo falla)

1. Rama `audit/p2c3` limpia: `git status` sin tracked modificados
   (untracked tolerados).
2. HEAD local == origin/audit/p2c3 == BASE que el arnés declara.
3. El md5 del parche calza con el pin del arnés (mangling de guardado
   = abortar y re-descargar).

## Pasos

1. Correr el arnés desde la raíz del repo: `bash download/ola2/APLICAR-NNNN.sh`.
   El PASO 0 (preflight de solo lectura) aborta solo — no forzar nada.
2. Si el PASO 0 aborta: NO editar código a mano. Reportar el mensaje
   exacto del abort (el arnés nombra el check que falló).
3. PASO 1 aplica (`git am`), verifica MC (13/13) y pushea. Si el push
   falla: el commit quedó LOCAL — reintentar `git push` o resetear con
   el comando que el propio arnés imprime.
4. PASO 2 espera el run de CI por head_sha (≤10 min). CI VERDE =
   ola cerrada en tierra.

## Criterios de salida (todos obligatorios)

- [ ] Acta del commit aplicado (sha corto) anotada.
- [ ] Run de CI VERDE con el número de run anotado.
- [ ] Cifras vivas actualizadas en la conversación de trabajo
      (pytest, superficie, versión de masters) — las que el arnés
      imprime al final.

## Qué NO hacer

- No `git am --3way` ni `--reject`: si no aplica limpio, el parche
  está desincronizado del remoto — fetch y revisar.
- No pushear con CI rojo "para ver": el arnés espera el run y reporta.
- No saltarse el PASO 0: existe exactamente para que nada aplique
  sobre un estado que no es el declarado.
