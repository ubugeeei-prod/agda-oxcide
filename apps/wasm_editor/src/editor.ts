import * as monaco from "monaco-editor/editor/editor.api.js";
import EditorWorker from "monaco-editor/editor/editor.worker.js?worker";
import { registerAgda } from "./agda_language";
import type { Diagnostic } from "./checker";
import { translate } from "./input_method";
import { defineThemes, editorThemes, type Scheme } from "./themes";

export type Range = Diagnostic["range"];

const severities = [
  monaco.MarkerSeverity.Error,
  monaco.MarkerSeverity.Warning,
  monaco.MarkerSeverity.Info,
  monaco.MarkerSeverity.Hint,
];

const fontFamily = '"JuliaMono", "DejaVu Sans Mono", ui-monospace, monospace';

export function createAgdaEditor(container: HTMLElement, source: string) {
  globalThis.MonacoEnvironment = { getWorker: () => new EditorWorker() };
  registerAgda(monaco);
  defineThemes(monaco);

  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const narrow = window.matchMedia("(max-width: 30rem)").matches;
  const model = monaco.editor.createModel(source, "agda", monaco.Uri.parse("file:///Example.agda"));
  const editor = monaco.editor.create(container, {
    model,
    ariaLabel: "Agda source",
    automaticLayout: true,
    bracketPairColorization: { enabled: false },
    cursorBlinking: reducedMotion ? "solid" : "blink",
    folding: false,
    fontFamily,
    fontLigatures: false,
    fontSize: narrow ? 13 : 14,
    guides: { indentation: false },
    hideCursorInOverviewRuler: true,
    letterSpacing: 0,
    lineDecorationsWidth: 14,
    lineHeight: narrow ? 20 : 22,
    lineNumbersMinChars: narrow ? 2 : 3,
    minimap: { enabled: false },
    overviewRulerBorder: false,
    overviewRulerLanes: 0,
    padding: { top: 16, bottom: 16 },
    // Word completion would guess from text; the checker offers none yet.
    quickSuggestions: false,
    wordBasedSuggestions: "off",
    renderLineHighlight: "line",
    renderLineHighlightOnlyWhenFocus: true,
    scrollBeyondLastLine: false,
    scrollbar: { useShadows: false, verticalScrollbarSize: 10, horizontalScrollbarSize: 10 },
    smoothScrolling: !reducedMotion,
    stickyScroll: { enabled: false },
    // Agda source is meant to contain these characters.
    unicodeHighlight: { ambiguousCharacters: false, nonBasicASCII: false },
    wordWrap: "on",
    wrappingIndent: "indent",
  });
  bindInputMethod(editor, model);

  // Monaco measures glyphs once; measure again after the web font arrives.
  void document.fonts.load(`14px ${fontFamily}`).then(() => monaco.editor.remeasureFonts());

  return {
    model,
    setScheme: (scheme: Scheme) => monaco.editor.setTheme(editorThemes[scheme]),
    replaceSource: (text: string) => {
      editor.pushUndoStop();
      editor.executeEdits("example", [{ range: model.getFullModelRange(), text }], () => [
        new monaco.Selection(1, 1, 1, 1),
      ]);
      editor.pushUndoStop();
      editor.setScrollTop(0);
    },
    reveal: ({ start, end }: Range) => {
      const selection = new monaco.Selection(
        start.line + 1,
        start.character + 1,
        end.line + 1,
        end.character + 1,
      );
      editor.setSelection(selection);
      editor.revealRangeInCenterIfOutsideViewport(
        selection,
        reducedMotion ? monaco.editor.ScrollType.Immediate : monaco.editor.ScrollType.Smooth,
      );
      editor.focus();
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
