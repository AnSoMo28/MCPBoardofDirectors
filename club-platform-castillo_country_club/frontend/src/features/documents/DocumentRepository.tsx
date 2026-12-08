/**
 * @component DocumentRepository (Fase 25 — REWRITE)
 * @namespace .glass-docs
 * @depends useDocumentSearch, DocumentCard, TypeChip, DocumentCardSkeleton,
 *          DocumentRepository.css
 * @note Full rewrite from 380-line monolith to orchestrator with hook + 3 sub-components.
 *       URL sync, Ctrl+K shortcut, sort, "load more" pagination,
 *       CSS co-locado, card keyboard nav.
 *       Backward-compatible: same default export, same route.
 * @import import './DocumentRepository.css';
 */

import { AnimatePresence } from "framer-motion";
import {
  Search,
  X,
  AlertCircle,
  FileText,
} from "lucide-react";
import { PageContainer } from "@/shared/components/layout/PageContainer";
import { Button } from "@/shared/components/ui/Button";
import { EmptyState } from "@/shared/components/ui";
import { FilterDropdown } from "@/shared/components/ui/FilterDropdown";
import { cn } from "@/shared/lib/utils";
import { useReducedMotion } from "@/shared/hooks/useReducedMotion";
import { DOCUMENT_TYPE_CONFIG } from "@/features/documents/types";
import type { DocumentType } from "@/features/documents/types";
import { useDocumentSearch } from "./hooks/useDocumentSearch";
import { TypeChip } from "./docs/TypeChip";
import { DocumentCard } from "./docs/DocumentCard";
import { DocumentCardSkeleton } from "./docs/DocumentCardSkeleton";
import "./DocumentRepository.css";
// G60·P7 — upload real: ingest_document existía en mock y backend
// pero NINGUNA UI lo invocaba (0 file inputs en la página).
import { useRef, useState } from "react";
import { UploadCloud, FilePlus2, CheckCircle2 } from "lucide-react";
// G60 — X-06: mutaciones MCP por el hook canonizado (NO callMCPTool directo)
import { useMCPMutation } from "@/shared/hooks/useMCPQuery";

/* ═══════════════════════════════════════
   Constants
   ═══════════════════════════════════════ */

const ALL_TYPES = Object.keys(DOCUMENT_TYPE_CONFIG) as DocumentType[];

const SORT_OPTIONS = [
  { value: "relevance", label: "Relevancia" },
  { value: "date", label: "Más recientes" },
  { value: "type", label: "Tipo" },
] as const;

/* ═══════════════════════════════════════
   Component
   ═══════════════════════════════════════ */

// ═════════════════════════════════════════════════════════════
// G60·P7 — DocUploader: subir documentos al repositorio
// (PDF/DOCX/TXT/MD/CSV/XLSX — ingest_document del agente
// document_intelligence; contracts van a HITL según el backend)
// ═════════════════════════════════════════════════════════════
const UPLOAD_ACCEPT = ".pdf,.docx,.doc,.txt,.md,.csv,.xlsx,.xls,.png,.jpg";

function DocUploader({ onIngested }: { onIngested?: () => void }) {
  const fileRef = useRef<HTMLInputElement>(null);
  const [message, setMessage] = useState("");
  const [dragOver, setDragOver] = useState(false);

  const ingestMutation = useMCPMutation<
    { status?: string; message?: string },
    { filename: string; document_type: string; title: string; size_bytes: number; preview: string }
  >("document_intelligence", "ingest_document");

  const status = ingestMutation.isPending
    ? "uploading"
    : ingestMutation.isSuccess ? "done" : ingestMutation.isError ? "error" : "idle";

  const ingest = (file: File) => {
    setMessage(`Ingresando "${file.name}"…`);
    file.text().catch(() => "").then((text) => {
      ingestMutation.mutate(
        {
          filename: file.name,
          document_type: file.name.split(".").pop() ?? "txt",
          title: file.name.replace(/\.[^.]+$/, ""),
          size_bytes: file.size,
          preview: text.slice(0, 2000),
        },
        {
          onSuccess: (res) => {
            setMessage(res?.message ?? `"${file.name}" ingresado al repositorio.`);
            onIngested?.();
          },
          onError: (err) => {
            setMessage(err instanceof Error ? err.message : "Error al ingresar el documento.");
          },
        },
      );
    });
  };

  return (
    <section
      className={`glass-docs__uploader${dragOver ? " glass-docs__uploader--drag" : ""}`}
      aria-label="Subir documento al repositorio"
      onDragOver={(e) => { e.preventDefault(); setDragOver(true); }}
      onDragLeave={() => setDragOver(false)}
      onDrop={(e) => {
        e.preventDefault();
        setDragOver(false);
        const file = e.dataTransfer.files?.[0];
        if (file) ingest(file);
      }}
    >
      <input
        ref={fileRef}
        type="file"
        accept={UPLOAD_ACCEPT}
        className="glass-docs__uploader-input"
        onChange={(e) => {
          const file = e.target.files?.[0];
          if (file) ingest(file);
          e.target.value = "";
        }}
      />
      {/* G60.1 — botón crudo migrado a Button variant="unstyled"
          (check 4 del verifier, lección run #129): passthrough B5, DOM
          y estilos del feature glass-docs__uploader-btn intactos */}
      <Button
        type="button"
        variant="unstyled"
        className="glass-docs__uploader-btn"
        onClick={() => fileRef.current?.click()}
        disabled={status === "uploading"}
      >
        {status === "done" ? <CheckCircle2 size={16} aria-hidden="true" />
          : status === "error" ? <AlertCircle size={16} aria-hidden="true" />
          : <UploadCloud size={16} aria-hidden="true" />}
        <span>{status === "uploading" ? "Ingresando…" : "Subir documento"}</span>
        <FilePlus2 size={14} className="glass-docs__uploader-hint" aria-hidden="true" />
      </Button>
      <span className="glass-docs__uploader-note">
        PDF · DOCX · TXT · MD · CSV · XLSX · PNG/JPG — o arrastrá el archivo aquí
      </span>
      {message && (
        <p
          className={`glass-docs__uploader-msg glass-docs__uploader-msg--${status === "error" ? "error" : "ok"}`}
          role="status"
        >
          {message}
        </p>
      )}
    </section>
  );
}

export function DocumentRepository() {
  const doc = useDocumentSearch();
  const reducedMotion = useReducedMotion();

  /* ── Filter options from config ── */
  const filterOptions = ALL_TYPES.map((type) => ({
    value: type,
    label: DOCUMENT_TYPE_CONFIG[type].label,
    color: DOCUMENT_TYPE_CONFIG[type].color,
  }));

  return (
    <PageContainer
      title="Documentación del Club"
      subtitle="Base de conocimiento central del Castillo Country Club"
      breadcrumbs={[
        { label: "Dashboard", href: "/admin/dashboard" },
        { label: "Documentación" },
      ]}
    >
      <DocUploader onIngested={() => doc.loadMore()} />
      {/* ── Search bar ── */}
      <div
        className="glass-docs__search"
        role="search"
        aria-label="Buscar documentos"
      >
        <label htmlFor="doc-search" className="sr-only">
          Buscar documentos
        </label>
        <Search className="glass-docs__search-icon" />
        <input
          ref={doc.searchRef}
          id="doc-search"
          type="text"
          value={doc.searchInput}
          onChange={(e) => doc.setSearchInput(e.target.value)}
          placeholder="Buscar en la documentación del club..."
          className="glass-docs__search-input"
        />
        {!doc.searchInput && (
          <span className="glass-docs__search-hint" aria-hidden="true">
            ⌘K
          </span>
        )}
        {doc.searchInput && (
          <Button
            variant="unstyled"
            type="button"
            onClick={() => doc.setSearchInput("")}
            className="glass-docs__search-clear"
            aria-label="Limpiar búsqueda"
          >
            <X size={18} />
          </Button>
        )}
      </div>

      {/* ── Filter bar ── */}
      <div className="glass-docs__filters">
        <FilterDropdown
          label="Tipo de documento"
          selected={doc.activeTypes}
          options={filterOptions}
          onChange={doc.setActiveTypes}
          multiple
          clearLabel="Todos los tipos"
        />

        {/* Sort */}
        <select
          className="glass-docs__sort-select"
          value={doc.sortField}
          onChange={(e) =>
            doc.setSortField(
              e.target.value as "relevance" | "date" | "type",
            )
          }
          aria-label="Ordenar resultados"
        >
          {SORT_OPTIONS.map((opt) => (
            <option key={opt.value} value={opt.value}>
              {opt.label}
            </option>
          ))}
        </select>

        {/* Selected type chips */}
        <AnimatePresence>
          {doc.activeTypes.map((type) => (
            <TypeChip
              key={type}
              type={type as DocumentType}
              onRemove={() => doc.removeType(type)}
              reducedMotion={reducedMotion}
            />
          ))}
        </AnimatePresence>

        {doc.activeTypes.length > 0 && (
          <Button
            variant="unstyled"
            type="button"
            onClick={doc.clearTypes}
            className="glass-docs__clear-all"
          >
            Limpiar
          </Button>
        )}
      </div>

      {/* ── Results summary ── */}
      {doc.total > 0 && (
        <div className="glass-docs__summary">
          <span className="glass-docs__summary-count">{doc.total}</span>
          {doc.total === 1 ? "documento" : "documentos"}
          {doc.searchInput && (
            <>
              {" "}
              para{" "}
              <span className="glass-docs__summary-query">
                &ldquo;{doc.searchInput}&rdquo;
              </span>
            </>
          )}
        </div>
      )}

      {/* ── Error ── */}
      {doc.error && !doc.results.length && (
        <EmptyState
          icon={
            <AlertCircle className="w-8 h-8 text-[var(--color-rose-400)]" />
          }
          title="Error al buscar"
          description="No se pudo conectar con el servidor de documentos. Intentá de nuevo."
          action={
            <Button
              variant="secondary"
              onClick={() => window.location.reload()}
              icon={<Search className="w-4 h-4" />}
            >
              Reintentar
            </Button>
          }
        />
      )}

      {/* ── Loading ── */}
      {doc.isLoading && (
        <div className="glass-docs__grid">
          {Array.from({ length: 6 }).map((_, i) => (
            <DocumentCardSkeleton key={i} />
          ))}
        </div>
      )}

      {/* ── Results grid ── */}
      {!doc.isLoading && doc.results.length > 0 && (
        <>
          <div
            className={cn(
              "glass-docs__grid",
              doc.isFetching && "glass-docs__grid--fetching",
            )}
          >
            {doc.results.map((result, index) => (
              <DocumentCard
                key={result.document.id}
                result={result}
                index={index}
                reducedMotion={reducedMotion}
              />
            ))}
          </div>

          {/* ── Load more ── */}
          {doc.hasMore && (
            <div className="glass-docs__load-more">
              <Button
                variant="unstyled"
                type="button"
                className="glass-docs__load-more-btn"
                onClick={doc.loadMore}
              >
                Ver más ({doc.total - doc.results.length} documentos
                restantes)
              </Button>
            </div>
          )}
        </>
      )}

      {/* ── Empty ── */}
      {!doc.isLoading &&
        !doc.error &&
        doc.results.length === 0 &&
        !doc.isFetching && (
          <EmptyState
            icon={<FileText className="w-8 h-8" />}
            title="Sin resultados"
            description={
              doc.searchInput
                ? `No se encontraron documentos para "${doc.searchInput}". Probá con otros términos.`
                : "Aún no hay documentos cargados en el sistema."
            }
            action={
              doc.searchInput ? (
                <Button
                  variant="secondary"
                  onClick={() => {
                    doc.setSearchInput("");
                    doc.clearTypes();
                  }}
                  icon={<X className="w-4 h-4" />}
                >
                  Limpiar filtros
                </Button>
              ) : undefined
            }
          />
        )}
    </PageContainer>
  );
}

export default DocumentRepository;