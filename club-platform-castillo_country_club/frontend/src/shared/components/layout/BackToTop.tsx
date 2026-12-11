// src/shared/components/layout/BackToTop.tsx
// ═══════════════════════════════════════════════════════════
// BackToTop — flecha de retorno inmediato (G66·D7)
//
// El propietario la pidió en TODAS las páginas: "la que me lleva de la
// parte de abajo de la página a la parte superior de manera inmediata
// cuando la toco". Vive en DashboardLayout: TODAS las rutas admin y
// mi-club pasan por él; el login no scrollea y no la necesita.
//
// Patrón: rec-back-to-top (G60·P5) elevado a componente compartido.
// Estética: castillo-modal-light (la familia del login — G66·D2).
// ═══════════════════════════════════════════════════════════

import { useEffect, useState } from "react";
import { ArrowUp } from "lucide-react";
import { Button } from "@/shared/components/ui";
import "./BackToTop.css";

export function BackToTop() {
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    // G58·fixR3 — el scroll vive en el DOCUMENTO: window.scrollY es la fuente.
    const onScroll = () => setVisible(window.scrollY > 640);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  if (!visible) return null;

  return (
    <Button
      type="button"
      variant="unstyled"
      className="back-to-top castillo-modal-light"
      aria-label="Volver al inicio de la página"
      onClick={() => window.scrollTo({ top: 0, behavior: "smooth" })}
    >
      <ArrowUp size={18} aria-hidden="true" />
    </Button>
  );
}
