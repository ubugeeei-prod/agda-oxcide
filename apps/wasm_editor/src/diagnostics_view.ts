import type { CheckState } from "./checker";

export function renderDiagnostics(status: HTMLElement, list: HTMLUListElement, state: CheckState) {
  const diagnostics = state.kind === "checked" ? state.diagnostics : [];
  const count = diagnostics.length;
  switch (state.kind) {
    case "checking":
      status.textContent = "Checking…";
      break;
    case "checked":
      status.textContent = count === 0 ? "Checked" : `${count} diagnostic${count === 1 ? "" : "s"}`;
      break;
    case "failed":
      status.textContent = state.message;
      break;
  }
  status.dataset.failed = String(state.kind === "failed");
  list.replaceChildren(
    ...diagnostics.map(({ range: { start }, message }) => {
      const item = document.createElement("li");
      item.textContent = `${start.line + 1}:${start.character + 1} ${message}`;
      return item;
    }),
  );
  list.hidden = count === 0;
}
