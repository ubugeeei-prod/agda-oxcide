import * as monaco from "monaco-editor/editor/editor.api.js";
import EditorWorker from "monaco-editor/editor/editor.worker.js?worker";
import type { Diagnostic } from "./checker";

const example = `module Example where

open import Agda.Builtin.Nat

answer : Nat
answer = 20 + 22
`;

const severities = [
  monaco.MarkerSeverity.Error,
  monaco.MarkerSeverity.Warning,
  monaco.MarkerSeverity.Info,
  monaco.MarkerSeverity.Hint,
];

export function createAgdaEditor(container: HTMLElement) {
  globalThis.MonacoEnvironment = { getWorker: () => new EditorWorker() };
  monaco.languages.register({ id: "agda" });
  monaco.languages.setMonarchTokensProvider("agda", {
    tokenizer: {
      root: [
        [/--.*$/, "comment"],
        [/\b(?:module|where|open|import|data|record|let|in|with|Set)\b/, "keyword"],
        [/\b[0-9]+\b/, "number"],
        [/"(?:[^"\\]|\\.)*"/, "string"],
      ],
    },
  });

  const model = monaco.editor.createModel(
    example,
    "agda",
    monaco.Uri.parse("file:///Example.agda"),
  );
  monaco.editor.create(container, {
    model,
    ariaLabel: "Agda source",
    automaticLayout: true,
    fontSize: 15,
    minimap: { enabled: false },
    padding: { top: 12 },
    scrollBeyondLastLine: false,
    wordWrap: "on",
  });

  return {
    model,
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
