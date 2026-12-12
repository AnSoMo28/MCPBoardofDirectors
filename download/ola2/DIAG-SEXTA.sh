#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
# DIAG-SEXTA.sh V2 · Ola 2.1-sexta (0022) · SOLO LECTURA (regla §8)
# CI ROJO @ 67c8f74 · run #33 · id 44554394556 · 2026-11-19
# NO aplica NADA: sin parches, sin commits, sin push, sin reruns.
# Uso (desde la raíz del repo, como APLICAR-SEXTA.sh):
#   bash download/ola2/DIAG-SEXTA.sh 2>&1 | tee download/ola2/OUT-DIAG-SEXTA.txt
# ══════════════════════════════════════════════════════════════
set -uo pipefail
SHA=67c8f74 ; BRANCH=audit/p2c3 ; RUN_ID=44554394556
REPO=AnSoMo28/MCPBoardofDirectors ; MD5_0022=1819eb5cdf4e5a0d17e26e5bdf87f2cf
RUN_URL="https://github.com/AnSoMo28/MCPBoardofDirectors/actions/runs/${RUN_ID}"

echo "══ DIAG-SEXTA · Ola2.1-sexta (0022) · CI ROJO @ ${SHA} · regla §8: SOLO LECTURA ══"
echo "run link : ${RUN_URL}"
echo "script md5: $(md5sum "$0" 2>/dev/null | cut -d' ' -f1)   (trazabilidad del OUT)"
echo

# ── SELF-AUDIT: read-only garantizado por construcción ──
pat='git''[[:space:]]+(push|am|commit|merge|rebase|reset|checkout|clean)'
hits=$(grep -nE "${pat}" "$0" 2>/dev/null | grep -v "pat=" || true)
if [ -n "${hits}" ]; then
  echo "X SELF-AUDIT: comando de mutación dentro del script:"; echo "${hits}"; exit 1
fi
echo "✓ self-audit: sin comandos de mutación — read-only por construcción"
echo

echo "── PASO 0 · preflight local (solo lectura) ──"
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "X no estás dentro del repo — corrélo desde la raíz (como APLICAR-SEXTA.sh)"; exit 1
fi
echo "branch : $(git rev-parse --abbrev-ref HEAD)   (esperado ${BRANCH})"
echo "HEAD   : $(git rev-parse --short HEAD)   (esperado ${SHA})"
echo "dirty  : $(git status --porcelain | wc -l | tr -d ' ') entradas en status"
git status --porcelain | head -n 5
P0022=$(ls download/ola2/0022* 2>/dev/null | head -n 1)
if [ -n "${P0022}" ]; then
  echo "parche 0022: ${P0022}"
  echo "  md5 real : $(md5sum "${P0022}" | cut -d' ' -f1)"
  echo "  md5 ref  : ${MD5_0022}   (según OUT-APLICAR-SEXTA.txt)"
else
  echo "parche 0022: no visible en download/ola2/ (no bloquea el diagnóstico)"
fi
echo "remoto : $(git ls-remote origin "refs/heads/${BRANCH}" 2>/dev/null | cut -c1-8 || true)   (esperado ${SHA} — nadie tocó nada tras el ROJO)"
echo

echo "── PASO 1 · run ${RUN_ID} en GitHub (API pública, solo lectura) ──"
RUN_ID="${RUN_ID}" python3 - <<'PY' || echo "(API no accesible desde tu red — link directo arriba)"
import json, os, time, urllib.request
run_id = os.environ["RUN_ID"]
api = "https://api.github.com/repos/AnSoMo28/MCPBoardofDirectors"
hdr = {"Accept": "application/vnd.github+json", "User-Agent": "diag-sexta/2.0"}
def get(url, tries=3):
    for i in range(tries):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, headers=hdr), timeout=30))
        except Exception as e:
            if i == tries - 1:
                print("X API %s -> %s" % (url, e)); return None
            time.sleep(3)
r = get("%s/actions/runs/%s" % (api, run_id))
if r:
    print("run     : #%s · %s · %s" % (r.get("run_number"), r.get("name"), r.get("event")))
    print("link    : %s" % r.get("html_url"))
    print("estado  : %s / %s" % (r.get("status"), r.get("conclusion")))
    print("sha     : %s" % (r.get("head_sha") or "")[:8])
    print("ventana : %s -> %s UTC" % (r.get("created_at"), r.get("updated_at")))
runs = get("%s/actions/runs?branch=audit%%2Fp2c3&per_page=5" % api)
if r and runs:
    lista = runs.get("workflow_runs") or []
    ult = max((x.get("run_number") or 0) for x in lista) if lista else 0
    if ult > (r.get("run_number") or 0):
        for x in lista:
            if (x.get("run_number") or 0) > (r.get("run_number") or 0):
                print("ATENCION post-ROJO: run #%s %s %s" % (x.get("run_number"), (x.get("head_sha") or "")[:8], x.get("conclusion")))
    else:
        print("remoto  : el #%s sigue siendo el último run del branch — sin actividad post-ROJO (regla §8 cumplida)" % r.get("run_number"))
jobs = get("%s/actions/runs/%s/jobs?per_page=30" % (api, run_id))
for j in (jobs or {}).get("jobs", []):
    c = j.get("conclusion") or ""
    print("job     : [%s] %s" % ("VERDE" if c == "success" else c.upper(), j.get("name")))
    for s in (j.get("steps") or []):
        if s.get("conclusion") in ("failure", "cancelled"):
            print("   paso fallido: %s" % s.get("name"))
    if c == "failure":
        for a in (get("%s/check-runs/%s/annotations" % (api, j.get("id"))) or []):
            if a.get("level") == "failure":
                print("anotación: %s" % (a.get("message") or "").strip().split("\n")[0][:200])
                if a.get("path"):
                    print("   en: %s:%s-%s" % (a.get("path"), a.get("start_line"), a.get("end_line")))
PY
echo

echo "── PASO 2 · log del paso fallido (gh, si está logueado) ──"
if command -v gh >/dev/null 2>&1; then
  gh run view "${RUN_ID}" -R "${REPO}" --log-failed 2>/dev/null | tail -n 120 \
    || echo "(gh no pudo bajar el log — el detalle vive en el link del run)"
else
  echo "(gh no instalado — el detalle completo vive en el link del run)"
fi
echo

echo "── PASO 3 · contexto verificado del diagnóstico (referencia para leer tu OUT) ──"
echo "· única falla real: job frontend → paso 'vitest ratchet (fails <= baseline AND total >= floor)'"
echo "· ratchet: 'vitest debt subió (1 > 0) - fix los tests nuevos o actualiza baseline con justificación'"
echo "· test fallido: guestIntelligence.test.ts:582 — computeVIPScore 'should complete within 1ms'"
echo "· AssertionError: expected 5.002872000000025 to be less than 5 (presupuesto 5 ms / 1000 ejecuciones)"
echo "· backend VERDE incl. persistence guest: write→restart→read OK (auth+family+engagement+event+compliance+guest)"
echo "· el 0022 NO tocó frontend (diff: ci.yml + alembic 0006 + guest_orm + guest_repo + bootstrap + changelog)"
echo "· el test es pre-existente: última modificación f11d8e7 (2026-11-04) — en el run #32 (quinqua) ese job dio VERDE"
echo "· cifras del cierre esperado: persistencia 33/33 (3+6+6+6+6+6) · suite 873→879 · agente guest 44/44"
echo "· tras cerrar la sexta: G23 = masters v9.17→v9.18 (chore aparte, como G19-G22) absorbiendo quinqua+sexta"
echo "· siguiente vertical ya perfilada: satisfaction · age_group caído (acoplado, refactor antes)"
echo
echo "══ LISTO · pegá TODO este OUT de vuelta · no se tocó nada (regla §8) ══"