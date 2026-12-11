import { connectChecker } from "./checker";
import { renderDiagnostics } from "./diagnostics_view";
import { createAgdaEditor } from "./editor";
import "../style.css";

const container = document.querySelector<HTMLElement>("#editor");
const status = document.querySelector<HTMLElement>("#status");
const diagnostics = document.querySelector<HTMLUListElement>("#diagnostics");
if (!container || !status || !diagnostics) throw new Error("Missing playground elements");

const { model, showMarkers } = createAgdaEditor(container);
const workerUrl = new URL(`${import.meta.env.BASE_URL}backend/worker.js`, document.baseURI);
const documentChanged = connectChecker(new Worker(workerUrl), model, (state) => {
  showMarkers(state.kind === "checked" ? state.diagnostics : []);
  renderDiagnostics(status, diagnostics, state);
});
model.onDidChangeContent(documentChanged);
