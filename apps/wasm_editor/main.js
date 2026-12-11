import * as monaco from "monaco-editor/editor/editor.api.js";
import EditorWorker from "monaco-editor/editor/editor.worker.js?worker";
import "./style.css";

globalThis.MonacoEnvironment = { getWorker: () => new EditorWorker() };

const uri = monaco.Uri.parse("file:///Example.agda");
const source = `module Example where

open import Agda.Builtin.Nat

answer : Nat
answer = 20 + 22
`;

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

const model = monaco.editor.createModel(source, "agda", uri);
monaco.editor.create(document.querySelector("#editor"), {
  model,
  ariaLabel: "Agda source",
  automaticLayout: true,
  fontSize: 15,
  minimap: { enabled: false },
  padding: { top: 12 },
  scrollBeyondLastLine: false,
  wordWrap: "on",
});

const status = document.querySelector("#status");
const diagnostics = document.querySelector("#diagnostics");
const workerUrl = new URL(`${import.meta.env.BASE_URL}backend/worker.js`, document.baseURI);
const worker = new Worker(workerUrl);
const severities = [
  monaco.MarkerSeverity.Error,
  monaco.MarkerSeverity.Warning,
  monaco.MarkerSeverity.Info,
  monaco.MarkerSeverity.Hint,
];

let checkTimer;
let checking = false;
let ready = false;
let dirty = true;

function showStatus(message, failed = false) {
  status.textContent = message;
  status.dataset.failed = String(failed);
}

function showDiagnostics(entries) {
  const markers = entries.map(({ range: { start, end }, message, severity }) => ({
    severity: severities[severity - 1] ?? monaco.MarkerSeverity.Error,
    message,
    startLineNumber: start.line + 1,
    startColumn: start.character + 1,
    endLineNumber: end.line + 1,
    endColumn: end.character + 1,
  }));
  monaco.editor.setModelMarkers(model, "agx", markers);
  diagnostics.replaceChildren(...markers.map((marker) => {
    const item = document.createElement("li");
    item.textContent = `${marker.startLineNumber}:${marker.startColumn} ${marker.message}`;
    return item;
  }));
  diagnostics.hidden = markers.length === 0;
}

function checkLatest() {
  if (!ready || checking || !dirty) return;
  checking = true;
  dirty = false;
  showStatus("Checking…");
  worker.postMessage({ version: model.getVersionId(), text: model.getValue() });
}

function checkerFailed(message) {
  ready = false;
  worker.terminate();
  showDiagnostics([]);
  showStatus(`Checker unavailable. ${message}`, true);
}

model.onDidChangeContent(() => {
  dirty = true;
  showDiagnostics([]);
  if (ready) showStatus("Checking…");
  clearTimeout(checkTimer);
  checkTimer = setTimeout(checkLatest, 150);
});

worker.addEventListener("message", ({ data }) => {
  if (data.ready) {
    ready = true;
    checkLatest();
    return;
  }
  if (data.version === undefined) {
    checkerFailed(data.failure);
    return;
  }
  checking = false;
  if (model.getVersionId() === data.version) {
    if (data.failure) showStatus(data.failure, true);
    else {
      showDiagnostics(data.diagnostics);
      const count = data.diagnostics.length;
      showStatus(count === 0 ? "Checked" : `${count} diagnostic${count === 1 ? "" : "s"}`);
    }
  }
  checkLatest();
});
worker.addEventListener("error", ({ message }) => checkerFailed(message));
