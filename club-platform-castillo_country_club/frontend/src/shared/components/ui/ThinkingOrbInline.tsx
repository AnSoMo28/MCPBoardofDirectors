// src/shared/components/ui/ThinkingOrbInline.tsx
// ═══════════════════════════════════════════════════════════
// SHARED UI — ThinkingOrb Inline (G64·fixA1c)
//
// @namespace ui-orb
// @keyframes 0 (canvas del paquete)
//
// El propietario: "me encantan estas animaciones — colocálas en todo
// lo que tenga inteligencia o implique esperar". Fuente verificada
// (H-12): libraries.dev/orbs — paquete WEB `thinking-orbs@0.3.2`
// (MIT, cero deps runtime, peer react >= 18). El puerto React Native
// del snippet original NO aplica: este frontend es React web.
//
// Envoltura de la casa sobre el paquete:
// + theme="dark" pineado (la app vive en dark; el paquete auto-detectaría)
// + estados en nuestro idioma con mapping a los 9 oficiales
// + aria-label descriptivo (el canvas del paquete es decorativo)
// ═══════════════════════════════════════════════════════════

import { ThinkingOrb } from "thinking-orbs";
import type { OrbState, OrbSize } from "thinking-orbs";

/** Estados de la casa → los 9 oficiales del paquete.
 *  (interno — sin export: react-refresh exige que el archivo solo exporte componentes) */
const ORB_STATE_MAP = {
  analizando: "working",
  buscando: "searching",
  resolviendo: "solving",
  escuchando: "listening",
  conectando: "connecting",
  tejiendo: "weaving",
  componiendo: "composing",
  respirando: "breathing",
  moldeando: "shaping",
} as const satisfies Record<string, OrbState>;

export type HouseOrbState = keyof typeof ORB_STATE_MAP;

const ARIA_BY_STATE: Record<HouseOrbState, string> = {
  analizando: "Animación: el sistema está trabajando",
  buscando: "Animación: el sistema está buscando datos",
  resolviendo: "Animación: el sistema está resolviendo",
  escuchando: "Animación: el sistema está escuchando",
  conectando: "Animación: el sistema está conectando fuentes",
  tejiendo: "Animación: el sistema está tejiendo el análisis",
  componiendo: "Animación: el sistema está componiendo el resultado",
  respirando: "Animación: el sistema está en espera activa",
  moldeando: "Animación: el sistema está moldeando la respuesta",
};

export interface ThinkingOrbInlineProps {
  /** Estado de la casa (en español); mapea al oficial del paquete. */
  state?: HouseOrbState;
  /** 64 (avatar) | 20 (inline) | 32 (intermedio, interpolado). */
  size?: OrbSize;
  /** Multiplicador de velocidad (default 1). */
  speed?: number;
  /** Congela la animación (default false). */
  paused?: boolean;
  /** Tinte de tinta opcional; por defecto la paleta del paquete en dark. */
  color?: string;
  className?: string;
}

export function ThinkingOrbInline({
  state = "analizando",
  size = 64,
  speed = 1,
  paused = false,
  color,
  className,
}: ThinkingOrbInlineProps) {
  return (
    <ThinkingOrb
      state={ORB_STATE_MAP[state]}
      size={size}
      theme="dark"
      speed={speed}
      paused={paused}
      color={color}
      className={className}
      aria-label={ARIA_BY_STATE[state]}
    />
  );
}
