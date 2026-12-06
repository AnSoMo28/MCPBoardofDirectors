// src/features/documents/hooks/adaptDocument.ts
// ═══════════════════════════════════════════════════════════
// Adapter wire→frontend para search_documents (G55 · fix 6).
//
// El backend envía el modelo Pydantic `Document` tal cual
// (document_type / access_level / uploaded_by / file_name); el
// frontend consume `Document` con type / access_roles / created_by.
// Este módulo normaliza UNA sola vez, en el hook — los componentes
// no conocen el wire.
//
// Exportado aparte del hook para que el test de contrato
// (documentsWireContract.test.ts) lo ejercite sin montar React.
// ═══════════════════════════════════════════════════════════

import type {
  Document,
  DocumentType,
  DocumentStatus,
} from "@/features/documents/types";

/** Shape que envía el backend por la red (model Document, snake_case). */
export interface DocumentWireItem {
  id: string;
  title?: string;
  file_name?: string;
  document_type?: string;
  category?: string;
  access_level?: string;
  status?: string;
  ingestion_status?: string;
  tags?: string[];
  chunk_count?: number;
  content_preview?: string;
  file_size_bytes?: number;
  page_count?: number;
  has_tables?: boolean;
  uploaded_by?: string;
  notes?: string;
  version?: number;
  created_at?: string;
  updated_at?: string;
}

/** Normaliza un documento del wire al contrato del frontend. */
export function adaptDocumentForTest(wire: DocumentWireItem): Document {
  return {
    id: wire.id,
    title: wire.title ?? wire.file_name ?? "Documento",
    type: (wire.document_type ?? "other") as DocumentType,
    category: wire.category ?? "other",
    description: wire.notes ?? undefined,
    file_url: undefined,
    content_preview: wire.content_preview ?? undefined,
    tags: wire.tags ?? [],
    created_by: wire.uploaded_by ?? "",
    created_at: wire.created_at ?? "",
    updated_at: wire.updated_at ?? "",
    version: wire.version ?? 1,
    status: (wire.status ?? "draft") as DocumentStatus,
    access_roles: [],
    file_size_bytes: wire.file_size_bytes ?? undefined,
    mime_type: undefined,
  };
}
