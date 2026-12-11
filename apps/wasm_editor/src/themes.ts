import type * as Monaco from "monaco-editor/editor/editor.api.js";

// Keep these values equal to the custom properties in style.css.
type Palette = {
  paper: string;
  sheet: string;
  ink: string;
  muted: string;
  faint: string;
  rule: string;
  accent: string;
  error: string;
  warning: string;
  selection: string;
  literal: string;
  hole: string;
};

const day: Palette = {
  paper: "#f4f2eb",
  sheet: "#fbfaf6",
  ink: "#1d1c1a",
  muted: "#5c5850",
  faint: "#716c61",
  rule: "#e3dfd4",
  accent: "#25407a",
  error: "#a3271d",
  warning: "#7d5700",
  selection: "#dbe2ee",
  literal: "#87490f",
  hole: "#2b6643",
};

const night: Palette = {
  paper: "#161513",
  sheet: "#1b1a17",
  ink: "#e6e1d6",
  muted: "#a7a194",
  faint: "#8c8679",
  rule: "#2e2c28",
  accent: "#9fb6e2",
  error: "#ee9283",
  warning: "#d8b46c",
  selection: "#2d3a52",
  literal: "#d8a66d",
  hole: "#93c9a5",
};

export type Scheme = "light" | "dark";

export const editorThemes: Record<Scheme, string> = { light: "agx-day", dark: "agx-night" };

const bare = (hex: string) => hex.slice(1);

function theme(base: "vs" | "vs-dark", p: Palette): Monaco.editor.IStandaloneThemeData {
  const none = "#00000000";
  return {
    base,
    inherit: false,
    rules: [
      { token: "", foreground: bare(p.ink), background: bare(p.sheet) },
      { token: "identifier", foreground: bare(p.ink) },
      { token: "keyword", foreground: bare(p.accent) },
      { token: "keyword.sort", foreground: bare(p.accent) },
      { token: "operator.reserved", foreground: bare(p.muted) },
      { token: "delimiter", foreground: bare(p.muted) },
      { token: "delimiter.bracket", foreground: bare(p.muted) },
      { token: "comment", foreground: bare(p.faint) },
      { token: "pragma", foreground: bare(p.faint) },
      { token: "hole", foreground: bare(p.hole) },
      { token: "number", foreground: bare(p.literal) },
      { token: "string", foreground: bare(p.literal) },
      { token: "string.char", foreground: bare(p.literal) },
      { token: "string.escape", foreground: bare(p.literal) },
    ],
    colors: {
      foreground: p.ink,
      focusBorder: p.accent,
      "editor.background": p.sheet,
      "editor.foreground": p.ink,
      "editor.lineHighlightBackground": `${p.paper}`,
      "editor.lineHighlightBorder": none,
      "editor.selectionBackground": p.selection,
      "editor.inactiveSelectionBackground": `${p.selection}aa`,
      "editor.selectionHighlightBackground": `${p.selection}88`,
      "editor.wordHighlightBackground": `${p.selection}66`,
      "editor.wordHighlightStrongBackground": `${p.selection}88`,
      "editor.findMatchBackground": `${p.selection}`,
      "editor.findMatchHighlightBackground": `${p.selection}88`,
      "editorCursor.foreground": p.ink,
      "editorLineNumber.foreground": p.faint,
      "editorLineNumber.activeForeground": p.ink,
      "editorIndentGuide.background1": none,
      "editorIndentGuide.activeBackground1": none,
      "editorWhitespace.foreground": p.rule,
      "editorBracketMatch.background": `${p.selection}88`,
      "editorBracketMatch.border": none,
      ...Object.fromEntries(
        [1, 2, 3, 4, 5, 6].map((level) => [`editorBracketHighlight.foreground${level}`, p.muted]),
      ),
      "editorBracketHighlight.unexpectedBracket.foreground": p.error,
      "editorError.foreground": p.error,
      "editorWarning.foreground": p.warning,
      "editorInfo.foreground": p.accent,
      "editorOverviewRuler.border": none,
      "editorOverviewRuler.errorForeground": p.error,
      "editorOverviewRuler.warningForeground": p.warning,
      "editorGutter.background": p.sheet,
      "editorWidget.background": p.paper,
      "editorWidget.foreground": p.ink,
      "editorWidget.border": p.rule,
      "editorHoverWidget.background": p.paper,
      "editorHoverWidget.border": p.rule,
      "editorMarkerNavigation.background": p.paper,
      "editorMarkerNavigationError.background": p.error,
      "editorMarkerNavigationError.headerBackground": `${p.error}14`,
      "editorMarkerNavigationWarning.background": p.warning,
      "editorMarkerNavigationWarning.headerBackground": `${p.warning}14`,
      "peekViewTitle.background": p.paper,
      "input.background": p.sheet,
      "input.border": p.rule,
      "list.hoverBackground": p.paper,
      "list.activeSelectionBackground": p.selection,
      "list.activeSelectionForeground": p.ink,
      "scrollbar.shadow": none,
      "scrollbarSlider.background": `${p.faint}33`,
      "scrollbarSlider.hoverBackground": `${p.faint}55`,
      "scrollbarSlider.activeBackground": `${p.faint}77`,
      "widget.shadow": none,
    },
  };
}

export function defineThemes(monaco: typeof Monaco) {
  monaco.editor.defineTheme(editorThemes.light, theme("vs", day));
  monaco.editor.defineTheme(editorThemes.dark, theme("vs-dark", night));
}
