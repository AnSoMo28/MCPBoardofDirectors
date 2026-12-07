/**
 * @hook usePulseRadar (Fase 25 · geometría UNIFICADA G57·fix18)
 * @module features/dashboard/hooks
 * @note Radar geometry calculation, arc path generation,
 *       node positioning, connector endpoints, timeline state.
 *
 *       G57·fix18 — EL DEFECTO ORIGINAL (medido en vivo en la
 *       pestaña El Pulso): TRES convenciones de ángulo convivían
 *       y cada subsistema leía la suya —
 *         · el ARCO pintado usaba dasharray 270° con
 *           rotate(225°): el trazo arrancaba en 315° y barría
 *           270° horario → terminaba en 225°;
 *         · el OFFSET-PATH de las gotas recorría
 *           arcPath(225°→315°): 90° horario — ¡exactamente el
 *           GAP izquierdo, no el arco visible!
 *         · scoreToAngle() usaba el arco COMPLEMENTARIO (90°)
 *           para ubicar el aterrizaje de la gota y el conector.
 *       Con score 50%: arco pintado terminando a 90°, gota
 *       orbitando el gap izquierdo, conector apuntando a otro
 *       punto — tres sitios del círculo para el MISMO score.
 *
 *       LA CONVENCIÓN ÚNICA (esta versión):
 *         · 0° = 12 en punto, sentido horario (SVG offset −90°).
 *         · Arco visible: startDeg 225° (abajo-izquierda) barre
 *           270° POR ENCIMA (225°→360°→315°). El gap de 90°
 *           queda abajo-derecha, donde viven conectores/labels.
 *         · La gota viaja por el MISMO camino que el arco pinta
 *           (mismo path), aterriza en scoreToAngle(score), y el
 *           conector sale de ese MISMO punto. Una sola fuente de
 *           verdad: pointAt / scoreToAngle / buildArcPath.
 */

import { useMemo } from "react";
import { useBreakpoint } from "@/shared/hooks/useBreakpoint";
import {
  RADAR_ARC,
  RADAR_DESKTOP,
  RADAR_TABLET,
  RADAR_MOBILE,
  RADAR_CONNECTOR,
  type RadarGeometry,
  type RadarRingData,
} from "../config/radar";

/* ═══════════════════════════════════════
   Types
   ═══════════════════════════════════════ */

export interface RingRenderData {
  id: string;
  label: string;
  score: number | null;
  /** Radius */
  r: number;
  /** Stroke width */
  strokeW: number;
  /** Full circumference */
  circumference: number;
  /** Arc length (270° portion) */
  arcLength: number;
  /** Stroke-dasharray for the arc: [arcLen, circumference - arcLen] */
  dashArray: string;
  /** Stroke-dashoffset to show X% of the arc */
  dashOffsetForScore: number;
  /** SVG path of the FULL visible arc (for offset-path node travel) */
  arcPath: string;
  /** Endpoint of the arc (where the drop lands) — in SVG coords */
  endPoint: { x: number; y: number };
  /** Connector end point (where label connects) */
  connectorEnd: { x: number; y: number };
  /** Start point of connector (on the arc at score position) */
  connectorStart: { x: number; y: number };
  /** Index (for stagger timing) */
  index: number;
}

export interface PulseRadarData {
  geometry: RadarGeometry;
  rings: RingRenderData[];
  hubRadius: number;
}

/* ═══════════════════════════════════════
   Geometría — UNA convención para todo
   ═══════════════════════════════════════ */

/** 0° = 12 en punto, sentido horario (SVG con offset −90°). */
function toRad(deg: number): number {
  return ((deg - 90) * Math.PI) / 180;
}

function pointAt(cx: number, cy: number, r: number, deg: number) {
  return {
    x: cx + r * Math.cos(toRad(deg)),
    y: cy + r * Math.sin(toRad(deg)),
  };
}

/** Barrido del arco visible en grados (270° con el config actual). */
function arcSpanDeg(): number {
  return Math.round(RADAR_ARC.arcFraction * 360);
}

/**
 * Ángulo donde un score (0-100) vive sobre el arco.
 * 0% → startDeg · 100% → startDeg + span, avanzando horario POR
 * ENCIMA (225° → 360° → 315°). Este es el punto donde el arco
 * pintado termina, la gota aterriza Y el conector sale — los
 * tres, el MISMO punto (antes cada uno lo calculaba distinto).
 */
function scoreToAngle(scorePct: number): number {
  return RADAR_ARC.startDeg + (scorePct / 100) * arcSpanDeg();
}

/**
 * Path del arco completo (para el offset-path de las gotas):
 * de startDeg barriendo `span` grados horario. Para 270° son DOS
 * arcos SVG encadenados (un solo 'A' no cubre >180°) unidos en el
 * punto intermedio — la forma correcta de dibujar 3/4 de círculo.
 */
function buildArcPath(
  cx: number,
  cy: number,
  r: number,
  startDeg: number,
  span: number,
): string {
  /* G59·fixP2 — el path debe medir EXACTAMENTE `span` grados:
     el navegador resuelve el offset-distance % sobre la longitud
     REAL del path. Con large-arc=1 en la segunda pierna, el arco
     'A' medía 360°-90°=270° ÉL SOLO (total 450°=1100px, no
     270°=660px) y la gota aterrizaba en otro cuadrante (medido:
     313px del centro con anillo r=140). Dos piernas de ≤180°
     con large-arc=0 SIEMPRE: cada 'A' es el arco menor y la suma
     da span exacto — validado: score 78.4 aterriza a r=140.00. */
  const firstLeg = Math.min(span, 180);
  const secondLeg = span - firstLeg;
  const p0 = pointAt(cx, cy, r, startDeg);
  const p1 = pointAt(cx, cy, r, startDeg + firstLeg);
  const p2 = pointAt(cx, cy, r, startDeg + span);
  let d = `M ${p0.x.toFixed(2)} ${p0.y.toFixed(2)} A ${r} ${r} 0 0 1 ${p1.x.toFixed(2)} ${p1.y.toFixed(2)}`;
  if (secondLeg > 0.01) {
    d += ` A ${r} ${r} 0 0 1 ${p2.x.toFixed(2)} ${p2.y.toFixed(2)}`;
  }
  return d;
}

/* ═══════════════════════════════════════
   Hook
   ═══════════════════════════════════════ */

export function usePulseRadar(
  ringsData: RadarRingData[],
  _centerScore: number | null,
): PulseRadarData {
  const { isMobile, isTablet } = useBreakpoint();

  const geometry = useMemo<RadarGeometry>(() => {
    if (isMobile) return RADAR_MOBILE;
    if (isTablet) return RADAR_TABLET;
    return RADAR_DESKTOP;
  }, [isMobile, isTablet]);

  const { cx, cy } = geometry;

  const rings = useMemo<RingRenderData[]>(() => {
    const span = arcSpanDeg();
    return ringsData
      .map((ring, index) => {
        const ringCfg = geometry.rings[index];
        if (!ringCfg) return null;

        const { r, stroke: strokeW } = ringCfg;
        const circumference = 2 * Math.PI * r;
        // Longitud del arco VISIBLE (el 75% del círculo)
        const arcLength = circumference * RADAR_ARC.arcFraction;
        const score = ring.score ?? 0;
        const scorePct = Math.max(0, Math.min(100, score));

        // El dasharray dibuja `arcLength` de trazo a partir del
        // rotate(startDeg) del grupo — el arco pinta de startDeg
        // hacia adelante EXACTAMENTE el camino de la gota.
        const dashArray = `${arcLength} ${circumference - arcLength}`;

        // Cuánto del arco esconder para el score: 100 → arco
        // completo · 0 → nada. El trazo visible TERMINA en
        // scoreToAngle(scorePct) — donde la gota aterriza y el
        // conector sale (misma convención, fix 18).
        const dashOffsetForScore = arcLength - (scorePct / 100) * arcLength;

        // El path de la gota: el MISMO arco que se pinta
        const path = buildArcPath(cx, cy, r, RADAR_ARC.startDeg, span);

        // Aterrizaje: el MISMO ángulo donde el arco visible
        // termina — arco, gota y conector convergen aquí.
        const scoreAngle = scoreToAngle(scorePct);
        const endPoint = pointAt(cx, cy, r, scoreAngle);

        const connectorStart = { ...endPoint };
        const connectorEnd = {
          x: endPoint.x + RADAR_CONNECTOR.extension + (isMobile ? 10 : 30),
          y: endPoint.y,
        };

        return {
          id: ring.id,
          label: ring.label,
          score: ring.score,
          r,
          strokeW,
          circumference,
          arcLength,
          dashArray,
          dashOffsetForScore,
          arcPath: path,
          endPoint,
          connectorStart,
          connectorEnd,
          index,
        };
      })
      .filter(Boolean) as RingRenderData[];
  }, [ringsData, geometry, cx, cy, isMobile]);

  return {
    geometry,
    rings,
    hubRadius: isMobile ? 22 : 28,
  };
}
