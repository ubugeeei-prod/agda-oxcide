import "@fontsource-variable/source-serif-4/opsz.css";
import "@fontsource-variable/source-sans-3/wght.css";
import "@fontsource/juliamono/400.css";
import "../style.css";
import { connectChecker } from "./checker";
import { connectColorScheme } from "./color_scheme";
import { renderDiagnostics } from "./diagnostics_view";
import { createAgdaEditor } from "./editor";
import { examples } from "./examples";
import { renderInputReference } from "./input_method_view";
import { createStatusReadout } from "./status_readout";

function element<T extends HTMLElement>(selector: string) {
  const found = document.querySelector<T>(selector);
  if (!found) throw new Error(`Missing playground element ${selector}`);
  return found;
}

const [initial] = examples;
const editor = createAgdaEditor(element("#editor"), initial.source);
const { model } = editor;

connectColorScheme(document.querySelectorAll<HTMLInputElement>('input[name="theme"]'), (scheme) =>
  editor.setScheme(scheme),
);

const picker = element<HTMLSelectElement>("#example");
picker.replaceChildren(...examples.map(({ id, title }) => new Option(title, id)));
picker.addEventListener("change", () => {
  const example = examples.find(({ id }) => id === picker.value);
  if (example) editor.replaceSource(example.source);
});

renderInputReference(element<HTMLDListElement>("#abbreviations"));

const panel = {
  panel: element("#diagnostics-panel"),
  list: element<HTMLUListElement>("#diagnostics"),
  note: element("#diagnostics-note"),
  count: element("#diagnostics-count"),
};
const source = { lineAt: (line: number) => model.getLineContent(line + 1) };
const readout = createStatusReadout(element(".readout"), element("#status"), element("#elapsed"));

// The worker and its Wasm assets sit beside the playground page.
const workerUrl = new URL("backend/worker.js", document.baseURI);
const documentChanged = connectChecker(new Worker(workerUrl), model, (state) => {
  readout(state);
  if (state.kind !== "checking") {
    editor.showMarkers(state.kind === "checked" ? state.diagnostics : []);
  }
  renderDiagnostics(panel, state, source, ({ range }) => editor.reveal(range));
});
model.onDidChangeContent(documentChanged);

const commit = import.meta.env.AGX_COMMIT;
if (commit) {
  const link = element<HTMLAnchorElement>("#build-commit");
  link.href = `https://github.com/ubugeeei-prod/agda-oxcide/commit/${commit}`;
  link.textContent = commit.slice(0, 7);
  element("#build").hidden = false;
}
