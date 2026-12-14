// src/shared/components/layout/BackToTop.tsx
// ═════════════════════════════════════════════════════════
// BackToTop — flecha de retorno inmediato (G66·D7)
//
// El propietario la pidió en TODAS las páginas: "la que me lleva de la
// parte de abajo de la página a la parte superior de manera inmediata
// cuando la toco". Vive en DashboardLayout: TODAS las rutas admin y
// mi-club pasan por él; el login no scrollea y no la necesita.
//
// Patrón: rec-back-to-top (G60·P5) elevado a componente compartido.
// Estética: castillo-modal-light (la familia del login — G66·D2).
//
// G67·D3 — el propietario reportó "tampoco agregaste la flecha": el
// componente SÍ existía y montaba, pero su umbral de 640px exigía
// bajar ~1.5 pantallas para que apareciera — en páginas cortas jamás
// llegaba a verse. Cura: umbral 320px (media pantalla: aparece al
// primer vistazo de scroll) + z-index 70 en el CSS.
//
// G68·D2 — TERCER reporte: "sigo sin ver la flechita". Causa raíz
// REAL encontrada esta ronda: estaba pintada en left:24 (esquina
// inferior IZQUIERDA), un rincón donde nadie mira y que además
// compite con overlays; el usuario la espera CERCA DEL CHAT ("puede
// estar cerca del de chat, menos llamativo, solo para facilidad").
// Cura: columna derecha — bottom: 96px (encima del FAB del chat,
// que vive en bottom:24 right:24), right: 24px, 44px, tono tenue
// (borde hairline, sin relleno) — discreta, como se pidió.
//
// G69·D1 — CUARTO reporte, dos defectos de la gorra UI/UX (§1.5):
// (a) "se pisa con el botón del chat": el gap de 16px no contaba
//     el pulse ring del FAB (inset −6px) ni su hover scale(1.06) —
//     visualmente se tocaban. bottom 96→104: gap real contra el
//     pulso (techo a 24+56+6+escala ≈ 88-90px).
// (b) "el aura que le colocaste no es circular": la clase heredada
//     castillo-modal-light trae un ::before con GRADIENTE LINEAL
//     horizontal de 2px (el gold-sweep de los headers de modal,
//     diseñado para PANELES RECTANGULARES) — sobre un botón redondo
//     se lee como una regla dorada sobre el círculo. Fuera esa
//     clase; el aura ahora es RADIAL y circular (§1.5.4: geometría
//     honesta — el aura abraza la forma REAL del elemento).
// ═══════════════════════════════════════════════════════════════

import { useEffect, useState } from "react";
import { ArrowUp } from "lucide-react";
import { Button } from "@/shared/components/ui";
import "./BackToTop.css";

const APPEAR_AFTER_PX = 320;

export function BackToTop() {
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    // G58·fixR3 — el scroll vive en el DOCUMENTO: window.scrollY es la fuente.
    // G67·D3 — umbral 320px: la flecha aparece a la media pantalla, no tras 640.
    const onScroll = () => setVisible(window.scrollY > APPEAR_AFTER_PX);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  if (!visible) return null;

  return (
    <Button
      type="button"
      variant="unstyled"
      className="back-to-top"
      aria-label="Volver al inicio de la página"
      onClick={() => window.scrollTo({ top: 0, behavior: "smooth" })}
    >
      <ArrowUp size={18} aria-hidden="true" />
    </Button>
  );
}
