"""Gates de memoria y conocimiento con ley — Ola 5.3 (Q-IAC-03).

La suite que hace de la memoria del agente un artefacto EJECUTABLE
(ADR-0016):
- censo de la política (3 capas · TTL · presupuestos · reconocedores
  PII · clases KG con nivel+retención);
- MEM-02 fail-closed: PII en memoria permanente ⇒ ValueError
  nombrando entidad+offset+muestra (email · teléfono UY · cédula ·
  tarjeta · IBAN · RUT · deny-list estructural);
- redacción determinista (el hecho sobrevive, el dato muere);
- MEM-03 linaje: solo el arnés/veredicto escribe la memoria del
  error · lección sin linaje no existe · linaje roto NO entra al
  contexto (default-DENY con y sin ledger);
- capas VIVAS: TTL perezoso desde el último acceso · presupuesto
  del scratchpad (lo más viejo cae primero);
- KG: las categorías VIVAS de DocumentCategory del árbol TODAS con
  clase en POLITICA_KG · niveles reales de ACCESS_HIERARCHY ·
  retención positiva · el guardian nombra la categoría sin ley;
- sellado portable sha256 determinista · sin PII en la política.

Determinismo total: sin red, sin reloj real, sin LLM — la memoria
decide por comparación estructural.
"""

from __future__ import annotations

import pytest

from club_mcp.ai import memoria as mem
from club_mcp.ai.memoria import (
    AUTOR_ARNES,
    AUTOR_VEREDICTO,
    CAPA_EPISODICA,
    CAPA_ERROR,
    CAPA_TRABAJO,
    CAPAS,
    KG_VERSION,
    MEMORIA_VERSION,
    POLITICA_KG,
    RECONOCEDORES,
    TTL_EPISODICA_SEGUNDOS,
    MemoriaAgente,
    VeredictoMemoria,
    detectar_pii,
    politica_a_dict,
    politica_kg_a_dict,
    redactar_pii,
    sha256_politica,
    sha256_politica_kg,
    verificar_memoria,
    verificar_memoria_agente,
    verificar_politica_memoria,
)
from club_mcp.gobierno.ledger import LedgerGobierno


# ── helpers ────────────────────────────────────────────────────────


def _ledger_con_evento() -> tuple[LedgerGobierno, int, str]:
    """Un ledger mínimo con UN evento — el linaje de la lección."""
    ledger = LedgerGobierno()
    ev = ledger.registrar(
        actor="arnes-evaluacion",
        rol="guardian",
        accion="fallo_cazado",
        recurso="memoria:test",
        detalles={"suite": "test_memoria"},
    )
    return ledger, ev.seq, ev.hash


# ── censo de la política ───────────────────────────────────────────


class TestCensoPolitica:
    def test_tres_capas_exactas(self) -> None:
        assert CAPAS == (CAPA_TRABAJO, CAPA_EPISODICA, CAPA_ERROR)
        assert len(CAPAS) == 3

    def test_version_bump_obligatorio(self) -> None:
        assert MEMORIA_VERSION == 1
        assert KG_VERSION == 1

    def test_ttl_episodica_30_dias(self) -> None:
        assert TTL_EPISODICA_SEGUNDOS == 30 * 24 * 60 * 60

    def test_reconocedores_piso_mem02(self) -> None:
        entidades = {r.entidad for r in RECONOCEDORES}
        assert {"EMAIL_ADDRESS", "PHONE_NUMBER", "UY_CEDULA", "CREDIT_CARD"} <= entidades

    def test_politica_kg_cubre_ocho_categorias(self) -> None:
        assert len(POLITICA_KG) == 8
        categorias = [c.categoria for c in POLITICA_KG]
        assert len(categorias) == len(set(categorias)), "categorías duplicadas"

    def test_politica_dicts_sin_pii(self) -> None:
        # los dicts de política contienen PATRONES (regex), no datos:
        # el único @ posible es el del patrón de email, jamás un dato real
        for d in (politica_a_dict(), politica_kg_a_dict()):
            assert "gmail" not in repr(d).lower()
            assert "@club" not in repr(d)


# ── MEM-02: detector PII determinista ─────────────────────────────


class TestDetectorPII:
    def test_email_detectado(self) -> None:
        hallazgos = detectar_pii("el socio escribió desde juan.perez@gmail.com ayer")
        assert any(h.tipo == "EMAIL_ADDRESS" for h in hallazgos)
        assert hallazgos[0].score == 1.0

    def test_telefono_movil_uy(self) -> None:
        hallazgos = detectar_pii("llamar al +598 99 123 456 urgente")
        assert any(h.tipo == "PHONE_NUMBER" for h in hallazgos)

    def test_telefono_local_uy(self) -> None:
        hallazgos = detectar_pii("teléfono 2901 2345 del club")
        assert any(h.tipo == "PHONE_NUMBER" for h in hallazgos)

    def test_cedula_uruguaya(self) -> None:
        hallazgos = detectar_pii("cédula 4.123.456-7 del socio")
        assert any(h.tipo == "UY_CEDULA" for h in hallazgos)

    def test_tarjeta_credito(self) -> None:
        hallazgos = detectar_pii("pagó con 4111 1111 1111 1111")
        assert any(h.tipo == "CREDIT_CARD" for h in hallazgos)

    def test_iban(self) -> None:
        hallazgos = detectar_pii("transferencia a ES9121000418450200051332")
        assert any(h.tipo == "IBAN_CODE" for h in hallazgos)

    def test_rut_empresa(self) -> None:
        hallazgos = detectar_pii("RUT 21.123.456-7 del proveedor")
        assert any(h.tipo == "UY_RUT" for h in hallazgos)

    def test_deny_list_estructural(self) -> None:
        hallazgos = detectar_pii("pase el número de socio por favor")
        assert any(h.tipo == "MEMBERSHIP_NUMBER" for h in hallazgos)

    def test_texto_limpio_sin_hallazgos(self) -> None:
        texto = (
            "la cancha 3 se cierra por mantenimiento el martes · "
            "el presupuesto de paddle aprobado en la última asamblea"
        )
        assert detectar_pii(texto) == []

    def test_determinismo_mismo_texto_mismos_hallazgos(self) -> None:
        texto = "contacto juan@club.com.uy o al 099 876 543"
        assert detectar_pii(texto) == detectar_pii(texto)


# ── MEM-02: fail-closed al escribir memoria ───────────────────────


class TestMEM02FailClosed:
    def test_recordar_con_email_rechazado_nombrado(self) -> None:
        m = MemoriaAgente("family_profile")
        with pytest.raises(ValueError, match="EMAIL_ADDRESS"):
            m.recordar("contactar a socio@club.com.uy sobre la inscripción")

    def test_recordar_con_telefono_rechazado(self) -> None:
        m = MemoriaAgente("family_profile")
        with pytest.raises(ValueError, match="PHONE_NUMBER"):
            m.recordar("el socio llamó desde +598 99 123 456")

    def test_recordar_con_cedula_rechazado(self) -> None:
        m = MemoriaAgente("family_profile")
        with pytest.raises(ValueError, match="UY_CEDULA"):
            m.recordar("cédula 4.123.456-7 verificada en recepción")

    def test_recordar_con_deny_list_rechazado(self) -> None:
        m = MemoriaAgente("family_profile")
        with pytest.raises(ValueError, match="MEMBERSHIP_NUMBER"):
            m.recordar("anotar el número de socio en la ficha")

    def test_rechazo_nombra_span_y_muestra(self) -> None:
        m = MemoriaAgente("family_profile")
        with pytest.raises(ValueError, match=r"\[0:17\]"):
            m.recordar("socio@club.com.uy quiere cambiar su plan")

    def test_recordar_texto_limpio_pasa(self) -> None:
        m = MemoriaAgente("family_profile")
        m.recordar("la familia Pérez renueva el plan familiar en diciembre")
        assert len(m.episodica_viva()) == 1

    def test_redactar_pii_conserva_el_hecho(self) -> None:
        original = "el socio socio@club.com.uy llamó por la cancha"
        redactado = redactar_pii(original)
        assert "socio@club.com.uy" not in redactado
        assert "{EMAIL_ADDRESS}" in redactado
        assert "llamó por la cancha" in redactado

    def test_redactar_pii_multiple(self) -> None:
        original = "mail juan@a.com y cédula 1.234.567-8"
        redactado = redactar_pii(original)
        assert "{EMAIL_ADDRESS}" in redactado
        assert "{UY_CEDULA}" in redactado

    def test_leccion_con_pii_rechazada(self) -> None:
        m = MemoriaAgente("family_profile")
        with pytest.raises(ValueError, match="MEM-02"):
            m.registrar_leccion(
                "falló porque socio@club.com.uy no existía",
                autor=AUTOR_ARNES,
                evento_seq=1,
                evento_hash="abc",
            )


# ── MEM-03: linaje de la memoria del error ────────────────────────


class TestMEM03Linaje:
    def test_autor_ilegitimo_rechazado(self) -> None:
        m = MemoriaAgente("family_profile")
        with pytest.raises(ValueError, match="F03"):
            m.registrar_leccion(
                "lección del propio agente",
                autor="family_profile",  # el agente NO reflexiona sobre sí
                evento_seq=1,
                evento_hash="abc",
            )

    def test_sin_linaje_rechazado(self) -> None:
        m = MemoriaAgente("family_profile")
        with pytest.raises(ValueError, match="linaje"):
            m.registrar_leccion(
                "lección sin libro", autor=AUTOR_ARNES, evento_seq=0, evento_hash=""
            )

    def test_leccion_valida_del_arnes(self) -> None:
        ledger, seq, hash_ = _ledger_con_evento()
        m = MemoriaAgente("family_profile")
        leccion = m.registrar_leccion(
            "el prompt sin variables explícitas falló el render — usar el contrato",
            autor=AUTOR_ARNES,
            evento_seq=seq,
            evento_hash=hash_,
        )
        assert leccion.id
        verif = m.lecciones_verificables(ledger=ledger)
        assert len(verif) == 1
        assert verif[0].texto == leccion.texto

    def test_leccion_veredicto_gobierno_tambien_valida(self) -> None:
        ledger, seq, hash_ = _ledger_con_evento()
        m = MemoriaAgente("advisor_intelligence")
        m.registrar_leccion(
            "la promoción a default exigió four-eyes — documentar al aprobar",
            autor=AUTOR_VEREDICTO,
            evento_seq=seq,
            evento_hash=hash_,
        )
        assert len(m.lecciones_verificables(ledger=ledger)) == 1

    def test_sin_ledger_nada_entra_default_deny(self) -> None:
        _, seq, hash_ = _ledger_con_evento()
        m = MemoriaAgente("family_profile")
        m.registrar_leccion(
            "lección válida",
            autor=AUTOR_ARNES,
            evento_seq=seq,
            evento_hash=hash_,
        )
        assert m.lecciones_verificables(ledger=None) == []

    def test_leccion_huerfana_no_entra(self) -> None:
        ledger, seq, hash_ = _ledger_con_evento()
        m = MemoriaAgente("family_profile")
        m.registrar_leccion(
            "lección que cita un evento inexistente",
            autor=AUTOR_ARNES,
            evento_seq=seq + 99,  # huérfano: el ledger no lo tiene
            evento_hash=hash_,
        )
        assert m.lecciones_verificables(ledger=ledger) == []

    def test_leccion_hash_que_no_calza_no_entra(self) -> None:
        ledger, seq, hash_ = _ledger_con_evento()
        m = MemoriaAgente("family_profile")
        m.registrar_leccion(
            "lección con hash adulterado",
            autor=AUTOR_ARNES,
            evento_seq=seq,
            evento_hash=hash_[:-1] + ("0" if hash_[-1] != "0" else "1"),
        )
        assert m.lecciones_verificables(ledger=ledger) == []

    def test_verificar_memoria_agente_nombra_linaje_roto(self) -> None:
        ledger, seq, hash_ = _ledger_con_evento()
        m = MemoriaAgente("family_profile")
        m.registrar_leccion(
            "huérfana",
            autor=AUTOR_ARNES,
            evento_seq=seq + 99,
            evento_hash=hash_,
        )
        fallos = verificar_memoria_agente(m, ledger=ledger)
        assert any(f.campo == "linaje" for f in fallos)
        assert any("NO entra al contexto" in f.detalle for f in fallos)


# ── capas: trabajo (presupuesto) + episódica (TTL) ────────────────


class TestCapas:
    def test_trabajo_paginado_mas_viejo_cae(self) -> None:
        m = MemoriaAgente("family_profile")
        for i in range(50):
            m.anotar_trabajo(f"nota {i} " + "x" * 400)
        total = sum(len(t) for t in m.leer_trabajo())
        assert total <= mem.PRESUPUESTO_TRABAJO_CHARS + 400
        assert m.leer_trabajo()[-1].startswith("nota 49")

    def test_trabajo_sobrevive_al_menos_uno(self) -> None:
        m = MemoriaAgente("family_profile")
        m.anotar_trabajo("x" * (mem.PRESUPUESTO_TRABAJO_CHARS + 10_000))
        assert len(m.leer_trabajo()) == 1

    def test_ttl_perezoso_expira(self) -> None:
        m = MemoriaAgente("family_profile")
        m.recordar("hecho viejo", clave="viejo", ahora_epoch=0.0)
        # TTL+1 después: expirado
        vivas = m.episodica_viva(ahora_epoch=float(TTL_EPISODICA_SEGUNDOS + 1))
        assert vivas == []

    def test_ttl_no_expira_dentro(self) -> None:
        m = MemoriaAgente("family_profile")
        m.recordar("hecho fresco", clave="fresco", ahora_epoch=0.0)
        vivas = m.episodica_viva(ahora_epoch=float(TTL_EPISODICA_SEGUNDOS - 1))
        assert len(vivas) == 1

    def test_acceso_refresca_ttl(self) -> None:
        m = MemoriaAgente("family_profile")
        m.recordar("hecho tocado", clave="tocado", ahora_epoch=0.0)
        # tocado en t=TTL (justo antes de expirar): vive otro TTL
        m.recordar_episodico("tocado", ahora_epoch=float(TTL_EPISODICA_SEGUNDOS))
        vivas = m.episodica_viva(ahora_epoch=float(TTL_EPISODICA_SEGUNDOS + 30))
        assert any(e.clave == "tocado" for e in vivas)

    def test_contexto_por_capa(self) -> None:
        ledger, seq, hash_ = _ledger_con_evento()
        m = MemoriaAgente("family_profile")
        m.anotar_trabajo("scratch del request")
        m.recordar("el club cierra en febrero", ahora_epoch=0.0)
        m.registrar_leccion(
            "lección verificable",
            autor=AUTOR_ARNES,
            evento_seq=seq,
            evento_hash=hash_,
        )
        ctx = m.contexto(ledger=ledger, ahora_epoch=1.0)
        assert set(ctx) == {"trabajo", "episodica", "error"}
        assert ctx["trabajo"] == ["scratch del request"]
        assert ctx["episodica"] == ["el club cierra en febrero"]
        assert ctx["error"] == ["lección verificable"]

    def test_contexto_error_excluye_no_verificables(self) -> None:
        ledger, seq, hash_ = _ledger_con_evento()
        m = MemoriaAgente("family_profile")
        m.registrar_leccion(
            "huérfana",
            autor=AUTOR_ARNES,
            evento_seq=seq + 99,
            evento_hash=hash_,
        )
        ctx = m.contexto(ledger=ledger, ahora_epoch=0.0)
        assert ctx["error"] == []


# ── KG-01..03: conocimiento con ley ───────────────────────────────


class TestPoliticaKG:
    def test_categorias_vivas_del_arbol_cubiertas(self) -> None:
        from club_mcp.models.document_intelligence import DocumentCategory

        declaradas = {c.categoria for c in POLITICA_KG}
        for cat in DocumentCategory:
            assert cat.value in declaradas, f"categoría VIVA '{cat.value}' sin ley"

    def test_niveles_reales_del_arbol(self) -> None:
        from club_mcp.rag.vectorstore import ACCESS_HIERARCHY

        for clase in POLITICA_KG:
            assert clase.nivel_minimo in ACCESS_HIERARCHY

    def test_legal_exige_confidential(self) -> None:
        legal = next(c for c in POLITICA_KG if c.categoria == "legal")
        assert legal.nivel_minimo in ("confidential", "restricted")

    def test_hr_y_compliance_restricted(self) -> None:
        niveles = {c.categoria: c.nivel_minimo for c in POLITICA_KG}
        assert niveles["hr"] == "restricted"
        assert niveles["compliance"] == "restricted"

    def test_marketing_public_ok(self) -> None:
        mkt = next(c for c in POLITICA_KG if c.categoria == "marketing")
        assert mkt.nivel_minimo == "public"

    def test_retencion_positiva_todas(self) -> None:
        for clase in POLITICA_KG:
            assert clase.retencion_dias > 0


# ── guardian: línea de falla individual ───────────────────────────


class TestGuardianMemoria:
    def test_politica_verde_sobre_el_arbol(self) -> None:
        v = verificar_memoria()
        assert isinstance(v, VeredictoMemoria)
        assert v.permitido, v.resumen()
        assert v.memoria_version == MEMORIA_VERSION
        assert v.kg_version == KG_VERSION

    def test_resumen_verde_nombra_clases(self) -> None:
        v = verificar_memoria()
        assert "clases de conocimiento" in v.resumen()

    def test_categoria_sin_ley_nombrada(self) -> None:
        # una política KG vacía: TODA categoría viva queda sin ley
        original = mem.POLITICA_KG
        try:
            mem.POLITICA_KG = ()
            fallos = verificar_politica_memoria()
            assert any(f.capa == "kg" and f.campo == "categoria" for f in fallos)
            assert any("sin ley" in f.detalle or "POLITICA_KG" in f.detalle for f in fallos)
        finally:
            mem.POLITICA_KG = original

    def test_nivel_inventado_nombrado(self) -> None:
        original = mem.POLITICA_KG
        try:
            mem.POLITICA_KG = (
                *original,
                mem.ClaseConocimiento(
                    categoria="inventada",
                    descripcion="clase con nivel que no existe",
                    nivel_minimo="ultra-secret",  # no está en ACCESS_HIERARCHY
                    retencion_dias=365,
                ),
            )
            fallos = verificar_politica_memoria()
            assert any(f.campo == "nivel_minimo" and "inventada" in f.detalle for f in fallos)
        finally:
            mem.POLITICA_KG = original

    def test_retencion_cero_nombrada(self) -> None:
        original = mem.POLITICA_KG
        try:
            mem.POLITICA_KG = (
                *original,
                mem.ClaseConocimiento(
                    categoria="eterna",
                    descripcion="conocimiento que no caduca = mentira",
                    nivel_minimo="internal",
                    retencion_dias=0,
                ),
            )
            fallos = verificar_politica_memoria()
            assert any(f.campo == "retencion_dias" and "eterna" in f.detalle for f in fallos)
        finally:
            mem.POLITICA_KG = original

    def test_piso_pii_perdido_nombrado(self) -> None:
        original = mem.RECONOCEDORES
        try:
            mem.RECONOCEDORES = tuple(r for r in original if r.entidad != "UY_CEDULA")
            fallos = verificar_politica_memoria()
            assert any(f.capa == "memoria" and "UY_CEDULA" in f.detalle for f in fallos)
        finally:
            mem.RECONOCEDORES = original

    def test_veredicto_deny_con_categoria_sin_ley(self) -> None:
        original = mem.POLITICA_KG
        try:
            mem.POLITICA_KG = ()
            v = verificar_memoria()
            assert not v.permitido
            assert v.resumen().startswith("memoria DENY")
        finally:
            mem.POLITICA_KG = original


# ── sellado portable ──────────────────────────────────────────────


class TestSelladoPortable:
    def test_sha256_politica_determinista(self) -> None:
        assert sha256_politica() == sha256_politica()
        assert len(sha256_politica()) == 64

    def test_sha256_politica_kg_determinista(self) -> None:
        assert sha256_politica_kg() == sha256_politica_kg()
        assert len(sha256_politica_kg()) == 64

    def test_shas_distintos_por_artefacto(self) -> None:
        assert sha256_politica() != sha256_politica_kg()

    def test_politica_a_dict_campos_canonicos(self) -> None:
        d = politica_a_dict()
        assert d["version"] == MEMORIA_VERSION
        assert d["capas"] == list(CAPAS)
        assert d["ttl_episodica_segundos"] == TTL_EPISODICA_SEGUNDOS

    def test_politica_kg_a_dict_campos_canonicos(self) -> None:
        d = politica_kg_a_dict()
        assert d["version"] == KG_VERSION
        assert len(d["clases"]) == len(POLITICA_KG)
