/**
 * Fase 2.5 (Q-FE-05 · ADR-0028) — regression suite de los checks G-*.
 *
 * El guardian que lee el MISMO gobierno: 12 checks nuevos (a11y BD-7 +
 * print + gobierno-consumido). Esta suite blinda los DETECTORES: cada
 * check caza lo que debe y no lo que no (los falsos positivos de la
 * iteración inicial — spans decorativos aria-hidden, interiores de
 * <output aria-live>, pantallas sin <details> — quedan como casos de
 * regresión explícitos).
 *
 * El guardian corre bajo tsconfig.node.json con main-guard por
 * import.meta.url — importarlo como librería NO dispara el CLI.
 */
import { resolve } from "node:path";
import { beforeAll, describe, expect, it } from "vitest";

type CheckDefLike = {
  key: string;
  keys: readonly string[];
  appliesTo: (ctx: unknown) => boolean;
  run: (ctx: unknown) => readonly { rule: string; message: string }[];
};

type GuardianLib = {
  sha256Texto: (texto: string) => string;
  checkGA11Y01_TableCaption: CheckDefLike;
  checkGA11Y02_ThScope: CheckDefLike;
  checkGA11Y03_BadgeLive: CheckDefLike;
  checkGA11Y04_ImgAlt: CheckDefLike;
  checkGA11Y05_AriaUnique: CheckDefLike;
  checkGA11Y06_IconButtonName: CheckDefLike;
  checkGPRINT01_PrintBlock: CheckDefLike;
  checkGPRINT02_DetailsOpen: CheckDefLike;
  checkGPRINT03_StickyRelease: CheckDefLike;
  checkGGov01_ContractSingleSource: CheckDefLike;
  checkGGov02_EstadoGuardianLiteral: CheckDefLike;
};

let g: GuardianLib;

/** El árbol REAL del repo — los checks G-PRINT son tree-aware (leen el
 *  dir components/ para saber si la pantalla usa <details>); un root
 *  falso haría readdirSync fallar y el check saltarse en silencio. */
const ROOT_REAL = resolve(__dirname, "../..");

/** Un CheckContext mínimo — solo lo que los checks G-* leen. */
function ctx(
  relPath: string,
  content: string,
  root: string = "/repo/club-platform-castillo_country_club/frontend",
): {
  root: string;
  absPath: string;
  relPath: string;
  content: string;
  lines: readonly string[];
  ext: "ts" | "tsx" | "css";
  isFeature: boolean;
  isShared: boolean;
  featureId: string | null;
  lineOf: (i: number) => number;
} {
  return {
    root,
    absPath: `/repo/club-platform-castillo_country_club/frontend/${relPath}`,
    relPath,
    content,
    lines: content.split("\n"),
    ext: relPath.endsWith(".css") ? "css" : relPath.endsWith(".tsx") ? "tsx" : "ts",
    isFeature: true,
    isShared: false,
    featureId: "trust",
    lineOf: (i: number) => content.slice(0, i).split("\n").length,
  };
}

const PAGINA = "src/features/trust/components/Badge.tsx";
const PAGINA_PRUEBAS = "src/features/trust/pruebas/components/X.tsx";
const FUERA = "src/features/events/components/Evento.tsx";

beforeAll(async () => {
  g = (await import("../architecture-guardian")) as unknown as GuardianLib;
});

describe("G-A11Y-01 · caption en tablas densas", () => {
  it("flaggea <table> sin <caption>", () => {
    const v = g.checkGA11Y01_TableCaption.run(
      ctx(PAGINA, "<table className=\"t\"><thead></thead></table>"),
    );
    expect(v).toHaveLength(1);
    expect(v[0].rule).toBe("G-A11Y-01");
  });

  it("pasa con caption (patrón TablaAsr)", () => {
    const v = g.checkGA11Y01_TableCaption.run(
      ctx(PAGINA, "<table><caption className=\"t__caption\">ASR</caption><thead></thead></table>"),
    );
    expect(v).toHaveLength(0);
  });

  it("NO aplica fuera de features/trust/", () => {
    const ok = g.checkGA11Y01_TableCaption.appliesTo(ctx(FUERA, "<table></table>"));
    expect(ok).toBe(false);
  });
});

describe("G-A11Y-02 · scope en th", () => {
  it("flaggea <th> sin scope, pasa con scope=row", () => {
    const mal = g.checkGA11Y02_ThScope.run(ctx(PAGINA, "<th>Vector</th>"));
    const bien = g.checkGA11Y02_ThScope.run(ctx(PAGINA, '<th scope="row">Vector</th>'));
    expect(mal).toHaveLength(1);
    expect(bien).toHaveLength(0);
  });
});

describe("G-A11Y-03 · badges con live region (los falsos positivos cazados)", () => {
  it("flaggea badge dinámico de nivel superior sin live", () => {
    const v = g.checkGA11Y03_BadgeLive.run(
      ctx(PAGINA, '<span className="badge-estado">{estado}</span>'),
    );
    expect(v).toHaveLength(1);
  });

  it("NO flaggea span decorativo con aria-hidden (el sello ✓ del patrón de casa)", () => {
    const v = g.checkGA11Y03_BadgeLive.run(
      ctx(PAGINA, '<span className="badge__sello" aria-hidden="true">{verde ? "✓" : "!"}</span>'),
    );
    expect(v).toHaveLength(0);
  });

  it("NO flaggea interiores de <output aria-live> (multilínea — la lección)", () => {
    const tsx = [
      "<output",
      '  className={`pruebas-badge ${verde}`}',
      '  aria-live="polite"',
      ">",
      '  <span className="pruebas-badge__sello" aria-hidden="true">✓</span>',
      "  </output>",
    ].join("\n");
    const v = g.checkGA11Y03_BadgeLive.run(ctx(PAGINA_PRUEBAS, tsx));
    expect(v).toHaveLength(0);
  });

  it("NO flaggea interiores de <ul aria-live> (acta de guardianes)", () => {
    const tsx = [
      '<ul className="trust-checklist" role="list" aria-live="polite">',
      '  <li><span className="trust-checklist__estado">{ETIQUETA[g.estado]}</span></li>',
      "</ul>",
    ].join("\n");
    const v = g.checkGA11Y03_BadgeLive.run(ctx(PAGINA, tsx));
    expect(v).toHaveLength(0);
  });
});

describe("G-A11Y-04 · img con alt", () => {
  it("flaggea <img> sin alt, pasa con alt=\"\"", () => {
    const mal = g.checkGA11Y04_ImgAlt.run(ctx(PAGINA, '<img src="sello.png" />'));
    const bien = g.checkGA11Y04_ImgAlt.run(ctx(PAGINA, '<img src="sello.png" alt="" />'));
    expect(mal).toHaveLength(1);
    expect(bien).toHaveLength(0);
  });
});

describe("G-A11Y-05 · aria-label único por pantalla", () => {
  it("flaggea el SEGUNDO uso del mismo label, no el primero", () => {
    const tsx = [
      '<button aria-label="Copiar recibo">a</button>',
      '<button aria-label="Copiar recibo">b</button>',
    ].join("\n");
    const v = g.checkGA11Y05_AriaUnique.run(ctx(PAGINA, tsx));
    expect(v).toHaveLength(1);
  });
});

describe("G-A11Y-06 · botón icono con nombre", () => {
  it("flaggea botón sin texto ni aria-label; pasa con aria-label", () => {
    const mal = g.checkGA11Y06_IconButtonName.run(ctx(PAGINA, "<button><IconCopy /></button>"));
    const bien = g.checkGA11Y06_IconButtonName.run(
      ctx(PAGINA, '<button aria-label="Copiar recibo"><IconCopy /></button>'),
    );
    expect(mal).toHaveLength(1);
    expect(bien).toHaveLength(0);
  });
});

describe("G-PRINT-01/02 · actas imprimibles", () => {
  it("PRINT-01 flaggea Page.css sin @media print", () => {
    const v = g.checkGPRINT01_PrintBlock.run(
      ctx("src/features/trust/TrustPage.css", ".trust-page { padding: 0; }"),
    );
    expect(v).toHaveLength(1);
  });

  it("PRINT-01 NO aplica a css de componentes", () => {
    const ok = g.checkGPRINT01_PrintBlock.appliesTo(
      ctx("src/features/trust/components/TrustBadge.css", ".x{}"),
    );
    expect(ok).toBe(false);
  });

  it("PRINT-02 exige details-open SOLO cuando la pantalla usa details (tree-aware)", () => {
    // sin @media print: PRINT-01 es el dueño del caso — PRINT-02 no duplica
    const sinPrint = g.checkGPRINT02_DetailsOpen.run(
      ctx("src/features/trust/TrustPage.css", ".x{}"),
    );
    expect(sinPrint).toHaveLength(0);
  });
});

describe("G-GOV-01/02 · una sola fuente del gobierno", () => {
  it("GOV-01 flaggea el contrato re-declarado fuera de types.ts", () => {
    const v = g.checkGGov01_ContractSingleSource.run(
      ctx(PAGINA, "export interface PanelConfianza { x: 1 }"),
    );
    expect(v).toHaveLength(1);
  });

  it("GOV-01 NO flaggea types.ts mismo", () => {
    const v = g.checkGGov01_ContractSingleSource.run(
      ctx("src/features/trust/types.ts", "export interface PanelConfianza { x: 1 }"),
    );
    expect(v).toHaveLength(0);
  });

  it("GOV-02 flaggea la unión de estados re-declarada localmente", () => {
    const v = g.checkGGov02_EstadoGuardianLiteral.run(
      ctx(PAGINA, 'type EstadoLocal = "verde" | "deny" | "error";'),
    );
    expect(v).toHaveLength(1);
  });
});

describe("sha256Texto · paridad CRLF/LF con el guardian Python (H-14, el caso Windows)", () => {
  it("CRLF y LF producen el MISMO sha (golden: sha256 de 'hola mundo\\n')", () => {
    // El guardian Python lee con read_text() — universal newlines: un
    // checkout core.autocrlf=true (Git-for-Windows default) materializa
    // CRLF y el índice-ley sella LF. Sin normalización, el veredicto
    // del guardian TS difería del Python SOLO en el host Windows.
    // Golden independiente del runtime: python3 -c "import hashlib;
    // print(hashlib.sha256('hola mundo\n'.encode()).hexdigest())"
    const GOLDEN = "41d85e0b52944ee2917adfd73a2b7ce3d3c8368533a75e54db881fac6c9ad176";
    expect(g.sha256Texto("hola mundo\n")).toBe(GOLDEN);
    expect(g.sha256Texto("hola mundo\r\n")).toBe(GOLDEN);
    // el \r suelto NO se normaliza (igual que Python universal newlines)
    expect(g.sha256Texto("hola mundo\r\n") === g.sha256Texto("hola mundo\r")).toBe(false);
  });
});

describe("G-PRINT-02 · el detector del patrón details-abierto REAL (v4.2.1)", () => {
  // La v1 aceptaba 'details[open]' — un selector inerte para un details
  // CERRADO: no des-oculta nada. El detector exige el patrón de la casa:
  // summary oculto + hijos display:block + content-visibility:visible
  // (Chrome 131+ oculta vía ::details-content).
  const PATRON_CASA = [
    "@media print {",
    "  details.recibo-merkle > summary {",
    "    display: none;",
    "  }",
    "  details.recibo-merkle > *:not(summary) {",
    "    display: block;",
    "    content-visibility: visible;",
    "  }",
    "}",
  ].join("\n");

  it("ACEPTA el patrón de la casa (PruebasPage.css real)", () => {
    const v = g.checkGPRINT02_DetailsOpen.run(
      ctx("src/features/trust/pruebas/PruebasPage.css", PATRON_CASA, ROOT_REAL),
    );
    expect(v).toHaveLength(0);
  });

  it("RECHAZA el display:revert de la v1 (no des-oculta un details cerrado)", () => {
    const v1 = [
      "@media print {",
      "  details.recibo-merkle > summary { display: none; }",
      "  details.recibo-merkle > *:not(summary) { display: revert; }",
      "}",
    ].join("\n");
    const v = g.checkGPRINT02_DetailsOpen.run(
      ctx("src/features/trust/pruebas/PruebasPage.css", v1, ROOT_REAL),
    );
    expect(v).toHaveLength(1);
    expect(v[0].rule).toBe("G-PRINT-02");
  });

  it("aplica a PruebasPage.css y CostosPage.css (CamelCase — el bug /i de v1)", () => {
    expect(
      g.checkGPRINT02_DetailsOpen.appliesTo(ctx("src/features/trust/pruebas/PruebasPage.css", "")),
    ).toBe(true);
    expect(
      g.checkGPRINT02_DetailsOpen.appliesTo(ctx("src/features/trust/costos/CostosPage.css", "")),
    ).toBe(true);
    expect(
      g.checkGPRINT02_DetailsOpen.appliesTo(ctx("src/features/trust/components/TrustBadge.css", "")),
    ).toBe(false);
  });
});
