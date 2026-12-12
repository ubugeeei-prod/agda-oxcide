import * as monaco from "monaco-editor/editor/editor.api.js";
import "monaco-editor/editor/contrib/gotoSymbol/browser/goToCommands.js";
import "monaco-editor/editor/contrib/gotoSymbol/browser/link/goToDefinitionAtPosition.js";
import "monaco-editor/editor/contrib/hover/browser/hoverContribution.js";
import "monaco-editor/editor/contrib/suggest/browser/suggestController.js";
import EditorWorker from "monaco-editor/editor/editor.worker.js?worker";
import { registerAgda } from "./agda_language";
import type { Diagnostic } from "./checker";
import { connectDocumentNavigation } from "./document_navigation";
import { translate } from "./input_method";
import { defineTheme, editorTheme } from "./themes";

export type Range = Diagnostic["range"];

const severities = [
  monaco.MarkerSeverity.Error,
  monaco.MarkerSeverity.Warning,
  monaco.MarkerSeverity.Info,
  monaco.MarkerSeverity.Hint,
];

// The design's code face: IBM Plex Mono, with JuliaMono for mathematical
// symbols, at 16/27 without ligatures. The faces load from the design CSS.
const fontFamily = '"IBM Plex Mono", JuliaMono, "DejaVu Sans Mono", monospace';

export function createAgdaEditor(
  container: HTMLElement,
  overlays: HTMLElement,
  source: string,
  onBackStateChange: (canGoBack: boolean) => void,
) {
  globalThis.MonacoEnvironment = { getWorker: () => new EditorWorker() };
  registerAgda(monaco);
  defineTheme(monaco);

  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const narrow = window.matchMedia("(max-width: 820px)");
  const model = monaco.editor.createModel(source, "agda", monaco.Uri.parse("file:///Example.agda"));
  const navigation = connectDocumentNavigation(model);
  const editor = monaco.editor.create(container, {
    model,
    ariaLabel: "Agda source",
    automaticLayout: true,
    bracketPairColorization: { enabled: false },
    cursorBlinking: reducedMotion ? "solid" : "blink",
    editContext: !window.matchMedia("(pointer: coarse)").matches,
    folding: false,
    fixedOverflowWidgets: true,
    overflowWidgetsDomNode: overlays,
    fontFamily,
    fontLigatures: false,
    fontSize: 16,
    guides: { indentation: false },
    hideCursorInOverviewRuler: true,
    letterSpacing: 0,
    // With the pane's inset, the numbers end 44px in and the code starts at
    // 64px, the left edge of the heading above.
    lineDecorationsWidth: narrow.matches ? 12 : 20,
    lineHeight: narrow.matches ? 24 : 27,
    lineNumbersMinChars: narrow.matches ? 2 : 4,
    minimap: { enabled: false },
    overviewRulerBorder: false,
    overviewRulerLanes: 0,
    padding: { top: 14, bottom: 42 },
    quickSuggestions: { other: true, comments: false, strings: false },
    wordBasedSuggestions: "off",
    // The current line shows in its number, not as a band over the stone.
    renderLineHighlight: "none",
    scrollBeyondLastLine: false,
    scrollbar: { useShadows: false, verticalScrollbarSize: 6, horizontalScrollbarSize: 6 },
    theme: editorTheme,
    smoothScrolling: !reducedMotion,
    stickyScroll: { enabled: false },
    // Agda source is meant to contain these characters.
    unicodeHighlight: { ambiguousCharacters: false, nonBasicASCII: false },
    wordWrap: narrow.matches ? "on" : "off",
  });
  narrow.addEventListener("change", ({ matches }) => {
    editor.updateOptions({
      lineDecorationsWidth: matches ? 12 : 20,
      lineHeight: matches ? 24 : 27,
      lineNumbersMinChars: matches ? 2 : 4,
      wordWrap: matches ? "on" : "off",
    });
  });
  bindInputMethod(editor, model);

  let previous: monaco.Selection | null = null;

  function setPrevious(selection: monaco.Selection | null) {
    previous = selection;
    onBackStateChange(selection !== null);
  }

  function show(selection: monaco.Selection) {
    editor.setSelection(selection);
    editor.revealRangeInCenterIfOutsideViewport(
      selection,
      reducedMotion ? monaco.editor.ScrollType.Immediate : monaco.editor.ScrollType.Smooth,
    );
    editor.focus();
    if (narrow.matches) container.scrollIntoView({ block: "nearest" });
  }

  function jump(selection: monaco.Selection) {
    const from = editor.getSelection();
    if (from && !from.equalsSelection(selection)) setPrevious(from);
    show(selection);
  }

  model.onDidChangeContent(() => {
    if (previous) setPrevious(null);
  });

  // Monaco measures glyphs once; measure again after the web font arrives.
  void Promise.all([
    document.fonts.load('16px "IBM Plex Mono"'),
    document.fonts.load("16px JuliaMono", "∀λ≡ℕ"),
  ]).then(() => monaco.editor.remeasureFonts());

  return {
    model,
    updateOutline: navigation.update,
    runAction: (action: string) => {
      editor.focus();
      editor.trigger("toolbar", action, undefined);
    },
    jumpToDeclaration: () => {
      const position = editor.getPosition();
      const range = position && navigation.definitionAt(position);
      if (range) jump(monaco.Selection.fromRange(range, monaco.SelectionDirection.LTR));
      else editor.focus();
    },
    goBack: () => {
      const selection = previous;
      if (!selection) return;
      setPrevious(null);
      show(selection);
    },
    onCursor: (report: (line: number, column: number) => void) =>
      editor.onDidChangeCursorPosition(({ position }) =>
        report(position.lineNumber, position.column),
      ),
    replaceSource: (text: string) => {
      editor.pushUndoStop();
      editor.executeEdits("example", [{ range: model.getFullModelRange(), text }], () => [
        new monaco.Selection(1, 1, 1, 1),
      ]);
      editor.pushUndoStop();
      editor.setScrollTop(0);
    },
    insertSymbol: (text: string) => {
      const selection = editor.getSelection();
      if (!selection) return;
      const { lineNumber, column } = selection.getStartPosition();
      editor.pushUndoStop();
      editor.executeEdits("symbol-key", [{ range: selection, text }], () => [
        new monaco.Selection(lineNumber, column + text.length, lineNumber, column + text.length),
      ]);
      editor.pushUndoStop();
      editor.focus();
    },
    reveal: ({ start, end }: Range) => {
      const selection = new monaco.Selection(
        start.line + 1,
        start.character + 1,
        end.line + 1,
        end.character + 1,
      );
      jump(selection);
    },
    showMarkers: (diagnostics: readonly Diagnostic[]) => {
      monaco.editor.setModelMarkers(
        model,
        "agx",
        diagnostics.map(({ range: { start, end }, message, severity }) => ({
          severity: severities[severity - 1] ?? monaco.MarkerSeverity.Error,
          message,
          startLineNumber: start.line + 1,
          startColumn: start.character + 1,
          endLineNumber: end.line + 1,
          endColumn: end.character + 1,
        })),
      );
    },
  };
}

// Space or Tab after `\abbreviation` replaces it with its symbol, as in Agda's
// Emacs mode. Space is kept and Tab is consumed. Undo restores the
// abbreviation. Space is handled after insertion so that virtual keyboards,
// which do not report key codes, also translate.
function bindInputMethod(
  editor: monaco.editor.IStandaloneCodeEditor,
  model: monaco.editor.ITextModel,
) {
  // Replaces the abbreviation ending at `column`, then places the cursor
  // `skip` columns after the symbol.
  function expand(line: number, column: number, skip: number) {
    const translation = translate(model.getLineContent(line).slice(0, column - 1));
    if (!translation) return false;
    const start = column - translation.length;
    const cursor = start + translation.symbol.length + skip;
    editor.pushUndoStop();
    editor.executeEdits(
      "agda-input",
      [{ range: new monaco.Range(line, start, line, column), text: translation.symbol }],
      () => [new monaco.Selection(line, cursor, line, cursor)],
    );
    editor.pushUndoStop();
    return true;
  }

  editor.onKeyDown((event) => {
    const plain = !(event.shiftKey || event.ctrlKey || event.altKey || event.metaKey);
    if (event.keyCode !== monaco.KeyCode.Tab || !plain) return;
    const selections = editor.getSelections();
    if (selections?.length !== 1 || !selections[0].isEmpty()) return;
    const { lineNumber, column } = selections[0].getPosition();
    if (expand(lineNumber, column, 0)) {
      event.preventDefault();
      event.stopPropagation();
    }
  });

  model.onDidChangeContent(({ changes, isUndoing, isRedoing, isFlush }) => {
    if (isUndoing || isRedoing || isFlush || changes.length !== 1) return;
    const [{ text, range, rangeLength }] = changes;
    if (text !== " " || rangeLength !== 0) return;
    const { startLineNumber: line, startColumn: column } = range;
    // The model rejects edits while it reports a change, so translate after.
    queueMicrotask(() => {
      const space = new monaco.Range(line, column, line, column + 1);
      if (model.getValueInRange(space) === " ") expand(line, column, 1);
    });
  });
}
