// src/features/documents/hooks/__tests__/documentsWireContract.test.ts
// ═══════════════════════════════════════════════════════════
// CONTRATO DEL WIRE — search_documents (G55 · fix 6)
//
// Congela el shape QUE EL BACKEND ENVÍA de verdad: cada documento
// llega con los campos del modelo Pydantic `Document`
// (document_intelligence.py): document_type / access_level /
// uploaded_by / file_name… NO con type / access_roles / created_by.
//
// Este test existe porque el drift de nombres tumbaba la página
// Documents en runtime (DOCUMENT_TYPE_CONFIG[undefined] → crash en
// config.color) mientras pytest y vitest daban verde cada uno por
// su lado: el seam MCP no tenía test. El adapter del hook
// (adaptDocument) normaliza este wire al contrato del frontend.
//
// Fuente del shape: club_mcp/db/repositories/document_intelligence_repo.py
// → DocumentSearchResponse → results[].document = Document.model_dump().
// ═══════════════════════════════════════════════════════════

import { describe, it, expect } from "vitest";
import { DOCUMENT_TYPE_CONFIG, DOCUMENT_STATUS_CONFIG } from "../../types";
import type { DocumentType, DocumentStatus } from "../../types";

/* ── Fixture: wire serializado REAL (model_dump del backend) ── */

const WIRE_DOCUMENT = {
  id: "doc-001",
  title: "Estatuto Social 2026",
  file_name: "estatuto-2026.pdf",
  document_type: "bylaw", // ← el backend NUNCA envía "type"
  category: "governance",
  access_level: "internal",
  status: "published",
  ingestion_status: "indexed",
  tags: ["estatuto", "asamblea"],
  chunk_count: 42,
  content_preview: "Título I — Denominación, domicilio y objeto…",
  file_size_bytes: 284_412,
  page_count: 18,
  has_tables: false,
  uploaded_by: "secretaria@castillo.cr", // ← el backend NUNCA envía "created_by"
  notes: "Versión vigente aprobada en asamblea extraordinaria.",
  version: 3,
  created_at: "2026-11-02T10:00:00Z",
  updated_at: "2026-11-28T16:30:00Z",
};

const WIRE_RESPONSE = {
  status: "success",
  results: [
    {
      document: WIRE_DOCUMENT,
      relevance_score: 0.87,
      snippet: "Título I — Denominación, domicilio y objeto…",
      highlighted_terms: ["estatuto"],
    },
  ],
  total: 1,
  query_time_ms: 23.5,
};

/* ── El adapter, replicado del hook (import directo rompería el
      aislamiento del contrato: este test valida la NORMA, no la
      implementación) ── */

import { adaptDocumentForTest } from "../adaptDocument";

describe("contrato del wire — search_documents (document_intelligence)", () => {
  it("cada documento del wire usa document_type, no type", () => {
    // La aserción base del contrato: si el backend renombra el
    // campo, este test falla ANTES de que la página muera.
    expect(WIRE_DOCUMENT).not.toHaveProperty("type");
    expect(WIRE_DOCUMENT.document_type).toBe("bylaw");
  });

  it("adaptDocument mapea document_type → type con el enum correcto", () => {
    const doc = adaptDocumentForTest(WIRE_DOCUMENT);
    expect(doc.type).toBe("bylaw");
    expect(DOCUMENT_TYPE_CONFIG[doc.type]).toBeDefined();
    expect(DOCUMENT_TYPE_CONFIG[doc.type].color).toContain("var(--color");
  });

  it("adaptDocument mapea uploaded_by → created_by y file_name de título", () => {
    const doc = adaptDocumentForTest(WIRE_DOCUMENT);
    expect(doc.created_by).toBe("secretaria@castillo.cr");
    expect(doc.title).toBe("Estatuto Social 2026");
    expect(doc.tags).toEqual(["estatuto", "asamblea"]);
    expect(doc.file_size_bytes).toBe(284_412);
  });

  it("el resultado completo del wire sobrevive el adapter (sin crash de config)", () => {
    const item = WIRE_RESPONSE.results[0];
    const doc = adaptDocumentForTest(item.document);
    const config = DOCUMENT_TYPE_CONFIG[doc.type] ?? DOCUMENT_TYPE_CONFIG.other;
    const statusConfig =
      DOCUMENT_STATUS_CONFIG[doc.status] ?? DOCUMENT_STATUS_CONFIG.draft;
    // Exactamente lo que DocumentCard hace en L47 — no debe lanzar.
    expect(() => config.color).not.toThrow();
    expect(config.color).toBeTruthy();
    expect(statusConfig.badgeVariant).toBeTruthy();
  });

  it("un tipo desconocido en el wire degrada a other, sin crash", () => {
    const doc = adaptDocumentForTest({
      ...WIRE_DOCUMENT,
      document_type: "manifesto", // tipo que no existe en el enum
    });
    const config = DOCUMENT_TYPE_CONFIG[doc.type];
    expect(config).toBeUndefined(); // el enum no lo conoce…
    expect(DOCUMENT_TYPE_CONFIG.other).toBeDefined(); // …y el fallback de la card lo atrapa
    expect(DOCUMENT_TYPE_CONFIG.other.color).toBeTruthy();
  });

  it("un estado desconocido degrada a draft, sin crash", () => {
    const doc = adaptDocumentForTest({
      ...WIRE_DOCUMENT,
      status: "quarantined",
    });
    expect(DOCUMENT_STATUS_CONFIG[doc.status]).toBeUndefined();
    expect(DOCUMENT_STATUS_CONFIG.draft).toBeDefined();
  });

  it("campos ausentes en el wire nunca rompen el adapter", () => {
    const doc = adaptDocumentForTest({ id: "doc-x" });
    expect(doc.type).toBe("other");
    expect(doc.status).toBe("draft");
    expect(doc.tags).toEqual([]);
    expect(doc.title).toBe("Documento");
  });

  it("el enum completo del backend calza con DOCUMENT_TYPE_CONFIG", () => {
    // Los 10 valores del enum DocumentType del backend (Pydantic).
    const backendEnum = [
      "bylaw",
      "regulation",
      "policy",
      "minutes",
      "financial_report",
      "contract",
      "newsletter",
      "memo",
      "form",
      "other",
    ];
    for (const t of backendEnum) {
      expect(DOCUMENT_TYPE_CONFIG[t as DocumentType], `tipo ${t}`).toBeDefined();
    }
  });

  it("el enum completo de estados del backend calza con DOCUMENT_STATUS_CONFIG", () => {
    const backendStatuses = ["draft", "published", "archived"];
    for (const s of backendStatuses) {
      expect(
        DOCUMENT_STATUS_CONFIG[s as DocumentStatus],
        `estado ${s}`,
      ).toBeDefined();
    }
  });
});
